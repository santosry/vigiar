# vigiar: consolidated validation report

test_that("vigiar_validacao_completa marks untested components as not evaluated", {
  val <- vigiar_validacao_completa(pm25_rj_sample, escopo = "rj")
  expect_s3_class(val, "vigiar_validacao")
  expect_equal(val$status_geral, "Aprovado com ressalvas")
  comps <- val$componentes
  expect_true("concordancia" %in% comps$componente)
  expect_equal(
    comps$status[comps$componente == "concordancia"],
    "Não avaliado"
  )
  expect_equal(
    comps$status[comps$componente == "estabilidade_fonte"],
    "Não avaliado"
  )
  expect_true(nrow(val$problemas) > 0L)
  expect_output(print(val), "Validacao consolidada")
})

test_that("vigiar_validacao_completa approves concordant reference", {
  ref <- as.data.frame(pm25_rj_sample)
  val <- vigiar_validacao_completa(pm25_rj_sample, referencia = ref)
  conc <- val$componentes[val$componentes$componente == "concordancia", ]
  expect_equal(conc$status, "Aprovado")
  expect_equal(conc$n_comparaveis, nrow(ref))

  val2 <- vigiar_validacao_completa(
    pm25_rj_sample,
    escopo = "uf"
  )
  expect_equal(
    val2$componentes$status[val2$componentes$componente == "consistencia_geografica"],
    "Aprovado"
  )

  val3 <- vigiar_validacao_completa(pm25_rj_sample, escopo = "nacional")
  expect_equal(
    val3$componentes$status[val3$componentes$componente == "consistencia_geografica"],
    "Aprovado"
  )
})

test_that("vigiar_validacao_completa rejects divergent reference", {
  ref <- as.data.frame(pm25_rj_sample)
  ref$pm25_media_anual <- ref$pm25_media_anual + 1
  val <- vigiar_validacao_completa(
    pm25_rj_sample,
    referencia = ref,
    tolerancia = 0.01
  )
  expect_equal(val$status_geral, "Reprovado")
  expect_equal(
    val$componentes$status[val$componentes$componente == "concordancia"],
    "Reprovado"
  )
})

test_that("vigiar_validacao_completa accepts pre-computed concordance", {
  ref <- as.data.frame(pm25_rj_sample)
  conc <- vigiar_concordancia(pm25_rj_sample, ref)
  val <- vigiar_validacao_completa(pm25_rj_sample, concordancia = conc)
  expect_equal(
    val$componentes$status[val$componentes$componente == "concordancia"],
    "Aprovado"
  )
  expect_equal(val$concordancia$status, "identico")
})

test_that("vigiar_validacao_completa handles failures in reference comparison", {
  ref <- data.frame(x = 1, y = 2, z = 3)
  val <- vigiar_validacao_completa(pm25_rj_sample, referencia = ref)
  expect_equal(
    val$componentes$status[val$componentes$componente == "concordancia"],
    "Não avaliado"
  )
  expect_null(val$concordancia)
})

test_that("vigiar_validacao_completa assesses reproducibility and stability", {
  val <- vigiar_validacao_completa(
    pm25_rj_sample,
    processador = function(x) process_pm25(x, tipo = "anual")
  )
  expect_equal(
    val$componentes$status[val$componentes$componente == "reprodutibilidade"],
    "Aprovado"
  )

  estavel <- vigiar_estabilidade_fonte(
    status = list(online = TRUE, tables_ok = TRUE)
  )
  val2 <- vigiar_validacao_completa(pm25_rj_sample, estabilidade = estavel)
  expect_equal(
    val2$componentes$status[val2$componentes$componente == "estabilidade_fonte"],
    "Aprovado"
  )

  instavel <- vigiar_estabilidade_fonte(checksums = list(anterior = "a", atual = "b"))
  val3 <- vigiar_validacao_completa(pm25_rj_sample, estabilidade = instavel)
  expect_equal(val3$status_geral, "Reprovado")

  indisponivel <- vigiar_estabilidade_fonte(
    status = list(online = FALSE, tables_ok = FALSE, erro_tipo = "timeout")
  )
  val4 <- vigiar_validacao_completa(pm25_rj_sample, estabilidade = indisponivel)
  expect_equal(
    val4$componentes$status[val4$componentes$componente == "estabilidade_fonte"],
    "Não avaliado"
  )

  val5 <- vigiar_validacao_completa(
    pm25_rj_sample,
    reprodutibilidade = list()
  )
  expect_equal(
    val5$componentes$status[val5$componentes$componente == "reprodutibilidade"],
    "Não avaliado"
  )

  val6 <- vigiar_validacao_completa(pm25_rj_sample, estabilidade = list())
  expect_equal(
    val6$componentes$status[val6$componentes$componente == "estabilidade_fonte"],
    "Não avaliado"
  )
})

