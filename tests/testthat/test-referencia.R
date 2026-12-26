# vigiar: reference bank, validation, double entry and history

.make_ref_valida <- function(n = 2L) {
  ref <- vigiar_referencia_modelo()
  for (i in seq_len(n)) {
    ref <- tibble::add_row(
      ref,
      id_referencia = sprintf("R%03d", i),
      indicador = "pm25_media_anual",
      tabela_vigiar = "df_anual",
      cod_municipio = 330455L,
      municipio = "Rio de Janeiro",
      ano = 2022L,
      valor_painel = 12.3 + i,
      data_consulta = "2026-12-01",
      filtros = "UF=RJ; ano=2022",
      precisao_numerica = 0.1,
      fonte_referencia = "exportacao oficial do painel",
      evidencia_documental = "evidencias/painel.csv",
      conferente_1 = "A",
      conferente_2 = "B",
      valor_conferencia_1 = 12.3 + i,
      valor_conferencia_2 = 12.3 + i
    )
  }
  ref
}

test_that("vigiar_referencia_modelo returns an empty template", {
  ref <- vigiar_referencia_modelo()
  expect_s3_class(ref, "tbl_df")
  expect_equal(nrow(ref), 0L)
  expect_true(all(c(
    "id_referencia", "indicador", "valor_painel", "valor_pacote",
    "data_consulta", "filtros", "precisao_numerica",
    "fonte_referencia", "evidencia_documental"
  ) %in% names(ref)))
})

test_that("vigiar_referencia_validar validates complete references", {
  ref <- .make_ref_valida()
  v <- vigiar_referencia_validar(ref)
  expect_s3_class(v, "vigiar_referencia_validacao")
  expect_true(v$ok)
  expect_equal(nrow(v$issues), 0L)
  expect_output(print(v), "OK")

  vd <- vigiar_referencia_validar(ref, exigir_dupla = TRUE)
  expect_true(vd$ok)
})

test_that("vigiar_referencia_validar reports structure and value problems", {
  expect_false(vigiar_referencia_validar(vigiar_referencia_modelo())$ok)
  expect_error(vigiar_referencia_validar(1:3), "data.frame")

  ref <- .make_ref_valida()[, setdiff(names(.make_ref_valida()), "filtros")]
  v <- vigiar_referencia_validar(ref)
  expect_false(v$ok)
  expect_true("filtros" %in% v$issues$campo)

  ref <- .make_ref_valida()
  ref$valor_painel[1] <- NA
  ref$precisao_numerica[1] <- 0
  ref$ano[1] <- 1800L
  ref$mes <- c(13L, 1L)
  ref$id_referencia[2] <- ref$id_referencia[1]
  ref$evidencia_documental[1] <- ""
  ref$valor_painel[2] <- "texto"
  v <- vigiar_referencia_validar(ref)
  expect_false(v$ok)
  expect_true(any(v$issues$campo == "valor_painel"))
  expect_true(any(v$issues$campo == "precisao_numerica"))
  expect_true(any(v$issues$campo == "ano"))
  expect_true(any(v$issues$campo == "mes"))
  expect_true(any(v$issues$campo == "id_referencia"))
  expect_true(any(v$issues$campo == "evidencia_documental"))
  expect_output(print(v), "FAIL")
})

test_that("vigiar_referencia_salvar writes reference and evidence manifest", {
  ref <- .make_ref_valida(1L)
  dir <- file.path(tempdir(), paste0("ref-", as.integer(runif(1, 1, 1e9))))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  caminho <- file.path(dir, "referencia.csv")
  evid <- file.path(dir, "painel_export.csv")
  writeLines("a,b\n1,2", evid)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)

  res <- vigiar_referencia_salvar(ref, caminho, arquivos_evidencia = evid)
  expect_true(file.exists(caminho))
  expect_true(file.exists(res$manifesto))
  expect_true(file.exists(file.path(dir, "evidencias", "painel_export.csv")))
  manifesto <- utils::read.csv(res$manifesto, stringsAsFactors = FALSE)
  expect_equal(manifesto$arquivo_original, "painel_export.csv")
  expect_true(nzchar(manifesto$sha256[1]))

  expect_error(
    vigiar_referencia_salvar(ref, caminho),
    "ja existe"
  )
  expect_silent(
    vigiar_referencia_salvar(ref, caminho, sobrescrever = TRUE)
  )
  expect_error(
    vigiar_referencia_salvar(vigiar_referencia_modelo(), tempfile()),
    "invalida"
  )
  expect_error(
    vigiar_referencia_salvar(ref, tempfile(), arquivos_evidencia = "nao_existe.csv"),
    "devem existir"
  )
})

