# vigiar: concordance between package data and the original VIGIAR panel

.make_painel_ref <- function(dados) {
  ref <- as.data.frame(dados)
  ref$pm25_media_anual <- ref$pm25_media_anual
  ref
}

test_that("vigiar_concordancia detects identical data", {
  ref <- .make_painel_ref(pm25_rj_sample)
  conc <- vigiar_concordancia(
    pm25_rj_sample, ref,
    chaves = c("cod_municipio", "ano")
  )

  expect_s3_class(conc, "vigiar_concordancia")
  expect_equal(conc$status, "identico")
  expect_equal(conc$n_pareadas, nrow(ref))
  expect_equal(conc$n_apenas_pacote, 0L)
  expect_equal(conc$n_apenas_painel, 0L)
  expect_equal(conc$metricas$mae, 0)
  expect_equal(conc$metricas$rmse, 0)
  expect_equal(conc$metricas$concordancia_pct, 100)
  expect_equal(conc$metricas$correlacao_pearson, 1)
  expect_equal(conc$metricas$ccc, 1)
  expect_equal(nrow(conc$divergencias), 0L)
  expect_true("erro" %in% names(conc$comparacao))
  expect_true("cod_municipio" %in% names(conc$comparacao))
})

test_that("vigiar_concordancia computes error metrics and divergences", {
  ref <- as.data.frame(pm25_rj_sample)
  ref$pm25_media_anual <- ref$pm25_media_anual + 0.05

  conc <- vigiar_concordancia(
    pm25_rj_sample, ref,
    chaves = c("cod_municipio", "ano"),
    tolerancia = 0.01
  )

  expect_equal(conc$status, "divergente")
  expect_equal(conc$metricas$vies, -0.05, tolerance = 1e-8)
  expect_equal(conc$metricas$mae, 0.05, tolerance = 1e-8)
  expect_equal(conc$metricas$rmse, 0.05, tolerance = 1e-8)
  expect_equal(conc$metricas$concordancia_pct, 0)
  expect_equal(nrow(conc$divergencias), nrow(ref))
  expect_true(all(conc$divergencias$divergente))
  expect_equal(conc$metricas$correlacao_pearson, 1, tolerance = 1e-8)
  expect_true(conc$metricas$ccc < 1)
})

test_that("vigiar_concordancia handles partial overlap and missing values", {
  ref <- as.data.frame(pm25_rj_sample)[1:12, ]
  ref$pm25_media_anual[2] <- NA
  ref$ano[1] <- 1999L

  conc <- vigiar_concordancia(
    pm25_rj_sample, ref,
    chaves = c("cod_municipio", "ano")
  )

  expect_equal(conc$n_pacote, nrow(pm25_rj_sample))
  expect_equal(conc$n_painel, nrow(ref))
  expect_equal(conc$n_pareadas, nrow(ref) - 1L)
  expect_equal(conc$n_apenas_pacote, nrow(pm25_rj_sample) - (nrow(ref) - 1L))
  expect_equal(conc$n_apenas_painel, 1L)
  expect_equal(conc$n_pareadas_na, 1L)
  expect_equal(conc$n_comparaveis, nrow(ref) - 2L)
})

test_that("vigiar_concordancia ignores rows with incomplete keys", {
  ref <- as.data.frame(pm25_rj_sample)
  ref$ano[1] <- NA

  conc <- vigiar_concordancia(
    pm25_rj_sample, ref,
    chaves = c("cod_municipio", "ano")
  )

  expect_equal(conc$n_chaves_incompletas_painel, 1L)
  expect_equal(conc$n_chaves_incompletas_pacote, 0L)
  expect_equal(conc$n_apenas_pacote, 1L)
})

test_that("vigiar_concordancia auto-detects keys and value columns", {
  ref <- as.data.frame(pm25_rj_sample)
  names(ref)[names(ref) == "cod_municipio"] <- "muni"
  names(ref)[names(ref) == "pm25_media_anual"] <- "Media_pm25"

  conc <- vigiar_concordancia(pm25_rj_sample, ref)

  expect_equal(conc$chaves, c("cod_municipio", "ano"))
  expect_equal(conc$coluna_pacote, "pm25_media_anual")
  expect_equal(conc$coluna_painel, "Media_pm25")
  expect_equal(conc$status, "identico")
})

test_that("vigiar_concordancia supports monthly keys", {
  base <- data.frame(
    cod_municipio = rep(330455L, 4L),
    ano = rep(2022L, 4L),
    mes = 1:4,
    pm25_media = c(10, 11, 12, 13)
  )
  ref <- base
  ref$pm25_media <- ref$pm25_media + c(0, 0.5, 0, 0)

  conc <- vigiar_concordancia(base, ref, chaves = c("cod_municipio", "ano", "mes"))

  expect_equal(conc$n_pareadas, 4L)
  expect_equal(sum(conc$divergencias$divergente), 1L)
  expect_equal(conc$divergencias$mes, "2")
})

