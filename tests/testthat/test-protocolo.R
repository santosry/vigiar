# vigiar: frozen concordance protocol

test_that("vigiar_protocolo_concordancia reads and validates shipped protocol", {
  p <- vigiar_protocolo_concordancia()
  expect_s3_class(p, "vigiar_protocolo")
  expect_true(p$ok)
  expect_true(nzchar(p$sha256))
  expect_true(p$protocolo$versao != "")
  expect_true(length(p$protocolo$tabelas) >= 4L)
  expect_true(!is.null(p$protocolo$bootstrap$n_reamostragens))
  expect_output(print(p), "Protocolo de concordancia vigiar")
  expect_equal(length(p$avisos), 0L)
})

test_that("vigiar_protocolo_concordancia rejects invalid protocol files", {
  expect_error(vigiar_protocolo_concordancia(tempfile()), "nao encontrado")

  path <- tempfile(fileext = ".json")
  on.exit(unlink(path), add = TRUE)
  writeLines('{"versao":"1.0.0"}', path)
  expect_error(vigiar_protocolo_concordancia(path), "obrigatorio")

  path2 <- tempfile(fileext = ".json")
  on.exit(unlink(path2), add = TRUE)
  writeLines("nao e json", path2)
  expect_error(vigiar_protocolo_concordancia(path2), "invalido")

  path3 <- tempfile(fileext = ".json")
  on.exit(unlink(path3), add = TRUE)
  jsonlite::write_json(
    list(
      versao = "1", congelado_em = "2026-12-21",
      tabelas = list(list(tabela = "x", indicadores = list("a"),
                          chaves = list("id"), tolerancia_absoluta = 0.1)),
      bootstrap = list(n_reamostragens = 10, semente = 1),
      regras_status = list(), regras_exclusao = list()
    ),
    path3, auto_unbox = TRUE
  )
  expect_s3_class(vigiar_protocolo_concordancia(path3), "vigiar_protocolo")
})

test_that("vigiar_referencia_validar accepts epidemiological period strings", {
  ref <- vigiar_referencia_modelo()
  ref$ano <- as.character(ref$ano)
  ref <- tibble::add_row(
    ref,
    id_referencia = "R001", indicador = "estimativa",
    tabela_vigiar = "tb_muni", cod_municipio = 330455L,
    municipio = "Rio de Janeiro", ano = "2023-2025",
    valor_painel = 10, data_consulta = "2026-12-21",
    filtros = "UF=RJ", precisao_numerica = 1,
    fonte_referencia = "painel VIGIAR",
    evidencia_documental = "evidencias/tb_muni.csv",
    conferente_1 = "A", conferente_2 = "B",
    valor_conferencia_1 = 10, valor_conferencia_2 = 10
  )
  v <- vigiar_referencia_validar(ref, exigir_dupla = TRUE)
  expect_true(v$ok)

  ref$ano <- "2025-2020"
  expect_false(vigiar_referencia_validar(ref)$ok)
})
