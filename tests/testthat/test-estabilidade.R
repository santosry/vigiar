# vigiar: source stability classification

.make_lock_test <- function() {
  lock <- list(
    locked_at = "2026-01-01 00:00:00",
    vigiar_version = "0.7.2",
    n_tables = 1L,
    tabelas = "df_anual",
    esquema = list(
      df_anual = list(
        ano = list(nome = "ano", tipo = "integer"),
        cod_municipio = list(nome = "cod_municipio", tipo = "integer"),
        Media_pm25 = list(nome = "Media_pm25", tipo = "numeric")
      )
    )
  )
  class(lock) <- "vigiar_schema_lock"
  lock
}

test_that("vigiar_estabilidade_fonte reports stable schema", {
  lock <- .make_lock_test()
  res <- vigiar_estabilidade_fonte(lock = lock, esquema_atual = lock$esquema)
  expect_s3_class(res, "vigiar_estabilidade_fonte")
  expect_equal(res$status_geral, "estavel")
  expect_equal(nrow(res$eventos), 0L)
  expect_false(res$compromete_extracoes_anteriores)
  expect_output(print(res), "estavel")
})

test_that("vigiar_estabilidade_fonte classifies structural changes", {
  lock <- .make_lock_test()
  atual <- lock$esquema
  atual$df_anual$Media_pm25$tipo <- "character"
  res <- vigiar_estabilidade_fonte(lock = lock, esquema_atual = atual)
  expect_equal(res$status_geral, "mudanca_estrutural")
  expect_true(res$compromete_extracoes_anteriores)
  expect_true(any(res$eventos$tipo == "tipo_alterado"))

  atual2 <- lock$esquema
  atual2$nova_tabela <- list(x = list(nome = "x", tipo = "numeric"))
  atual2$df_anual$extra <- list(nome = "extra", tipo = "numeric")
  res2 <- vigiar_estabilidade_fonte(lock = lock, esquema_atual = atual2)
  expect_true(any(res2$eventos$tipo == "tabela_adicionada"))
  expect_true(any(res2$eventos$tipo == "coluna_adicionada"))

  atual3 <- lock$esquema
  atual3$df_anual$ano <- NULL
  res3 <- vigiar_estabilidade_fonte(lock = lock, esquema_atual = atual3)
  expect_true(any(res3$eventos$tipo == "coluna_removida"))
  expect_true(any(res3$eventos$tipo == "estrutura_temporal_geografica"))
  expect_true(res3$compromete_extracoes_anteriores)
})

test_that("vigiar_estabilidade_fonte detects possible semantic rename", {
  lock <- .make_lock_test()
  atual <- lock$esquema
  atual$df_anual$Media_pm25 <- NULL
  atual$df_anual$pm25_media <- list(nome = "pm25_media", tipo = "numeric")
  res <- vigiar_estabilidade_fonte(lock = lock, esquema_atual = atual)
  expect_equal(res$status_geral, "mudanca_semantica")
  expect_true(any(res$eventos$tipo == "possivel_renomeacao"))
  expect_true(res$compromete_extracoes_anteriores)
})

test_that("vigiar_estabilidade_fonte classifies status and errors", {
  res_timeout <- vigiar_estabilidade_fonte(
    status = list(online = FALSE, tables_ok = FALSE, erro_tipo = "timeout")
  )
  expect_equal(res_timeout$status_geral, "indisponivel")
  expect_equal(res_timeout$eventos$categoria, "indisponibilidade_temporaria")

  res_comm <- vigiar_estabilidade_fonte(
    status = list(online = FALSE, tables_ok = FALSE)
  )
  expect_equal(res_comm$eventos$categoria, "falha_comunicacao")

  res_tab <- vigiar_estabilidade_fonte(
    status = list(
      online = TRUE, tables_ok = FALSE,
      new_tables = "nova", missing_tables = character(0)
    )
  )
  expect_equal(res_tab$status_geral, "mudanca_estrutural")
  expect_false(res_tab$compromete_extracoes_anteriores)

  res_tab2 <- vigiar_estabilidade_fonte(
    status = list(
      online = TRUE, tables_ok = FALSE,
      new_tables = character(0), missing_tables = "sumiu"
    )
  )
  expect_true(res_tab2$compromete_extracoes_anteriores)

  res_err <- vigiar_estabilidade_fonte(erro = "timeout ao conectar")
  expect_equal(res_err$eventos$categoria, "indisponibilidade_temporaria")
  res_err2 <- vigiar_estabilidade_fonte(erro = "HTTP 403 sessao expirada")
  expect_equal(res_err2$eventos$categoria, "falha_comunicacao")
  res_err3 <- vigiar_estabilidade_fonte(erro = simpleError("falha geral"))
  expect_equal(res_err3$eventos$categoria, "falha_comunicacao")
})

