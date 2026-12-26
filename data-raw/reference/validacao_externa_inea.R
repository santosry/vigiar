# Validação externa contra medições de estações da rede INEA (RJ).
#
# Fontes testadas:
#   - NOAA/NCEI Global Hourly (e pacote worldmet): dados meteorológicos,
#     sem PM2.5; registrado como não adequado para validação de PM2.5.
#   - OpenAQ v3: exige chave de API (HTTP 401), não utilizada.
#   - INEA AQMIS público (https://qualidadedoar.inea.rj.gov.br/INEAPublico):
#     dados horários de MP2,5 (µg/m³) por estação, acessados diretamente sem
#     o pacote vigiar.
#
# O script baixa os dados horários, agrega para médias diárias (>=18 horas
# válidas) e médias anuais (>=180 dias válidos), agrega estações por município
# e compara com o valor de referência independente do painel VIGIAR.

suppressPackageStartupMessages({
  library(curl)
  library(jsonlite)
  library(openssl)
})

`%||%` <- function(x, y) if (is.null(x)) y else x

base <- "https://qualidadedoar.inea.rj.gov.br/INEAPublico"
out_dir <- "data-raw/reference/evidencias_externas/ineia"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
dir.create("data-raw/reference/evidencias_externas", showWarnings = FALSE)

handle <- curl::new_handle(
  useragent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
)
init <- curl::curl_fetch_memory(paste0(base, "/AMSTabularData"), handle = handle)
if (init$status_code != 200L) stop("Falha ao iniciar sessão no INEA AQMIS.")

get_json_ineia <- function(ep, params) {
  qs <- paste(
    names(params),
    vapply(params, function(x) utils::URLencode(as.character(x), reserved = TRUE), ""),
    sep = "=", collapse = "&"
  )
  url <- paste0(base, "/AMSTabularData/", ep, "?", qs)
  res <- curl::curl_fetch_memory(url, handle = handle)
  if (res$status_code != 200L) {
    stop("Erro HTTP ", res$status_code, " em ", ep)
  }
  jsonlite::fromJSON(rawToChar(res$content), simplifyVector = FALSE)
}

get_raw_ineia <- function(ep, params) {
  qs <- paste(
    names(params),
    vapply(params, function(x) utils::URLencode(as.character(x), reserved = TRUE), ""),
    sep = "=", collapse = "&"
  )
  url <- paste0(base, "/AMSTabularData/", ep, "?", qs)
  res <- curl::curl_fetch_memory(url, handle = handle)
  list(status = res$status_code, raw = res$content, url = url)
}

parse_span <- function(cell) {
  dt <- NA_character_
  val <- NA_real_
  for (item in cell) {
    if (!is.character(item) || !grepl("data-value", item, fixed = TRUE)) next
    vals <- regmatches(
      item,
      gregexpr("data-value='([^']*)'", item, perl = TRUE)
    )[[1L]]
    if (length(vals) == 0L) next
    for (v in sub("^data-value='(.*)'$", "\\1", vals)) {
      if (grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}T", v)) {
        dt <- v
      } else if (grepl("^-?0*[0-9]", v)) {
        num <- suppressWarnings(as.numeric(gsub(",", ".", v, fixed = TRUE)))
        if (!is.na(num)) val <- num
      }
    }
  }
  list(date = dt, valor = val)
}

# 1. Listar estações automáticas com MP2,5
sites <- get_json_ineia(
  "GetUpdatedStations",
  list(aStationType = "1", aStationCompanyName = "")
)$sites$Items
estacoes <- list()
for (it in sites) {
  st <- as.character(it$Value)
  periods <- get_json_ineia("GetUpdatedPeriods", list(aStationKeys = st))$periods
  key_period <- if (length(periods) > 0L) as.character(periods[[1L]]$Value) else "1"
  params <- get_json_ineia(
    "GetUpdatedParameters",
    list(aStationKeys = st, aPeriodKey = key_period)
  )$parameters$Items
  pm <- Filter(function(x) grepl("MP2,5", x$Text, fixed = TRUE), params)
  if (length(pm) == 0L) next
  estacoes[[length(estacoes) + 1L]] <- list(
    estacao_id = st,
    estacao = as.character(it$Text),
    regiao = (it$Group %||% list())$Name %||% NA_character_,
    parametro_id = as.character(pm[[1L]]$Value),
    parametro = as.character(pm[[1L]]$Text)
  )
}
estacoes_df <- do.call(rbind, lapply(estacoes, as.data.frame))

