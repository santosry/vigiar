# Monitoramento contínuo de esquema contra locks históricos.
# Uso: Rscript data-raw/reference/monitorar_esquema.R
# Requer internet; grava resultados em data-raw/reference/validacao_online/schema_monitor.

if (requireNamespace("pkgload", quietly = TRUE)) {
  pkgload::load_all(".", quiet = TRUE)
} else {
  library(vigiar)
}

saida <- Sys.getenv(
  "VIGIAR_SAIDA_DIR",
  "data-raw/reference/validacao_online/schema_monitor"
)
locks_dir <- Sys.getenv(
  "VIGIAR_LOCKS_DIR", "data-raw/reference/schema_locks"
)

vigiar_conectar(timeout = 60, max_retries = 3)
st <- vigiar_status()
stopifnot(isTRUE(st$online), isTRUE(st$tables_ok))

mon <- vigiar_monitorar_esquema(
  locks_dir = locks_dir,
  status = st,
  saida_dir = saida
)
print(mon)

novo_dir <- file.path(saida, "schema_locks_novo")
dir.create(novo_dir, showWarnings = FALSE, recursive = TRUE)
vigiar_esquema_lock(file.path(
  novo_dir,
  sprintf(
    "vigiar_schema_lock_%s.json",
    format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
  )
))

if (identical(mon$status_geral, "alerta_critico")) {
  stop("Alerta crítico de esquema: eventos comprometem extrações anteriores.")
}
cat("Monitoramento de esquema concluído.\n")