test_that("vigiar_referencia_ler reads CSV and warns on invalid reference", {
  ref <- .make_ref_valida(1L)
  caminho <- tempfile(fileext = ".csv")
  on.exit(unlink(caminho), add = TRUE)
  utils::write.csv(ref, caminho, row.names = FALSE)

  lido <- vigiar_referencia_ler(caminho)
  expect_s3_class(lido, "tbl_df")
  expect_equal(nrow(lido), 1L)
  expect_error(vigiar_referencia_ler(tempfile()), "nao encontrado")

  invalido <- tempfile(fileext = ".csv")
  on.exit(unlink(invalido), add = TRUE)
  utils::write.csv(vigiar_referencia_modelo(), invalido, row.names = FALSE)
  expect_warning(vigiar_referencia_ler(invalido), "validacao")
  expect_silent(vigiar_referencia_ler(invalido, validar = FALSE))
})

test_that("vigiar_referencia_conferir checks independent double entry", {
  ref <- .make_ref_valida(2L)
  conf <- vigiar_referencia_conferir(ref)
  expect_s3_class(conf, "vigiar_conferencia")
  expect_equal(conf$status, "concordante")
  expect_equal(conf$n, 2L)
  expect_output(print(conf), "concordante")

  ref$valor_conferencia_2[1] <- ref$valor_conferencia_2[1] + 1
  conf2 <- vigiar_referencia_conferir(ref)
  expect_equal(conf2$status, "divergente")
  expect_equal(conf2$n_divergentes, 1L)

  segunda <- data.frame(
    id_referencia = ref$id_referencia,
    valor_painel = ref$valor_painel
  )
  segunda$valor_painel[1] <- segunda$valor_painel[1] + 5
  conf3 <- vigiar_referencia_conferir(ref, segunda = segunda)
  expect_equal(conf3$n_divergentes, 1L)

  expect_error(vigiar_referencia_conferir(1:3), "data.frame")
  expect_error(
    vigiar_referencia_conferir(ref, segunda = data.frame(x = 1)),
    "valor"
  )
  sem_valor <- data.frame(id_referencia = "R001")
  expect_error(vigiar_referencia_conferir(ref, segunda = sem_valor), "valor")
  ref_parcial <- vigiar_referencia_modelo()[, c("id_referencia", "valor_painel")]
  expect_error(
    vigiar_referencia_conferir(ref_parcial),
    "valor_conferencia_1"
  )
})

test_that("vigiar_registrar_historico appends concordance and validation runs", {
  ref <- as.data.frame(pm25_rj_sample)
  conc <- vigiar_concordancia(pm25_rj_sample, ref)
  hist_path <- tempfile(fileext = ".csv")
  on.exit(unlink(hist_path), add = TRUE)

  vigiar_registrar_historico(conc, hist_path)
  val <- vigiar_validacao_completa(
    pm25_rj_sample,
    concordancia = conc
  )
  vigiar_registrar_historico(val, hist_path)

  linhas <- utils::read.csv(hist_path, stringsAsFactors = FALSE)
  expect_equal(nrow(linhas), 2L)
  expect_true(all(c("concordancia", "validacao_completa") %in% linhas$tipo_resultado))
  expect_equal(linhas$status[1], "identico")

  expect_error(
    vigiar_registrar_historico(list(), tempfile()),
    "nao suportado"
  )
})