test_that("vigiar_validacao_completa detects structural, temporal and geographic problems", {
  ruins <- data.frame(
    cod_municipio = c(1L, 1L, 1L),
    sigla_uf = c("XX", "XX", "XX"),
    ano = c(1800L, 1800L, 1800L),
    pm25_media_anual = c(-5, 2000, -1),
    coluna_vazia = c(NA_real_, NA_real_, NA_real_),
    stringsAsFactors = FALSE
  )
  val <- vigiar_validacao_completa(ruins, escopo = "uf")
  expect_equal(val$status_geral, "Reprovado")
  statuses <- stats::setNames(val$componentes$status, val$componentes$componente)
  expect_equal(statuses[["integridade_estrutural"]], "Reprovado")
  expect_equal(statuses[["consistencia_geografica"]], "Reprovado")
  expect_equal(statuses[["consistencia_temporal"]], "Reprovado")

  sem_chaves <- data.frame(x = 1:3, y = letters[1:3], stringsAsFactors = FALSE)
  val2 <- vigiar_validacao_completa(sem_chaves)
  statuses2 <- stats::setNames(val2$componentes$status, val2$componentes$componente)
  expect_equal(statuses2[["consistencia_geografica"]], "Não avaliado")
  expect_equal(statuses2[["consistencia_temporal"]], "Não avaliado")

  muitos_na <- data.frame(
    cod_municipio = c(330455L, 330455L),
    sigla_uf = c("RJ", "RJ"),
    ano = c(2022L, 2022L),
    pm25_media_anual = c(10, 12),
    vazio = c(NA_real_, NA_real_)
  )
  val3 <- vigiar_validacao_completa(muitos_na)
  statuses3 <- stats::setNames(val3$componentes$status, val3$componentes$componente)
  expect_equal(statuses3[["completude"]], "Aprovado com ressalvas")
})

test_that("vigiar_validacao_completa exports HTML and tables", {
  ref <- as.data.frame(pm25_rj_sample)
  dir <- file.path(tempdir(), paste0("val-", as.integer(runif(1, 1, 1e9))))
  html <- file.path(dir, "relatorio.html")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)

  val <- vigiar_validacao_completa(
    pm25_rj_sample,
    referencia = ref,
    saida_html = html,
    saida_dir = dir
  )
  expect_true(file.exists(html))
  conteudo <- paste(readLines(html, warn = FALSE), collapse = "\n")
  expect_true(grepl("Relatorio consolidado", conteudo))
  expect_true(grepl("Aprovado", conteudo))
  expect_true(file.exists(file.path(dir, "validacao_componentes.csv")))
  expect_true(file.exists(file.path(dir, "validacao_problemas.csv")))
  expect_true(file.exists(file.path(dir, "validacao_concordancia.csv")))
  expect_true(file.exists(file.path(dir, "validacao_resumo.json")))
  expect_true(file.exists(file.path(dir, "validacao_resumo.json")))
})

test_that("vigiar_validacao_completa validates input", {
  expect_error(vigiar_validacao_completa(1:3), "data.frame")
})
