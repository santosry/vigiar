# Validação online agendada (CI): monitoramento de esquema em locks
# históricos, repetibilidade da aquisição em sessões novas e registro do
# protocolo congelado. Não grava na árvore do repositório por padrão:
# escreve em VIGIAR_SAIDA_DIR (usado como artefato no workflow).

if (requireNamespace("pkgload", quietly = TRUE)) {
  pkgload::load_all(".", quiet = TRUE)
} else {
  library(vigiar)
}

protocolo <- vigiar_protocolo_concordancia()
saida <- Sys.getenv("VIGIAR_SAIDA_DIR", "data-raw/reference/validacao_online_ci")
dir.create(saida, showWarnings = FALSE, recursive = TRUE)
locks_dir <- Sys.getenv(
  "VIGIAR_LOCKS_DIR", "data-raw/reference/schema_locks"
)
n_rep <- suppressWarnings(as.integer(Sys.getenv("VIGIAR_REPETICOES", "5")))
if (is.na(n_rep) || n_rep < 2L) n_rep <- 5L

vigiar_conectar(timeout = 60, max_retries = 3)
st <- vigiar_status()
stopifnot(isTRUE(st$online), isTRUE(st$tables_ok))

# 1. Monitoramento do esquema contra todos os locks históricos
mon <- vigiar_monitorar_esquema(
  locks_dir = locks_dir,
  status = st,
  saida_dir = file.path(saida, "monitoramento_esquema")
)
cat("Monitoramento:", mon$status_geral,
    "| lock mais recente:", mon$lock_mais_recente, "\n")
print(mon$comparacoes)
if (nrow(mon$alertas) > 0L) {
  cat("Alertas (eventos que comprometem extrações anteriores):\n")
  print(mon$alertas)
}
if (identical(mon$status_geral, "alerta_critico")) {
  stop(
    "Alerta crítico: o esquema atual difere do lock mais recente com ",
    "evento(s) que comprometem extrações anteriores."
  )
}

# 2. Arquivar novo lock como artefato
novo_lock_dir <- file.path(saida, "schema_locks_novo")
dir.create(novo_lock_dir, showWarnings = FALSE, recursive = TRUE)
vigiar_esquema_lock(file.path(
  novo_lock_dir,
  sprintf(
    "vigiar_schema_lock_%s.json",
    format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
  )
))

# 3. Repetibilidade da aquisição online em sessões novas
tabelas <- list(
  df_anual = list(colunas = NULL, processar = function(x) process_pm25(x, tipo = "anual")),
  df_mensal = list(
    colunas = c("muni", "UF", "ano", "mes", "n_dias", "n_dias_conama"),
    processar = function(x) process_pm25(x, tipo = "mensal")
  ),
  pop = list(colunas = NULL, processar = function(x) process_populacao_exposta(x))
)
registros <- list()
for (i in seq_len(n_rep)) {
  vigiar_desconectar()
  vigiar_conectar(timeout = 60, max_retries = 3)
  st_i <- vigiar_status()
  stopifnot(isTRUE(st_i$online), isTRUE(st_i$tables_ok))
  for (tab in names(tabelas)) {
    cfg <- tabelas[[tab]]
    raw <- if (is.null(cfg$colunas)) {
      vigiar_baixar_rj(tab)
    } else {
      vigiar_baixar_rj(tab, colunas = cfg$colunas)
    }
    proc <- cfg$processar(raw)
    registros[[length(registros) + 1L]] <- tibble::tibble(
      repeticao = i,
      tabela = tab,
      n_linhas = nrow(proc),
      n_municipios = dplyr::n_distinct(proc$cod_municipio),
      checksum_bruto = vigiar_checksum(raw),
      checksum_processado = vigiar_checksum(proc),
      timestamp = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
    )
  }
  vigiar_desconectar()
}
rep_df <- do.call(rbind, registros)
utils::write.csv(
  rep_df,
  file.path(saida, "repetibilidade_aquisicao_multitabela.csv"),
  row.names = FALSE
)
identico_tab <- tapply(
  rep_df$checksum_processado, rep_df$tabela,
  function(x) length(unique(x)) == 1L
)
cat("Repetibilidade por tabela:\n")
print(identico_tab)
if (!all(identico_tab)) {
  stop("Checksums diferiram entre sessões para: ",
       paste(names(identico_tab)[!identico_tab], collapse = ", "))
}

# 4. Resumo auditável do CI
resumo <- list(
  timestamp = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
  vigiar_version = as.character(utils::packageVersion("vigiar")),
  protocolo_versao = protocolo$protocolo$versao,
  protocolo_sha256 = protocolo$sha256,
  n_repeticoes = n_rep,
  monitoramento_status = mon$status_geral,
  lock_mais_recente = mon$lock_mais_recente,
  n_eventos_esquema = nrow(mon$eventos),
  n_alertas_esquema = nrow(mon$alertas),
  repetibilidade_identica = all(identico_tab),
  tabelas = as.list(identico_tab)
)
writeLines(
  jsonlite::toJSON(resumo, auto_unbox = TRUE, pretty = TRUE),
  file.path(saida, "resumo_validacao_online_ci.json")
)
cat("Validação online CI concluída com sucesso.\n")
