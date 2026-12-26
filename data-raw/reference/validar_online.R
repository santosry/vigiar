# Executa a validação online contra o painel VIGIAR e registra o histórico.
# Requer acesso a internet. Usa o pacote vigiar (versão local do repositório).

if (requireNamespace("pkgload", quietly = TRUE)) {
  pkgload::load_all(".", quiet = TRUE)
} else {
  library(vigiar)
}

library(dplyr)

protocolo <- vigiar_protocolo_concordancia()
cat("Protocolo:", protocolo$protocolo$versao,
    "SHA-256:", protocolo$sha256, "
")
cfg_tab <- Filter(
  function(x) identical(x$tabela, "df_anual"),
  protocolo$protocolo$tabelas
)[[1]]
seed_boot <- as.integer(protocolo$protocolo$bootstrap$semente)
n_boot <- as.integer(protocolo$protocolo$bootstrap$n_reamostragens)
nivel_boot <- as.numeric(protocolo$protocolo$bootstrap$nivel_confianca)
limiares_prot <- as.numeric(unlist(protocolo$protocolo$limiares))
sens_prot <- as.numeric(unlist(protocolo$protocolo$sensibilidade_tolerancias))

dir_ev <- "data-raw/reference/evidencias"
dir_val <- "data-raw/reference/validacao_online"
dir.create(dir_ev, showWarnings = FALSE, recursive = TRUE)
dir.create(dir_val, showWarnings = FALSE, recursive = TRUE)
stamp <- format(Sys.Date(), "%Y-%m-%d")

vigiar_conectar(timeout = 60, max_retries = 2)
st <- vigiar_status()
print(st)

# 1. Estabilidade da fonte: cria lock do esquema atual e classifica eventos
lock_path <- file.path(dir_ev, paste0("vigiar_schema_lock_", stamp, ".json"))
vigiar_esquema_lock(lock_path)
estab <- vigiar_estabilidade_fonte(
  lock = lock_path,
  esquema_atual = .vigiar_env$esquema,
  status = st
)
estab_hist <- if (file.exists("tests/testthat/vigiar_schema_lock.json")) {
  vigiar_estabilidade_fonte(
    lock = "tests/testthat/vigiar_schema_lock.json",
    esquema_atual = .vigiar_env$esquema,
    status = st
  )
} else {
  NULL
}
write.csv(
  estab$eventos,
  file.path(dir_ev, paste0("estabilidade_fonte_eventos_", stamp, ".csv")),
  row.names = FALSE
)
saveRDS(
  list(atual = estab, historico = estab_hist, status = st),
  file.path(dir_ev, paste0("estabilidade_fonte_", stamp, ".rds"))
)
cat("Estabilidade atual:", estab$status_geral,
    "| eventos:", nrow(estab$eventos), "\n")
if (!is.null(estab_hist)) {
  cat("Estabilidade vs lock do repositorio:", estab_hist$status_geral,
      "| eventos:", nrow(estab_hist$eventos), "\n")
}

# 2. Baixar e processar df_anual (RJ) e avaliar concordância com a referência
dados_raw <- vigiar_baixar_rj("df_anual", strategy = "year")
pm25 <- process_pm25(dados_raw, tipo = "anual")

ref <- vigiar_referencia_ler(
  "data-raw/reference/referencia_df_anual_rj_2021_2022.csv",
  validar = FALSE
)
tol <- vigiar_tolerancia_indicador("pm25_media_anual")
stopifnot(isTRUE(all.equal(tol, as.numeric(cfg_tab$tolerancia_absoluta))))
conc <- vigiar_concordancia(
  pm25, ref,
  chaves = c("cod_municipio", "ano"),
  col_valor_pacote = "pm25_media_anual",
  col_valor_painel = "valor_painel",
  tolerancia = tol,
  limiares = limiares_prot,
  tolerancias = sens_prot,
  n_bootstrap = n_boot,
  conf_level = nivel_boot,
  seed = seed_boot
)
print(conc)

# Preenche valor_pacote na referência sem alterar o valor_painel
mapa <- conc$comparacao[, c("cod_municipio", "ano", "valor_pacote")]
mapa$cod_municipio <- as.integer(mapa$cod_municipio)
mapa$ano <- as.integer(mapa$ano)
ref$valor_pacote <- NULL
ref <- left_join(ref, mapa, by = c("cod_municipio", "ano"))
colunas_ref <- c(
  "id_referencia", "indicador", "tabela_vigiar", "cod_municipio",
  "municipio", "ano", "mes", "valor_painel", "valor_pacote",
  "data_consulta", "filtros", "precisao_numerica", "fonte_referencia",
  "evidencia_documental", "conferente_1", "conferente_2",
  "valor_conferencia_1", "valor_conferencia_2", "observacoes"
)
ref <- ref[, colunas_ref]
val_ref <- vigiar_referencia_validar(ref, exigir_dupla = TRUE)
print(val_ref)
if (!val_ref$ok) stop("Referencia invalida apos preencher valor_pacote.")

# 3. Salvar evidências da concordância
write.csv(
  conc$comparacao,
  file.path(dir_ev, paste0("concordancia_df_anual_", stamp, ".csv")),
  row.names = FALSE
)
write.csv(
  conc$sensibilidade,
  file.path(dir_ev, paste0("concordancia_sensibilidade_", stamp, ".csv")),
  row.names = FALSE
)
write.csv(
  conc$classificacao,
  file.path(dir_ev, paste0("concordancia_limiares_", stamp, ".csv")),
  row.names = FALSE
)
writeLines(
  jsonlite::toJSON(
    list(
      data = stamp,
      vigiar_version = as.character(utils::packageVersion("vigiar")),
      checksum_dados = vigiar_checksum(pm25),
      protocolo_sha256 = protocolo$sha256,
      n_comparaveis = conc$n_comparaveis,
      tolerancia = tol,
      status = conc$status,
      metricas = conc$metricas,
      bootstrap = conc$bootstrap$metricas,
      classificacao = conc$classificacao,
      n_divergencias = nrow(conc$divergencias)
    ),
    auto_unbox = TRUE, pretty = TRUE
  ),
  file.path(dir_ev, paste0("concordancia_metricas_", stamp, ".json"))
)

# 3b. Intervalos bootstrap calculados pelo proprio pacote (IC95 percentil)
write.csv(
  conc$bootstrap$metricas,
  file.path(dir_ev, paste0("concordancia_bootstrap_", stamp, ".csv")),
  row.names = FALSE
)
if (!is.null(conc$bootstrap$limiares)) {
  write.csv(
    conc$bootstrap$limiares,
    file.path(dir_ev, paste0("concordancia_bootstrap_limiares_", stamp, ".csv")),
    row.names = FALSE
  )
}

# 3c. Repetibilidade da aquisicao online em tres sessoes novas
reps <- vector("list", 3L)
for (i in seq_len(3L)) {
  vigiar_desconectar()
  vigiar_conectar(timeout = 60, max_retries = 2)
  st_i <- vigiar_status()
  stopifnot(isTRUE(st_i$online), isTRUE(st_i$tables_ok))
  raw_i <- vigiar_baixar_rj("df_anual")
  pm_i <- process_pm25(raw_i, tipo = "anual")
  reps[[i]] <- tibble::tibble(
    repeticao = i,
    n_linhas = nrow(pm_i),
    n_municipios = dplyr::n_distinct(pm_i$cod_municipio),
    checksum_bruto = vigiar_checksum(raw_i),
    checksum_processado = vigiar_checksum(pm_i),
    timestamp = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  )
  vigiar_desconectar()
}
repetibilidade <- do.call(rbind, reps)
repetibilidade$identico <- length(unique(repetibilidade$checksum_processado)) == 1L
write.csv(
  repetibilidade,
  file.path(dir_ev, paste0("repetibilidade_aquisicao_", stamp, ".csv")),
  row.names = FALSE
)
print(repetibilidade)

# 4. Relatório consolidado online
val <- vigiar_validacao_completa(
  pm25,
  escopo = "rj",
  referencia = ref,
  processador = function(x) process_pm25(x, tipo = "anual"),
  estabilidade = estab,
  tolerancia = tol,
  limiares = limiares_prot,
  n_bootstrap = n_boot,
  conf_level = nivel_boot,
  seed = seed_boot,
  saida_html = file.path(dir_val, paste0("validacao_completa_", stamp, ".html")),
  saida_dir = file.path(dir_val, paste0("validacao_", stamp))
)
print(val)

# 5. Atualizar referência e manifesto com todas as evidências
ev_files <- list.files(dir_ev, full.names = TRUE)
ev_files <- ev_files[!grepl("manifesto", basename(ev_files))]
vigiar_referencia_salvar(
  ref,
  "data-raw/reference/referencia_df_anual_rj_2021_2022.csv",
  arquivos_evidencia = ev_files,
  sobrescrever = TRUE
)
write.csv(
  val$componentes,
  file.path(dir_val, paste0("componentes_", stamp, ".csv")),
  row.names = FALSE
)

# 6. Histórico das comparações
vigiar_registrar_historico(
  conc,
  "data-raw/reference/historico_comparacoes.csv"
)
vigiar_registrar_historico(
  val,
  "data-raw/reference/historico_comparacoes.csv"
)
cat("Validacao online concluida e historico atualizado.\n")