mapear_municipio <- function(nome) {
  if (grepl("^VR -", nome)) return(c(330630L, "Volta Redonda"))
  if (grepl("^Itg -", nome)) return(c(330200L, "Itaguaí"))
  if (grepl("^RJ -", nome)) return(c(330455L, "Rio de Janeiro"))
  if (grepl("^SJB -", nome)) return(c(330500L, "São João da Barra"))
  if (grepl("^Cg -", nome)) return(c(330110L, "Cantagalo"))
  c(NA_integer_, NA_character_)
}
map <- t(vapply(estacoes_df$estacao, mapear_municipio, character(2)))
estacoes_df$cod_municipio <- as.integer(map[, 1])
estacoes_df$municipio <- map[, 2]
utils::write.csv(
  estacoes_df,
  file.path(out_dir, "estacoes_pm25_metadata.csv"),
  row.names = FALSE, fileEncoding = "UTF-8"
)

# 2. Baixar dados horários para 2021 e 2022
anos <- 2021:2022
estacoes_alvo <- estacoes_df[!is.na(estacoes_df$cod_municipio), , drop = FALSE]
resumos <- list()
for (i in seq_len(nrow(estacoes_alvo))) {
  st <- estacoes_alvo$estacao_id[i]
  nome <- estacoes_alvo$estacao[i]
  param <- estacoes_alvo$parametro_id[i]
  for (ano in anos) {
    params <- list(
      aStationType = "1", aSites = st, aParameters = param,
      aStartDate = sprintf("%d-01-01", ano),
      aEndDate = sprintf("%d-12-31", ano),
      aShowRawData = "False", anAvgPeriod = "1",
      aDataSouce = "1", aAvgType = "1",
      gridId = "TabularTimeGrid", rows = "20000",
      page = "1", sidx = "Time", sord = "asc"
    )
    raw <- get_raw_ineia("GridData", params)
    if (raw$status != 200L) next
    path_raw <- file.path(out_dir, sprintf("ineia_%s_%s_%d.json.gz", st, gsub("[^A-Za-z0-9]+", "_", nome), ano))
    con <- gzfile(path_raw, "wb")
    writeBin(raw$raw, con)
    close(con)
    json <- jsonlite::fromJSON(rawToChar(raw$raw), simplifyVector = FALSE)
    rows <- json$rows %||% list()
    if (length(rows) == 0L) next
    parsed <- lapply(rows, function(r) parse_span(r$cell))
    dt <- vapply(parsed, function(x) x$date, character(1))
    val <- vapply(parsed, function(x) as.numeric(x$valor), numeric(1))
    ok <- !is.na(dt) & !is.na(val) & val >= 0 & val <= 1000
    if (!any(ok)) next
    dt <- substr(dt[ok], 1L, 19L)
    val <- val[ok]
    dia <- substr(dt, 1L, 10L)
    split_val <- split(val, dia)
    medias_dia <- vapply(split_val, function(v) {
      if (length(v) >= 18L) mean(v) else NA_real_
    }, numeric(1))
    medias_dia <- medias_dia[!is.na(medias_dia)]
    if (length(medias_dia) < 180L) {
      message(sprintf("Ignorada %s %d: %d dias válidos (<180)", nome, ano, length(medias_dia)))
      next
    }
    resumos[[length(resumos) + 1L]] <- data.frame(
      estacao_id = st, estacao = nome,
      cod_municipio = estacoes_alvo$cod_municipio[i],
      municipio = estacoes_alvo$municipio[i],
      ano = ano,
      n_horas_validas = length(val),
      n_dias_validos = length(medias_dia),
      media_horaria = mean(val),
      media_diaria = mean(medias_dia),
      mediana_diaria = stats::median(medias_dia),
      sd_diaria = if (length(medias_dia) > 1L) stats::sd(medias_dia) else NA_real_,
      precisao_numerica = 0.01,
      fonte = "INEA AQMIS público (https://qualidadedoar.inea.rj.gov.br/INEAPublico)",
      url_consulta = raw$url,
      arquivo_evidencia = basename(path_raw),
      stringsAsFactors = FALSE
    )
    message(sprintf(
      "%s (%s) %d: %d horas, %d dias, média diária %.3f",
      nome, st, ano, length(val), length(medias_dia), mean(medias_dia)
    ))
  }
}
if (length(resumos) == 0L) stop("Nenhuma estação com dados anuais suficientes.")
estacoes_anual <- do.call(rbind, resumos)
utils::write.csv(
  estacoes_anual,
  file.path(out_dir, "estacoes_anual.csv"),
  row.names = FALSE, fileEncoding = "UTF-8"
)

# 3. Agregar estações por município-ano
muni_ano <- aggregate(
  cbind(media_diaria, media_horaria) ~ cod_municipio + municipio + ano,
  data = estacoes_anual, FUN = mean
)
muni_ano$n_estacoes <- as.integer(stats::aggregate(
  estacao_id ~ cod_municipio + ano, data = estacoes_anual, FUN = length
)$estacao_id)
names(muni_ano)[names(muni_ano) == "media_diaria"] <- "pm25_estacoes_diaria"
names(muni_ano)[names(muni_ano) == "media_horaria"] <- "pm25_estacoes_horaria"

