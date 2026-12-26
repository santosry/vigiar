# Coleta independente e ampliada de referência do painel VIGIAR.
#
# NÃO usa as funções de aquisição do pacote vigiar. Fala diretamente com o
# endpoint público do Power BI, implementa parser DSR próprio e preserva
# evidências. Realiza duas extrações independentes (A e B) com projeções em
# ordens diferentes e sessões novas para cada tabela/escopo.
#
# Tabelas:
#   - df_anual: RJ (2010-2025) e SP (2010-2025)
#   - pop:      RJ (2010-2025)
#   - df_dias:  RJ (92 municípios, 2010-2025)
#   - tb_muni:  RJ (92 municípios, todos os períodos)
#
# Uso:
#   Rscript data-raw/reference/coletar_referencia_multitabela.R
#   VIGIAR_REF_TESTE=1 Rscript ... (extrai apenas 1 município para teste)

suppressPackageStartupMessages({
  library(httr2)
  library(jsonlite)
  library(openssl)
})

BASE_URL <- paste0(
  "https://app.powerbi.com/view?r=",
  "eyJrIjoiNmRhODQwNzItNThlOS00ZmQ4LWJjZmItZDYxOTNhOTRmYmFhIiwidCI6",
  "IjlhNTU0YWQzLWI1MmItNDg2Mi1hMzZmLTg0ZDg5MWU1YzcwNSJ9"
)
API_URL <- "https://wabi-brazil-south-b-primary-api.analysis.windows.net/"
RESOURCE_KEY <- "6da84072-58e9-4fd8-bcfb-d6193a94fbaa"
MODEL_ID <- 3930757
UA <- paste0(
  "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 ",
  "(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
)

ref_dir <- "data-raw/reference"
ev_dir <- file.path(ref_dir, "evidencias")
dir.create(ev_dir, showWarnings = FALSE, recursive = TRUE)
teste <- identical(Sys.getenv("VIGIAR_REF_TESTE"), "1")

`%||%` <- function(x, y) if (is.null(x)) y else x

ref_gunzip <- function(raw_body) {
  if (length(raw_body) < 2 || raw_body[1] != 0x1f || raw_body[2] != 0x8b) {
    return(raw_body)
  }
  memDecompress(raw_body, type = "gzip")
}

ref_handshake <- function() {
  resp <- request(BASE_URL) |>
    req_user_agent(UA) |>
    req_timeout(45) |>
    req_perform()
  html <- resp_body_string(resp)
  sid <- regmatches(
    html,
    regexpr("(?<=telemetrySessionId = ')[^']+", html, perl = TRUE)
  )
  if (length(sid) == 0) stop("Nao foi possivel obter telemetrySessionId.")
  cookies_raw <- resp_headers(resp)[["set-cookie"]]
  if (is.null(cookies_raw)) {
    cookies_raw <- resp_headers(resp)[[
      which(tolower(names(resp_headers(resp))) == "set-cookie")[1]
    ]]
  }
  parts <- trimws(strsplit(paste(cookies_raw, collapse = "\n"), "\n")[[1]])
  parts <- parts[grepl("^[^=;]+=[^;]+", parts)]
  parts <- sub("^([^=;]+=[^;]+).*$", "\\1", parts)
  list(sid = sid, cookies = paste(unique(parts), collapse = "; "))
}

ref_where_eq <- function(tabela, coluna, valor_literal) {
  list(list(
    Condition = list(
      Comparison = list(
        ComparisonKind = 0L,
        Left = list(
          Column = list(
            Expression = list(SourceRef = list(Source = tabela)),
            Property = coluna
          )
        ),
        Right = list(Literal = list(Value = valor_literal))
      )
    )
  ))
}