test_that("vigiar_concordancia evaluates classification agreement by thresholds", {
  base <- data.frame(
    cod_municipio = 330001:330006,
    ano = 2022L,
    pm25_media_anual = c(4, 6, 9, 11, 16, 28)
  )
  ref <- base
  ref$pm25_media_anual <- c(4, 6, 9.5, 10.5, 15.5, 28)

  conc <- vigiar_concordancia(base, ref, limiares = c(5, 15, 25))

  expect_s3_class(conc$classificacao, "tbl_df")
  expect_equal(nrow(conc$classificacao), 3L)
  expect_equal(conc$classificacao$acordo_pct, rep(100, 3))
  expect_equal(conc$classificacao$kappa, rep(1, 3))
  expect_equal(conc$classificacao$n_acima_pacote, c(5L, 2L, 1L))
  expect_equal(conc$classificacao$n_acima_painel, c(5L, 2L, 1L))
})

test_that("vigiar_concordancia handles empty comparable set", {
  base <- data.frame(cod_municipio = 330001L, ano = 2022L, pm25_media = 10)
  ref <- data.frame(cod_municipio = 330001L, ano = 2023L, pm25_media = 10)

  conc <- vigiar_concordancia(base, ref, tolerancia = 0.01, limiares = 5)

  expect_equal(conc$n_comparaveis, 0L)
  expect_equal(conc$status, "sem_dados")
  expect_true(is.na(conc$metricas$mae))
  expect_null(conc$classificacao)
  expect_output(print(conc), "Status: sem_dados")
})

test_that("vigiar_concordancia reads CSV paths", {
  ref <- as.data.frame(pm25_rj_sample)
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path), add = TRUE)
  utils::write.csv(ref, path, row.names = FALSE)

  conc <- vigiar_concordancia(pm25_rj_sample, path)
  expect_equal(conc$status, "identico")
})

test_that("vigiar_concordancia rejects duplicate and invalid inputs", {
  base <- data.frame(
    cod_municipio = c(330001L, 330001L),
    ano = c(2022L, 2022L),
    pm25_media = c(10, 11)
  )
  expect_error(
    vigiar_concordancia(base, base, chaves = c("cod_municipio", "ano")),
    "Chaves duplicadas"
  )
  expect_error(vigiar_concordancia(1:3, base), "data.frame")
  expect_error(
    vigiar_concordancia(
      data.frame(x = 1, y = 2),
      data.frame(x = 1, y = 3)
    ),
    "colunas-chave"
  )
  expect_error(
    vigiar_concordancia(base[1, ], base[1, ], chaves = "inexistente"),
    "ausente"
  )
  expect_error(
    vigiar_concordancia(
      data.frame(cod_municipio = 1L, ano = 2022L),
      data.frame(cod_municipio = 1L, ano = 2022L),
      chaves = c("cod_municipio", "ano")
    ),
    "coluna de valor"
  )
})

test_that("print.vigiar_concordancia reports summary and classification", {
  ref <- as.data.frame(pm25_rj_sample)
  ref$pm25_media_anual <- ref$pm25_media_anual + 0.5
  conc <- vigiar_concordancia(
    pm25_rj_sample, ref,
    chaves = c("cod_municipio", "ano"),
    limiares = 10
  )

  expect_output(print(conc), "Concordancia vigiar x painel VIGIAR")
  expect_output(print(conc), "Classificacao por limiar")
  expect_output(print(conc), "Divergencias")
  expect_invisible(print(conc))
})


test_that("vigiar_concordancia reports exact agreement, relative error and sensitivity", {
  base <- data.frame(
    cod_municipio = 330001:330004,
    ano = 2022L,
    pm25_media_anual = c(10, 20, 30, 40)
  )
  ref <- base
  ref$pm25_media_anual <- c(10, 21, 30.5, 40)
  ref$pm25_media_anual[1] <- 0

  conc <- vigiar_concordancia(
    base, ref,
    tolerancia = 0.5,
    tolerancias = c(0.01, 0.5, 1)
  )

  expect_equal(conc$metricas$n_exatos, 1L)
  expect_equal(conc$metricas$concordancia_exata_pct, 25)
  expect_equal(conc$metricas$n_dentro_tolerancia, 2L)
  expect_equal(conc$metricas$concordancia_pct, 50)
  expect_true(conc$metricas$erro_relativo_medio_pct > 0)
  expect_equal(conc$metricas$n_erro_relativo_na, 1L)
  expect_s3_class(conc$sensibilidade, "tbl_df")
  expect_equal(nrow(conc$sensibilidade), 3L)
  expect_equal(conc$sensibilidade$concordancia_pct, c(25, 50, 75))
  expect_output(print(conc), "Sensibilidade a tolerancia")
  expect_equal(conc$status, "divergente")
})