# Valor de referência do painel VIGIAR (banco independente extraído)
ref_painel <- utils::read.csv(
  "data-raw/reference/referencia_df_anual_rj_2010_2025.csv",
  stringsAsFactors = FALSE
)
ref_painel <- ref_painel[, c("cod_municipio", "ano", "valor_painel")]
names(ref_painel)[names(ref_painel) == "valor_painel"] <- "pm25_vigiar"
pares <- merge(
  muni_ano, ref_painel,
  by = c("cod_municipio", "ano"), all = FALSE
)
pares$diferenca <- pares$pm25_estacoes_diaria - pares$pm25_vigiar
pares$erro_abs <- abs(pares$diferenca)
pares <- pares[order(pares$cod_municipio, pares$ano), ]
utils::write.csv(
  pares,
  file.path(out_dir, "municipio_ano_estacoes_vs_vigiar.csv"),
  row.names = FALSE, fileEncoding = "UTF-8"
)

# 4. Métricas de comparação externa (não é concordância com o painel)
x <- pares$pm25_estacoes_diaria
y <- pares$pm25_vigiar
d <- x - y
mx <- mean(x); my <- mean(y)
vx <- mean((x - mx)^2); vy <- mean((y - my)^2)
cxy <- mean((x - mx) * (y - my))
den <- vx + vy + (mx - my)^2
metricas <- list(
  n = nrow(pares),
  n_municipios = length(unique(pares$cod_municipio)),
  vies = mean(d),
  mae = mean(abs(d)),
  rmse = sqrt(mean(d^2)),
  erro_max_abs = max(abs(d)),
  ccc = if (den > 0) 2 * cxy / den else NA_real_,
  pearson = if (length(x) > 2L) stats::cor(x, y) else NA_real_,
  spearman = if (length(x) > 2L) stats::cor(x, y, method = "spearman") else NA_real_,
  loa_inferior = mean(d) - 1.96 * stats::sd(d),
  loa_superior = mean(d) + 1.96 * stats::sd(d)
)
writeLines(
  jsonlite::toJSON(metricas, auto_unbox = TRUE, pretty = TRUE, digits = NA),
  file.path(out_dir, "metricas_comparacao_externa.json")
)

# 5. Registro das fontes externas avaliadas
fontes <- data.frame(
  fonte = c("NOAA/NCEI Global Hourly (worldmet)", "OpenAQ v3", "INEA AQMIS público"),
  url = c(
    "https://www.ncei.noaa.gov/access/services/data/v1",
    "https://api.openaq.org/v3/locations",
    "https://qualidadedoar.inea.rj.gov.br/INEAPublico/AMSTabularData"
  ),
  status = c("testada_sem_pm25", "indisponivel_sem_chave", "usada"),
  tem_pm25 = c(FALSE, NA, TRUE),
  observacao = c(
    paste0(
      "NOAA ISD/Global Hourly retorna variáveis meteorológicas (temperatura, ",
      "vento, pressão, etc.) e não contém PM2.5; pacote worldmet 1.2.0 instalado ",
      "e testado, também voltado a dados meteorológicos."
    ),
    "HTTP 401: API v3 exige X-API-Key; não foi utilizada.",
    "Dados horários de MP2,5 (µg/m³) por estação; agregação diária (>=18 h) e anual (>=180 dias)."
  ),
  stringsAsFactors = FALSE
)
utils::write.csv(
  fontes,
  "data-raw/reference/evidencias_externas/fontes_externas_avaliadas.csv",
  row.names = FALSE, fileEncoding = "UTF-8"
)

# 6. Manifesto SHA-256 das evidências externas
files <- sort(list.files(
  "data-raw/reference/evidencias_externas",
  recursive = TRUE, full.names = TRUE
))
files <- files[!grepl("manifesto", basename(files))]
manifest <- do.call(rbind, lapply(files, function(f) {
  raw <- readBin(f, "raw", n = file.info(f)$size)
  data.frame(
    arquivo = sub("^data-raw/reference/evidencias_externas/", "", f),
    sha256 = paste(format(openssl::sha256(raw)), collapse = ""),
    registrado_em = format(Sys.time(), "%Y-%m-%d %H:%M:%S"),
    stringsAsFactors = FALSE
  )
}))
utils::write.csv(
  manifest,
  "data-raw/reference/evidencias_externas/manifesto_evidencias_externas.csv",
  row.names = FALSE, fileEncoding = "UTF-8"
)
cat("Validação externa concluída. Pares:", nrow(pares), "\n")
print(metricas)