ref_query_raw <- function(sessao, tabela, colunas, ordenar_por = NULL,
                          direcao = 2L, where = NULL) {
  selects <- lapply(colunas, function(col) {
    list(
      Column = list(
        Expression = list(SourceRef = list(Source = tabela)),
        Property = col
      ),
      Name = col
    )
  })
  query <- list(
    Version = 2L,
    From = list(list(Name = tabela, Entity = tabela)),
    Select = selects,
    Top = 50000L
  )
  if (!is.null(ordenar_por)) {
    query$OrderBy <- list(list(
      Direction = direcao,
      Expression = list(Column = list(
        Expression = list(SourceRef = list(Source = tabela)),
        Property = ordenar_por
      ))
    ))
  }
  if (!is.null(where)) {
    query$Where <- where
  }
  query_cmd <- list(SemanticQueryDataShapeCommand = list(
    Query = query,
    Binding = list(
      Primary = list(Groupings = list(list(
        Projections = as.list(seq.int(0L, length(colunas) - 1L))
      ))),
      Version = 1L
    )
  ))
  body <- list(
    version = 1L,
    cancelQueries = list(),
    queries = list(list(
      Query = list(Commands = list(query_cmd)),
      CacheKey = "",
      QueryId = "",
      ApplicationContext = list(
        Sources = list(),
        DatasetId = as.character(MODEL_ID)
      )
    )),
    modelId = MODEL_ID
  )
  req <- request(paste0(API_URL, "public/reports/querydata?synchronous=true")) |>
    req_headers(
      "X-PowerBI-ResourceKey" = RESOURCE_KEY,
      ActivityId = sessao$sid,
      RequestId = "00000000-0000-0000-0000-000000000003",
      Accept = "application/json",
      "Content-Type" = "application/json",
      Referer = "https://app.powerbi.com/",
      Cookie = sessao$cookies
    ) |>
    req_user_agent(UA) |>
    req_body_raw(
      toJSON(body, auto_unbox = TRUE, null = "null", digits = NA),
      type = "application/json"
    ) |>
    req_timeout(120) |>
    req_perform()
  raw <- ref_gunzip(resp_body_raw(req))
  list(raw = raw, json = fromJSON(rawToChar(raw), simplifyVector = FALSE))
}

ref_parse_dsr <- function(json) {
  data_section <- json$results[[1L]]$result$data
  if (is.null(data_section$dsr)) return(data.frame())
  ds <- data_section$dsr$DS[[1L]]
  dm0 <- ds$PH[[1L]]$DM0
  if (is.null(dm0) || length(dm0) == 0L) return(data.frame())
  descriptor <- data_section$descriptor
  col_names <- vapply(descriptor$Select, `[[`, "", "Name", USE.NAMES = FALSE)
  n_cols <- length(col_names)
  value_dicts <- ds$ValueDicts %||% list()
  first_entry <- dm0[[1L]]
  dict_names <- character(n_cols)
  if (!is.null(first_entry$S)) {
    for (j in seq_len(n_cols)) {
      dict_names[j] <- first_entry$S[[j]]$DN %||% ""
    }
  }
  prev <- rep(NA, n_cols)
  rows <- list()
  out <- 0L
  for (i in seq_along(dm0)) {
    entry <- dm0[[i]]
    if (!is.list(entry)) next
    if (is.null(entry$C) && !is.null(entry$S)) next
    repeat_mask <- as.integer(entry$R %||% 0L)
    null_keys <- c("S0", "O", "\u00d8")
    null_key <- intersect(null_keys, names(entry))
    if (length(null_key) == 0L) {
      null_key <- setdiff(names(entry), c("C", "R", "S"))
    }
    null_mask <- if (length(null_key) > 0L) {
      as.integer(entry[[null_key[1L]]] %||% 0L)
    } else {
      0L
    }
    changed <- entry$C %||% list()
    row_vals <- vector("list", n_cols)
    cursor <- 1L
    for (col in seq_len(n_cols)) {
      bit <- bitwShiftL(1L, col - 1L)
      repete <- bitwAnd(repeat_mask, bit) != 0L
      nulo <- bitwAnd(null_mask, bit) != 0L
      if (repete) {
        row_vals[[col]] <- if (i == 1L) NA else prev[[col]]
      } else if (nulo) {
        row_vals[[col]] <- NA
      } else if (cursor <= length(changed)) {
        val <- changed[[cursor]]
        cursor <- cursor + 1L
        dn <- dict_names[col]
        if (nzchar(dn) && !is.null(value_dicts[[dn]])) {
          dict <- value_dicts[[dn]]
          if (is.numeric(val)) {
            idx <- as.integer(val) + 1L
            if (idx >= 1L && idx <= length(dict)) val <- dict[[idx]]
          }
        }
        row_vals[[col]] <- val
      } else {
        row_vals[[col]] <- NA
      }
    }
    prev <- row_vals
    out <- out + 1L
    rows[[out]] <- row_vals
  }
  rows <- rows[seq_len(out)]
  if (length(rows) == 0L) return(data.frame())
  df <- as.data.frame(
    matrix(nrow = length(rows), ncol = n_cols),
    stringsAsFactors = FALSE
  )
  names(df) <- col_names
  for (i in seq_along(rows)) {
    for (j in seq_len(n_cols)) {
      val <- rows[[i]][[j]]
      df[i, j] <- if (is.null(val)) NA else val
    }
  }
  for (j in seq_len(n_cols)) {
    type_code <- descriptor$Select[[j]]$Type %||% 1L
    df[[j]] <- switch(as.character(type_code),
      `1` = as.character(df[[j]]),
      `2` = as.numeric(df[[j]]),
      `3` = as.numeric(df[[j]]),
      `4` = as.integer(df[[j]]),
      `5` = as.logical(df[[j]]),
      `6` = as.Date(as.numeric(df[[j]]), origin = "1970-01-01"),
      `7` = as.POSIXct(as.numeric(df[[j]]), origin = "1970-01-01", tz = "UTC"),
      `8` = as.numeric(df[[j]]),
      as.character(df[[j]])
    )
  }
  df
}

