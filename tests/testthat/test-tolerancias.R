# vigiar: pre-specified tolerances by indicator

test_that("vigiar_tolerancias_indicadores returns the tolerance table", {
  tab <- vigiar_tolerancias_indicadores()
  expect_s3_class(tab, "tbl_df")
  expect_true(all(c(
    "indicador", "unidade", "precisao_exibicao",
    "tolerancia_absoluta", "justificativa"
  ) %in% names(tab)))
  expect_true("pm25_media_anual" %in% tab$indicador)
  expect_true(all(tab$tolerancia_absoluta > 0))
})

test_that("vigiar_tolerancia_indicador returns pre-specified values", {
  expect_equal(vigiar_tolerancia_indicador("pm25_media_anual"), 0.1)
  expect_equal(vigiar_tolerancia_indicador("n_dias_criticos"), 1)
  expect_error(vigiar_tolerancia_indicador("inexistente"), "sem tolerancia")
  expect_error(vigiar_tolerancia_indicador(1), "string")
})
