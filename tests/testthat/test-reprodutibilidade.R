# vigiar: reproducibility assessment

test_that("vigiar_avaliar_reprodutibilidade checks deterministic processing", {
  res <- vigiar_avaliar_reprodutibilidade(
    pm25_rj_sample,
    processador = function(x) process_pm25(x, tipo = "anual"),
    n_repeticoes = 3L
  )
  expect_s3_class(res, "vigiar_reprodutibilidade")
  expect_true(res$identico)
  expect_equal(length(unique(res$checksums)), 1L)
  expect_equal(res$status, "reproduzivel")
  expect_true(res$metadados_preservados)
  expect_output(print(res), "reproduzivel")
})

test_that("vigiar_avaliar_reprodutibilidade flags checksum-only assessment", {
  res <- vigiar_avaliar_reprodutibilidade(pm25_rj_sample, n_repeticoes = 2L)
  expect_true(res$identico)
  expect_equal(res$status, "reproduzivel_com_ressalvas")
  expect_true(any(grepl("Sem processador", res$detalhes)))
})

test_that("vigiar_avaliar_reprodutibilidade detects dropping metadata", {
  sem_meta <- function(x) {
    y <- as.data.frame(x)
    attr(y, "vigiar_tabela") <- NULL
    y
  }
  res <- vigiar_avaliar_reprodutibilidade(
    pm25_rj_sample,
    processador = sem_meta,
    n_repeticoes = 2L
  )
  expect_true(res$identico)
  expect_false(res$metadados_preservados)
  expect_equal(res$status, "reproduzivel_com_ressalvas")
})

test_that("vigiar_avaliar_reprodutibilidade detects non-deterministic processing", {
  contador <- new.env(parent = emptyenv())
  contador$n <- 0L
  instavel <- function(x) {
    contador$n <- contador$n + 1L
    x$pm25_media_anual[1] <- x$pm25_media_anual[1] + contador$n
    x
  }
  res <- vigiar_avaliar_reprodutibilidade(
    pm25_rj_sample,
    processador = instavel,
    n_repeticoes = 3L
  )
  expect_false(res$identico)
  expect_equal(res$status, "nao_reproduzivel")
  expect_true(any(grepl("Checksums diferiram", res$detalhes)))
})

test_that("vigiar_avaliar_reprodutibilidade verifies snapshots", {
  snap <- vigiar_snapshot(dados = pm25_rj_sample, tabela = "df_anual")
  res <- vigiar_avaliar_reprodutibilidade(
    pm25_rj_sample,
    processador = function(x) x,
    snapshot = snap
  )
  expect_true(res$snapshot_integro)
  expect_true(res$snapshot_coerente)
  expect_equal(res$status, "reproduzivel")
  expect_output(print(res), "Snapshot integro")

  snap_corrompido <- snap
  snap_corrompido$dados$pm25_media_anual[1] <- 999
  res2 <- vigiar_avaliar_reprodutibilidade(
    pm25_rj_sample,
    processador = function(x) x,
    snapshot = snap_corrompido
  )
  expect_false(res2$snapshot_integro)
  expect_false(res2$snapshot_coerente)
  expect_equal(res2$status, "nao_reproduzivel")
})

test_that("vigiar_avaliar_reprodutibilidade validates inputs", {
  expect_error(vigiar_avaliar_reprodutibilidade(1:3), "data.frame")
  expect_error(
    vigiar_avaliar_reprodutibilidade(pm25_rj_sample, n_repeticoes = 1L),
    "n_repeticoes"
  )
  expect_error(
    vigiar_avaliar_reprodutibilidade(pm25_rj_sample, processador = 1),
    "processador"
  )
  expect_error(
    vigiar_avaliar_reprodutibilidade(pm25_rj_sample, snapshot = list()),
    "snapshot"
  )
  expect_error(
    vigiar_avaliar_reprodutibilidade(
      pm25_rj_sample,
      processador = function(x) 1:3
    ),
    "data.frame"
  )
})