salvar_raw_gz <- function(raw, path) {
  con <- gzfile(path, "wb")
  writeBin(raw, con)
  close(con)
}

coletar_uma <- function(sessao, tabela, colunas, rotulo, escopo,
                        where = NULL, ordenar_por = "ano", direcao = 2L,
                        filtro_df = NULL) {
  res <- ref_query_raw(
    sessao, tabela, colunas,
    ordenar_por = ordenar_por, direcao = direcao, where = where
  )
  ts <- format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
  base <- sprintf("%s_%s_%s_%s", tabela, escopo, rotulo, ts)
  raw_path <- file.path(ev_dir, paste0(base, ".json.gz"))
  salvar_raw_gz(res$raw, raw_path)
  df <- ref_parse_dsr(res$json)
  if (!is.null(filtro_df) && nrow(df) > 0L) df <- filtro_df(df)
  list(
    df = df,
    raw_path = raw_path,
    timestamp = ts,
    query = list(where = where, colunas = colunas)
  )
}

coletar_tabela_where <- function(tabela, colunas_a, colunas_b, escopo,
                                 where, ordenar_por = "ano",
                                 filtro_df = NULL) {
  out <- list()
  for (rotulo in c("A", "B")) {
    sessao <- ref_handshake()
    cols <- if (rotulo == "A") colunas_a else colunas_b
    res <- coletar_uma(
      sessao, tabela, cols, rotulo, escopo,
      where = where, ordenar_por = ordenar_por,
      filtro_df = filtro_df
    )
    out[[rotulo]] <- res
    message(sprintf(
      "[%s %s %s] %d linhas", tabela, escopo, rotulo, nrow(res$df)
    ))
  }
  out
}

coletar_tabela_por_municipio <- function(tabela, colunas_a, colunas_b,
                                         escopo, municipios, coluna_muni,
                                         ordenar_col = "ano") {
  out <- list()
  for (rotulo in c("A", "B")) {
    sessao <- ref_handshake()
    cols <- if (rotulo == "A") colunas_a else colunas_b
    df_list <- list()
    raw_list <- list()
    query_list <- list()
    for (muni in municipios) {
      where <- ref_where_eq(tabela, coluna_muni, paste0(as.integer(muni), "L"))
      res <- ref_query_raw(
        sessao, tabela, cols,
        ordenar_por = ordenar_col, direcao = 2L, where = where
      )
      df <- ref_parse_dsr(res$json)
      if (nrow(df) > 0L) {
        if ("cod_mun" %in% names(df)) df <- df[df$cod_mun == muni, , drop = FALSE]
        if ("ID_MUNI" %in% names(df)) df <- df[df$ID_MUNI == muni, , drop = FALSE]
        if ("muni" %in% names(df)) df <- df[df$muni == muni, , drop = FALSE]
      }
      if (nrow(df) > 0L) df_list[[length(df_list) + 1L]] <- df
      raw_list[[length(raw_list) + 1L]] <- res$raw
      query_list[[length(query_list) + 1L]] <- where
      if (length(municipios) > 1L && muni %% 20L == 0L) {
        message(sprintf("  [%s %s] %s: %d/%d", tabela, rotulo, muni,
                        which(municipios == muni), length(municipios)))
      }
    }
    ts <- format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
    base <- sprintf("%s_%s_%s_%s", tabela, escopo, rotulo, ts)
    csv_path <- file.path(ev_dir, paste0(base, ".csv"))
    raw_path <- file.path(ev_dir, paste0(base, "_respostas.rds"))
    df <- if (length(df_list) > 0L) do.call(rbind, df_list) else data.frame()
    rownames(df) <- NULL
    write.csv(df, csv_path, row.names = FALSE, fileEncoding = "UTF-8")
    saveRDS(
      list(raw = raw_list, queries = query_list),
      raw_path, compress = "xz"
    )
    message(sprintf(
      "[%s %s %s] %d linhas", tabela, escopo, rotulo, nrow(df)
    ))
    out[[rotulo]] <- list(
      df = df, raw_path = raw_path, csv_path = csv_path, timestamp = ts
    )
  }
  out
}