test_that("vigiar_concordancia supports categorical indicators", {
  base <- data.frame(
    cod_municipio = 330001:330005,
    ano = 2022L,
    categoria = c("baixo", "medio", "alto", "alto", "medio"),
    stringsAsFactors = FALSE
  )
  ref <- base
  ref$categoria[2] <- "alto"

  conc <- vigiar_concordancia(base, ref)

  expect_equal(conc$tipo, "categorico")
  expect_equal(conc$metricas$n_exatos, 4L)
  expect_equal(conc$metricas$concordancia_exata_pct, 80)
  expect_true(is.finite(conc$metricas$kappa))
  expect_true(is.na(conc$metricas$mae))
  expect_equal(nrow(conc$divergencias), 1L)
  expect_equal(conc$divergencias$cod_municipio, "330002")
  expect_output(print(conc), "tipo: categorico")
  expect_equal(conc$status, "divergente")

  conc2 <- vigiar_concordancia(base, base, tipo = "categorico")
  expect_equal(conc2$status, "identico")
})

test_that("vigiar_concordancia handles categorical with all concordant and zero variance", {
  base <- data.frame(
    cod_municipio = 330001:330003,
    ano = 2022L,
    categoria = c("a", "a", "a"),
    stringsAsFactors = FALSE
  )
  conc <- vigiar_concordancia(base, base, tipo = "categorico")
  expect_equal(conc$status, "identico")
  expect_true(is.na(conc$metricas$kappa))
  expect_equal(conc$metricas$concordancia_pct, 100)
})

test_that("vigiar_concordancia computes deterministic bootstrap intervals", {
  base <- data.frame(
    cod_municipio = 330001:330010,
    ano = 2022L,
    pm25_media_anual = c(10, 20, 30, 40, 50, 60, 70, 80, 90, 100)
  )
  ref <- base
  ref$pm25_media_anual <- ref$pm25_media_anual + c(0, 0.1, -0.1, 0.2, 0, 0, 0, 0, 0, 0)

  conc1 <- vigiar_concordancia(
    base, ref,
    tolerancia = 0.15,
    limiares = c(25, 75),
    n_bootstrap = 300,
    seed = 42
  )
  conc2 <- vigiar_concordancia(
    base, ref,
    tolerancia = 0.15,
    limiares = c(25, 75),
    n_bootstrap = 300,
    seed = 42
  )

  expect_false(is.null(conc1$bootstrap))
  expect_equal(conc1$bootstrap$n_reamostragens, 300L)
  expect_equal(conc1$bootstrap$metricas, conc2$bootstrap$metricas)
  expect_setequal(
    conc1$bootstrap$metricas$metrica,
    c("vies", "mae", "rmse", "ccc", "concordancia_pct")
  )
  expect_true(all(
    conc1$bootstrap$metricas$ic95_inferior <=
      conc1$bootstrap$metricas$ic95_superior
  ))
  expect_true(all(
    c("acordo_ic95_inferior", "acordo_ic95_superior") %in%
      names(conc1$classificacao)
  ))
  expect_true(all(
    c("kappa_ic95_inferior", "kappa_ic95_superior") %in%
      names(conc1$classificacao)
  ))
  expect_output(print(conc1), "Bootstrap")
})

test_that("vigiar_concordancia bootstraps categorical indicators", {
  base <- data.frame(
    cod_municipio = 330001:330008,
    ano = 2022L,
    categoria = c("baixo", "baixo", "medio", "medio", "alto", "alto", "alto", "baixo"),
    stringsAsFactors = FALSE
  )
  ref <- base
  ref$categoria[1] <- "medio"

  conc <- vigiar_concordancia(
    base, ref,
    n_bootstrap = 200,
    seed = 7
  )

  expect_equal(conc$tipo, "categorico")
  expect_equal(
    conc$bootstrap$metricas$metrica,
    c("concordancia_exata_pct", "kappa")
  )
  expect_true(all(conc$bootstrap$metricas$n_reamostragens == 200L))
})

test_that("vigiar_concordancia handles bootstrap edge cases", {
  base <- data.frame(cod_municipio = 330001L, ano = 2022L, pm25_media = 10)
  ref <- base
  ref$pm25_media <- 11

  conc <- vigiar_concordancia(base, ref, n_bootstrap = 100, seed = 1)
  expect_null(conc$bootstrap)

  conc0 <- vigiar_concordancia(base, ref, n_bootstrap = 0L)
  expect_null(conc0$bootstrap)

  expect_error(
    vigiar_concordancia(base, ref, n_bootstrap = -1),
    "n_bootstrap"
  )
  expect_error(
    vigiar_concordancia(base, ref, n_bootstrap = 10, conf_level = 1.5),
    "conf_level"
  )
})
