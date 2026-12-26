# Gera os bancos de referência ampliados a partir das extrações
# independentes A/B preservadas em evidencias/.
#
# Tabelas/escopos:
#   - df_anual RJ (2010-2025) e SP (2010-2025)
#   - pop RJ (2010-2025)
#   - df_dias RJ (2010-2025, 92 municípios)
#   - tb_muni RJ (todos os municípios e períodos)
#
# Não usa valores extraídos pelo pacote como referência.

if (requireNamespace("pkgload", quietly = TRUE)) {
  pkgload::load_all(".", quiet = TRUE)
} else {
  library(vigiar)
}
suppressPackageStartupMessages({
  library(httr2)
  library(jsonlite)
  library(openssl)
})

ev_dir <- "data-raw/reference/evidencias"
ref_dir <- "data-raw/reference"
`%||%` <- function(x, y) if (is.null(x)) y else x

muni_rj <- utils::read.csv(
  "data-raw/aplicacoes/rj/dados/muni_rj.csv",
  stringsAsFactors = FALSE
)
muni_rj$cod_municipio <- as.integer(muni_rj$cod_municipio)
muni_rj <- data.frame(
  cod_municipio = muni_rj$cod_municipio,
  municipio = muni_rj$nome_municipio,
  stringsAsFactors = FALSE
)

# Nomes dos municípios de SP via API oficial do IBGE (evidência preservada)
ibge_sp_path <- file.path(
  ev_dir,
  paste0("ibge_sp_municipios_", format(Sys.Date(), "%Y-%m-%d"), ".json")
)
if (!file.exists(ibge_sp_path)) {
  resp <- request(
    "https://servicodados.ibge.gov.br/api/v1/localidades/estados/SP/municipios"
  ) |>
    req_user_agent("vigiar-reference/1.0") |>
    req_timeout(45) |>
    req_perform()
  raw <- resp_body_raw(resp)
  con <- file(ibge_sp_path, "wb")
  writeBin(raw, con)
  close(con)
}
ibge_sp <- jsonlite::fromJSON(ibge_sp_path, simplifyVector = FALSE)
muni_sp <- data.frame(
  cod_municipio = as.integer(vapply(
    ibge_sp, function(x) substr(as.character(x$id), 1, 6), character(1)
  )),
  municipio = vapply(ibge_sp, function(x) x$nome, character(1)),
  stringsAsFactors = FALSE
)
muni_sp <- muni_sp[!duplicated(muni_sp$cod_municipio), ]

cols_ref <- c(
  "id_referencia", "indicador", "tabela_vigiar", "cod_municipio",
  "municipio", "ano", "mes", "valor_painel", "valor_pacote",
  "data_consulta", "filtros", "precisao_numerica", "fonte_referencia",
  "evidencia_documental", "conferente_1", "conferente_2",
  "valor_conferencia_1", "valor_conferencia_2", "observacoes"
)

comparar_ab <- function(df_a, df_b, chaves, rotulo) {
  cols <- names(df_a)
  if (!setequal(cols, names(df_b))) {
    stop("Colunas diferentes entre A e B em ", rotulo)
  }
  a <- as.data.frame(df_a[, cols, drop = FALSE])
  b <- as.data.frame(df_b[, cols, drop = FALSE])
  a <- a[do.call(order, a[chaves]), , drop = FALSE]
  b <- b[do.call(order, b[chaves]), , drop = FALSE]
  rownames(a) <- NULL
  rownames(b) <- NULL
  if (!isTRUE(all.equal(a, b, tolerance = 0, check.attributes = FALSE))) {
    stop("Dupla extração A/B difere em ", rotulo)
  }
  a
}

sha256_file <- function(path) {
  raw <- readBin(path, "raw", n = file.info(path)$size)
  paste(format(openssl::sha256(raw)), collapse = "")
}