# Municípios do RJ (códigos IBGE) a partir do cadastro local independente
muni_rj <- utils::read.csv(
  "data-raw/aplicacoes/rj/dados/muni_rj.csv",
  stringsAsFactors = FALSE
)
codigos_rj <- sort(unique(as.integer(muni_rj$cod_municipio)))
if (teste) codigos_rj <- codigos_rj[1L]

# 1. df_anual: RJ e SP, todos os anos
for (uf in c("RJ", "SP")) {
  res <- coletar_tabela_where(
    "df_anual",
    colunas_a = c("muni", "UF", "ano", "Media_pm25"),
    colunas_b = c("ano", "muni", "Media_pm25", "UF"),
    escopo = uf,
    where = ref_where_eq("df_anual", "UF", paste0("'", uf, "'")),
    ordenar_por = "ano",
    filtro_df = function(d) d[!is.na(d$UF) & d$UF == uf, , drop = FALSE]
  )
  if (teste) {
    res <- lapply(res, function(x) {
      x$df <- x$df[x$df$muni %in% codigos_rj, , drop = FALSE]
      x
    })
  }
  saveRDS(res, file.path(ev_dir, sprintf("_coleta_df_anual_%s.rds", uf)))
  for (r in names(res)) {
    write.csv(
      res[[r]]$df,
      file.path(ev_dir, sprintf("df_anual_%s_%s_%s.csv", uf, r, res[[r]]$timestamp)),
      row.names = FALSE, fileEncoding = "UTF-8"
    )
  }
}

# 2. pop: RJ, todos os anos
res_pop <- coletar_tabela_where(
  "pop",
  colunas_a = c("muni", "ano", "pop", "categoria", "UF"),
  colunas_b = c("UF", "categoria", "pop", "ano", "muni"),
  escopo = "RJ",
  where = ref_where_eq("pop", "UF", "'RJ'"),
  ordenar_por = "ano",
  filtro_df = function(d) {
    d[!is.na(d$UF) & d$UF == "RJ" & d$muni %in% codigos_rj, , drop = FALSE]
  }
)
saveRDS(res_pop, file.path(ev_dir, "_coleta_pop_RJ.rds"))
for (r in names(res_pop)) {
  write.csv(
    res_pop[[r]]$df,
    file.path(ev_dir, sprintf("pop_RJ_%s_%s.csv", r, res_pop[[r]]$timestamp)),
    row.names = FALSE, fileEncoding = "UTF-8"
  )
}

# 3. df_dias: RJ por município
res_dias <- coletar_tabela_por_municipio(
  "df_dias",
  colunas_a = c("ID_MUNI", "mes", "ano", "n_dias_oms", "n_dias_conama", "t_dias"),
  colunas_b = c("ano", "mes", "t_dias", "n_dias_conama", "n_dias_oms", "ID_MUNI"),
  escopo = "RJ", municipios = codigos_rj, coluna_muni = "ID_MUNI",
  ordenar_col = "ano"
)
saveRDS(res_dias, file.path(ev_dir, "_coleta_df_dias_RJ.rds"))

# 4. tb_muni: RJ por município
res_saude <- coletar_tabela_por_municipio(
  "tb_muni",
  colunas_a = c("Indicador", "est", "low", "high", "desfecho", "ano",
                "loc", "Alerta", "cod_mun", "populacao_2025", "habitantes"),
  colunas_b = c("cod_mun", "ano", "desfecho", "Indicador", "est", "low",
                "high", "habitantes", "populacao_2025", "Alerta", "loc"),
  escopo = "RJ", municipios = codigos_rj, coluna_muni = "cod_mun",
  ordenar_col = "ano"
)
saveRDS(res_saude, file.path(ev_dir, "_coleta_tb_muni_RJ.rds"))

cat("Coleta ampliada concluida. Execute gerar_referencia_multitabela.R\n")