test_that("vigiar_estabilidade_fonte detects content changes", {
  res <- vigiar_estabilidade_fonte(checksums = list(anterior = "abc", atual = "def"))
  expect_equal(res$status_geral, "alteracao_conteudo")
  expect_true(res$compromete_extracoes_anteriores)

  res2 <- vigiar_estabilidade_fonte(checksums = list(anterior = "abc", atual = "abc"))
  expect_equal(res2$status_geral, "estavel")
})

test_that("vigiar_estabilidade_fonte accepts lock path and validates input", {
  .vigiar_local_reset()
  .vigiar_env$esquema <- .make_lock_test()$esquema
  path <- tempfile(fileext = ".json")
  on.exit(unlink(path), add = TRUE)
  suppressMessages(vigiar_esquema_lock(path))

  res <- vigiar_estabilidade_fonte(lock = path, esquema_atual = .make_lock_test()$esquema)
  expect_equal(res$status_geral, "estavel")

  expect_error(vigiar_estabilidade_fonte(), "Informe ao menos")
})

test_that("vigiar_monitorar_esquema consolidates historical locks and alerts", {
  dir <- file.path(tempdir(), paste0("locks-", as.integer(runif(1, 1, 1e9))))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)

  schema_ok <- list(
    df_anual = list(
      ano = list(nome = "ano", tipo = "integer"),
      Media_pm25 = list(nome = "Media_pm25", tipo = "numeric")
    )
  )
  schema_changed <- list(
    df_anual = list(
      ano = list(nome = "ano", tipo = "integer"),
      Media_pm25 = list(nome = "Media_pm25", tipo = "character")
    )
  )
  lock1 <- list(
    locked_at = "2026-07-19 10:00:00", vigiar_version = "0.7.2",
    tabelas = c("df_anual"), esquema = schema_ok
  )
  class(lock1) <- "vigiar_schema_lock"
  jsonlite::write_json(
    lock1, file.path(dir, "lock_2026-07-19.json"),
    auto_unbox = TRUE, null = "null", force = TRUE
  )
  lock2 <- list(
    locked_at = "2026-12-21 10:00:00", vigiar_version = "0.8.0",
    tabelas = c("df_anual"), esquema = schema_ok
  )
  class(lock2) <- "vigiar_schema_lock"
  jsonlite::write_json(
    lock2, file.path(dir, "lock_2026-12-21.json"),
    auto_unbox = TRUE, null = "null", force = TRUE
  )

  m_ok <- vigiar_monitorar_esquema(dir, esquema_atual = schema_ok)
  expect_s3_class(m_ok, "vigiar_monitoramento_esquema")
  expect_equal(m_ok$status_geral, "estavel")
  expect_equal(nrow(m_ok$eventos), 0L)
  expect_equal(m_ok$lock_mais_recente, "lock_2026-12-21.json")
  expect_output(print(m_ok), "Monitoramento de esquema")

  m_alert <- vigiar_monitorar_esquema(dir, esquema_atual = schema_changed)
  expect_equal(m_alert$status_geral, "alerta_critico")
  expect_true(nrow(m_alert$alertas) > 0L)
  expect_true(all(m_alert$alertas$compromete_extracoes_anteriores))

  out <- file.path(dir, "saida")
  m_out <- vigiar_monitorar_esquema(dir, esquema_atual = schema_ok, saida_dir = out)
  expect_true(file.exists(file.path(out, "monitoramento_esquema_comparacoes.csv")))
  expect_true(file.exists(file.path(out, "monitoramento_esquema_eventos.csv")))
  expect_true(file.exists(file.path(out, "monitoramento_esquema_resumo.json")))

  expect_error(vigiar_monitorar_esquema(file.path(dir, "nao_existe"),
                                        esquema_atual = schema_ok),
               "nao encontrado")
  expect_error(vigiar_monitorar_esquema(dir, esquema_atual = NULL),
               "esquema_atual")
})