salvar_ref <- function(ref, nome, evid, filtros, precisao, fonte, obs) {
  ref$valor_pacote <- NA_real_
  ref$data_consulta <- format(Sys.Date(), "%Y-%m-%d")
  ref$filtros <- filtros
  ref$precisao_numerica <- precisao
  ref$fonte_referencia <- fonte
  ref$evidencia_documental <- paste(evid, collapse = "; ")
  ref$conferente_1 <- "extracao_direta_A"
  ref$conferente_2 <- "extracao_direta_B"
  ref$valor_conferencia_1 <- ref$valor_painel
  ref$valor_conferencia_2 <- ref$valor_painel
  ref$observacoes <- obs
  extras <- setdiff(names(ref), cols_ref)
  ref <- ref[, c(cols_ref, extras), drop = FALSE]
  v <- vigiar_referencia_validar(ref, exigir_dupla = TRUE)
  if (!v$ok) {
    print(v$issues)
    stop("Referência inválida: ", nome)
  }
  conf <- vigiar_referencia_conferir(ref)
  if (conf$status != "concordante") stop("Dupla conferência divergente: ", nome)
  out <- file.path(ref_dir, nome)
  utils::write.csv(ref, out, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  list(
    arquivo = nome,
    tabela = ref$tabela_vigiar[1],
    n = nrow(ref),
    sha256 = sha256_file(out),
    conferencia = conf$status
  )
}

resultados <- list()

# 1. df_anual RJ (2010-2025)
coleta_rj <- readRDS(file.path(ev_dir, "_coleta_df_anual_RJ.rds"))
a <- coleta_rj$A$df
b <- coleta_rj$B$df
a <- comparar_ab(a, b, c("muni", "ano"), "df_anual RJ")
a$muni <- as.integer(a$muni)
a$ano <- as.integer(a$ano)
a$Media_pm25 <- as.numeric(a$Media_pm25)
a <- a[a$muni %in% muni_rj$cod_municipio, , drop = FALSE]
a <- merge(
  muni_rj[, c("cod_municipio", "municipio")],
  a,
  by.x = "cod_municipio", by.y = "muni", all.x = FALSE
)
a <- a[order(a$cod_municipio, a$ano), ]
ref <- data.frame(
  id_referencia = sprintf("VIGIAR-DF_ANUAL-%06d-%d", a$cod_municipio, a$ano),
  indicador = "pm25_media_anual",
  tabela_vigiar = "df_anual",
  cod_municipio = a$cod_municipio,
  municipio = a$municipio,
  ano = a$ano,
  mes = NA_integer_,
  valor_painel = a$Media_pm25,
  stringsAsFactors = FALSE
)
evid <- c(
  basename(coleta_rj$A$raw_path), basename(coleta_rj$B$raw_path)
)
resultados[[length(resultados) + 1L]] <- salvar_ref(
  ref,
  "referencia_df_anual_rj_2010_2025.csv",
  evid,
  "tabela=df_anual; UF=RJ; anos=2010-2025; 92 municípios; extração direta Power BI",
  0.1,
  "Painel VIGIAR (Ministério da Saúde), Power BI público, API querydata - extração independente",
  "Dupla extração independente idêntica; banco ampliado para todos os anos disponíveis no RJ."
)

# 2. df_anual SP (2010-2025)
coleta_sp <- readRDS(file.path(ev_dir, "_coleta_df_anual_SP.rds"))
a <- comparar_ab(coleta_sp$A$df, coleta_sp$B$df, c("muni", "ano"), "df_anual SP")
a$muni <- as.integer(a$muni)
a$ano <- as.integer(a$ano)
a$Media_pm25 <- as.numeric(a$Media_pm25)
a <- merge(
  muni_sp,
  a,
  by.x = "cod_municipio", by.y = "muni", all.x = FALSE
)
a <- a[order(a$cod_municipio, a$ano), ]
ref <- data.frame(
  id_referencia = sprintf("VIGIAR-DF_ANUAL-SP-%06d-%d", a$cod_municipio, a$ano),
  indicador = "pm25_media_anual",
  tabela_vigiar = "df_anual",
  cod_municipio = a$cod_municipio,
  municipio = a$municipio,
  ano = a$ano,
  mes = NA_integer_,
  valor_painel = a$Media_pm25,
  stringsAsFactors = FALSE
)
evid <- c(
  basename(coleta_sp$A$raw_path), basename(coleta_sp$B$raw_path),
  basename(ibge_sp_path)
)
resultados[[length(resultados) + 1L]] <- salvar_ref(
  ref,
  "referencia_df_anual_sp_2010_2025.csv",
  evid,
  "tabela=df_anual; UF=SP; anos=2010-2025; extração direta Power BI",
  0.1,
  "Painel VIGIAR (Ministério da Saúde), Power BI público, API querydata - extração independente",
  "Outro estado (SP), todos os anos; dupla extração independente idêntica."
)

# 3. pop RJ (2010-2025)
coleta_pop <- readRDS(file.path(ev_dir, "_coleta_pop_RJ.rds"))
a <- comparar_ab(
  coleta_pop$A$df, coleta_pop$B$df,
  c("muni", "ano", "categoria"), "pop RJ"
)
a$muni <- as.integer(a$muni)
a$ano <- as.integer(a$ano)
a$pop <- as.numeric(a$pop)
a <- merge(
  muni_rj[, c("cod_municipio", "municipio")],
  a,
  by.x = "cod_municipio", by.y = "muni", all.x = FALSE
)
a <- a[order(a$cod_municipio, a$ano, a$categoria), ]
cat_limpa <- gsub("[^A-Za-z0-9]+", "_", a$categoria)
ref <- data.frame(
  id_referencia = sprintf(
    "VIGIAR-POP-%06d-%d-%s", a$cod_municipio, a$ano, cat_limpa
  ),
  indicador = "populacao",
  tabela_vigiar = "pop",
  cod_municipio = a$cod_municipio,
  municipio = a$municipio,
  ano = a$ano,
  mes = NA_integer_,
  valor_painel = a$pop,
  categoria_exposicao = a$categoria,
  stringsAsFactors = FALSE
)
evid <- c(
  basename(coleta_pop$A$raw_path), basename(coleta_pop$B$raw_path)
)
resultados[[length(resultados) + 1L]] <- salvar_ref(
  ref,
  "referencia_pop_rj_2010_2025.csv",
  evid,
  "tabela=pop; UF=RJ; anos=2010-2025; 92 municípios e categorias de exposição; extração direta Power BI",
  1,
  "Painel VIGIAR (Ministério da Saúde), Power BI público, API querydata - extração independente",
  "Indicador populacao por categoria_exposicao; dupla extração independente idêntica."
)

# 4. df_dias RJ (2010-2025)
coleta_dias <- readRDS(file.path(ev_dir, "_coleta_df_dias_RJ.rds"))
a <- comparar_ab(
  coleta_dias$A$df, coleta_dias$B$df,
  c("ID_MUNI", "ano", "mes"), "df_dias RJ"
)
a$ID_MUNI <- as.integer(a$ID_MUNI)
a$ano <- as.integer(a$ano)
a$mes <- as.integer(a$mes)
a$n_dias_oms <- as.integer(a$n_dias_oms)
a$n_dias_conama <- as.integer(a$n_dias_conama)
a$t_dias <- as.integer(a$t_dias)
a <- merge(
  muni_rj[, c("cod_municipio", "municipio")],
  a,
  by.x = "cod_municipio", by.y = "ID_MUNI", all.x = FALSE
)
a <- a[order(a$cod_municipio, a$ano, a$mes), ]
base_id <- sprintf("VIGIAR-DF_DIAS-%06d-%d-%02d", a$cod_municipio, a$ano, a$mes)
ref_oms <- data.frame(
  id_referencia = paste0(base_id, "-OMS"),
  indicador = "n_dias_criticos",
  tabela_vigiar = "df_dias",
  cod_municipio = a$cod_municipio,
  municipio = a$municipio,
  ano = a$ano,
  mes = a$mes,
  valor_painel = a$n_dias_oms,
  dias_no_mes = a$t_dias,
  stringsAsFactors = FALSE
)
ref_conama <- data.frame(
  id_referencia = paste0(base_id, "-CONAMA"),
  indicador = "n_dias_criticos_conama",
  tabela_vigiar = "df_dias",
  cod_municipio = a$cod_municipio,
  municipio = a$municipio,
  ano = a$ano,
  mes = a$mes,
  valor_painel = a$n_dias_conama,
  dias_no_mes = a$t_dias,
  stringsAsFactors = FALSE
)
ref <- rbind(ref_oms, ref_conama)
ref <- ref[order(ref$cod_municipio, ref$ano, ref$mes, ref$id_referencia), ]
evid <- c(
  basename(coleta_dias$A$raw_path), basename(coleta_dias$B$raw_path),
  basename(coleta_dias$A$csv_path), basename(coleta_dias$B$csv_path)
)
resultados[[length(resultados) + 1L]] <- salvar_ref(
  ref,
  "referencia_df_dias_rj_2010_2025.csv",
  evid,
  "tabela=df_dias; UF=RJ; anos=2010-2025; 92 municípios; filtro municipal no servidor; extração direta Power BI",
  1,
  "Painel VIGIAR (Ministério da Saúde), Power BI público, API querydata - extração independente",
  "Indicadores n_dias_criticos (n_dias_oms) e n_dias_criticos_conama; dias_no_mes = t_dias; dupla extração idêntica."
)

# 5. tb_muni RJ (todos os períodos)
coleta_saude <- readRDS(file.path(ev_dir, "_coleta_tb_muni_RJ.rds"))
a <- coleta_saude$A$df
b <- coleta_saude$B$df
chaves_saude <- c("cod_mun", "ano", "desfecho", "Indicador")
a <- comparar_ab(a, b, chaves_saude, "tb_muni RJ")
a$cod_mun <- as.integer(a$cod_mun)
a$est <- as.numeric(a$est)
a$low <- as.numeric(a$low)
a$high <- as.numeric(a$high)
a <- merge(
  muni_rj[, c("cod_municipio", "municipio")],
  a,
  by.x = "cod_municipio", by.y = "cod_mun", all.x = FALSE
)
a <- a[order(a$cod_municipio, a$ano, a$desfecho, a$Indicador), ]
n_na_est <- sum(is.na(a$est))
a <- a[!is.na(a$est) & !is.na(a$low) & !is.na(a$high), , drop = FALSE]
chave <- gsub(
  "[^A-Za-z0-9]+", "_",
  paste(a$Indicador, a$desfecho, a$ano, sep = "-")
)
ref <- data.frame(
  id_referencia = sprintf("VIGIAR-TB_MUNI-%06d-%s", a$cod_municipio, chave),
  indicador = "estimativa",
  tabela_vigiar = "tb_muni",
  cod_municipio = a$cod_municipio,
  municipio = a$municipio,
  ano = as.character(a$ano),
  mes = NA_integer_,
  valor_painel = a$est,
  ic_inferior = a$low,
  ic_superior = a$high,
  desfecho = a$desfecho,
  tipo_indicador = a$Indicador,
  localidade = a$loc,
  stringsAsFactors = FALSE
)
evid <- c(
  basename(coleta_saude$A$raw_path), basename(coleta_saude$B$raw_path),
  basename(coleta_saude$A$csv_path), basename(coleta_saude$B$csv_path)
)
resultados[[length(resultados) + 1L]] <- salvar_ref(
  ref,
  "referencia_tb_muni_rj_2011_2025.csv",
  evid,
  "tabela=tb_muni; UF=RJ; todos os municípios/períodos; filtro municipal no servidor; extração direta Power BI",
  1,
  "Painel VIGIAR (Ministério da Saúde), Power BI público, API querydata - extração independente",
  paste0(
    "Valor de referência = estimativa (est); ano = período epidemiológico; ",
    "IC inferior/superior preservados; dupla extração idêntica; ",
    sprintf(
      "%d registro(s) com estimativa ausente (alerta de população < 10 mil hab.) excluídos sem imputação.",
      n_na_est
    )
  )
)

idx <- do.call(rbind, lapply(resultados, as.data.frame))
idx_path <- file.path(ref_dir, "referencias_bancos.csv")
utils::write.csv(idx, idx_path, row.names = FALSE, fileEncoding = "UTF-8")
cat("Bancos de referência ampliados gerados:\n")
print(idx)
