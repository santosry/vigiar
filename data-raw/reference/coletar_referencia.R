# Coleta independente de referência do painel VIGIAR (Power BI público).
#
# Este script NÃO usa as funções de aquisição do pacote vigiar.
# Ele fala diretamente com o endpoint público do Power BI, implementa o
# próprio parser do formato colunar DSR e preserva a resposta bruta como
# evidência documental. Duas extracoes independentes (A e B) usam
# projecoes de colunas em ordens diferentes e sessões novas; os valores
# são comparados antes de compor o banco de referência.
#
# Uso:
#   Rscript data-raw/reference/coletar_referencia.R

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
    cookies_raw <- resp_headers(resp)[[which(tolower(names(resp_headers(resp))) == "set-cookie")[1]]]
  }
  parts <- trimws(strsplit(paste(cookies_raw, collapse = "\n"), "\n")[[1]])
  parts <- parts[grepl("^[^=;]+=[^;]+", parts)]
  parts <- sub("^([^=;]+=[^;]+).*$", "\\1", parts)
  list(sid = sid, cookies = paste(unique(parts), collapse = "; "))
}

ref_schema <- function(sessao, out_json) {
  url <- sprintf("%spublic/reports/%s/conceptualschema", API_URL, RESOURCE_KEY)
  resp <- request(url) |>
    req_headers(
      "X-PowerBI-ResourceKey" = RESOURCE_KEY,
      ActivityId = sessao$sid,
      RequestId = "00000000-0000-0000-0000-000000000002",
      Accept = "application/json",
      Referer = "https://app.powerbi.com/",
      Cookie = sessao$cookies
    ) |>
    req_user_agent(UA) |>
    req_timeout(45) |>
    req_perform()
  raw <- ref_gunzip(resp_body_raw(resp))
  con <- gzfile(out_json, "wb")
  writeBin(raw, con)
  close(con)
  raw
}

ref_query_raw <- function(sessao, tabela, colunas, ordenar_por = "ano", direcao = 2L) {
  selects <- lapply(colunas, function(col) {
    list(
      Column = list(
        Expression = list(SourceRef = list(Source = tabela)),
        Property = col
      ),
      Name = col
    )
  })
  query_cmd <- list(
    SemanticQueryDataShapeCommand = list(
      Query = list(
        Version = 2L,
        From = list(list(Name = tabela, Entity = tabela)),
        Select = selects,
        Top = 50000L
      ),
      Binding = list(
        Primary = list(Groupings = list(list(
          Projections = as.list(seq.int(0L, length(colunas) - 1L))
        ))),
        Version = 1L
      )
    )
  )
  if (!is.null(ordenar_por)) {
    query_cmd$SemanticQueryDataShapeCommand$Query$OrderBy <- list(list(
      Direction = direcao,
      Expression = list(Column = list(
        Expression = list(SourceRef = list(Source = tabela)),
        Property = ordenar_por
      ))
    ))
  }
  body <- list(
    version = 1L,
    cancelQueries = list(),
    queries = list(list(
      Query = list(Commands = list(query_cmd)),
      CacheKey = "",
      QueryId = "",
      ApplicationContext = list(Sources = list(), DatasetId = as.character(MODEL_ID))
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
  ds <- data_section$dsr$DS[[1L]]
  ph <- ds$PH[[1L]]
  dm0 <- ph$DM0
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
    null_key <- "S0"
    if (!null_key %in% names(entry)) {
      null_key <- "O"
      if (!null_key %in% names(entry)) null_key <- character(0)
    }
    null_mask <- if (length(null_key) > 0) {
      as.integer(entry[[null_key]] %||% 0L)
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
        row_vals[[col]] <- prev[[col]]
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
  df <- as.data.frame(matrix(nrow = length(rows), ncol = n_cols), stringsAsFactors = FALSE)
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

`%||%` <- function(x, y) if (is.null(x)) y else x

coletar <- function(colunas, rotulo) {
  sessao <- ref_handshake()
  res <- ref_query_raw(sessao, "df_anual", colunas, ordenar_por = "ano", direcao = 2L)
  ts <- format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
  raw_path <- file.path(ev_dir, sprintf("df_anual_%s_%s.json.gz", rotulo, ts))
  con <- gzfile(raw_path, "wb")
  writeBin(res$raw, con)
  close(con)
  df <- ref_parse_dsr(res$json)
  df <- as.data.frame(lapply(df, function(x) x), stringsAsFactors = FALSE)
  df <- df[df$ano %in% 2020:2022, , drop = FALSE]
  csv_path <- file.path(ev_dir, sprintf("df_anual_%s_%s.csv", rotulo, ts))
  write.csv(df, csv_path, row.names = FALSE, fileEncoding = "UTF-8")
  list(df = df, raw_path = raw_path, csv_path = csv_path, ts = ts)
}

# Duas extracoes independentes: projecoes em ordens diferentes e sessões novas.
ext_a <- coletar(c("muni", "UF", "ano", "Media_pm25"), "A")
ext_b <- coletar(c("ano", "muni", "Media_pm25", "UF"), "B")

chave_a <- paste(ext_a$df$muni, ext_a$df$ano, sep = "|")
chave_b <- paste(ext_b$df$muni, ext_b$df$ano, sep = "|")
a <- ext_a$df[, c("muni", "UF", "ano", "Media_pm25")]
b <- ext_b$df[, c("muni", "UF", "ano", "Media_pm25")]
a$muni <- as.integer(a$muni); a$ano <- as.integer(a$ano); a$Media_pm25 <- as.numeric(a$Media_pm25)
b$muni <- as.integer(b$muni); b$ano <- as.integer(b$ano); b$Media_pm25 <- as.numeric(b$Media_pm25)
a <- a[order(a$muni, a$ano), ]; b <- b[order(b$muni, b$ano), ]
rownames(a) <- NULL; rownames(b) <- NULL
if (!isTRUE(all.equal(a, b, tolerance = 0))) {
  stop("Dupla conferencia falhou: as duas extracoes independentes diferem.")
}
cat(sprintf(
  "Dupla extracao independente identica: %d linhas, %d municipios, anos %s-%s.\n",
  nrow(a), length(unique(a$muni)), min(a$ano, na.rm = TRUE), max(a$ano, na.rm = TRUE)
))

# As evidências brutas e a dupla extracao foram preservadas. O banco final
# dos 92 municípios do RJ (2021-2022) e gerado por:
#   Rscript data-raw/reference/gerar_referencia_rj.R
cat("Evidencias coletadas. Execute data-raw/reference/gerar_referencia_rj.R para gerar o banco final.
")
