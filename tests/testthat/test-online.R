# vigiar: testes de integração online
#
# Requerem acesso à internet e painel VIGIAR disponível.
# Executar com: VIGIAR_RUN_ONLINE_TESTS=true devtools::test()
# Ou no CI agendado.

library(testthat)
library(vigiar)

skip_on_cran()
if (identical(tolower(Sys.getenv("VIGIAR_RUN_ONLINE_TESTS", "")), "false")) {
  skip("Testes online desabilitados por VIGIAR_RUN_ONLINE_TESTS=false.")
}
skip_if_offline()

conectar_online <- function(env = parent.frame()) {
  try(vigiar_desconectar(), silent = TRUE)
  vigiar_conectar(timeout = 60, max_retries = 2)
  vigiar_status()
  withr::defer(try(vigiar_desconectar(), silent = TRUE), envir = env)
}

test_that("conexao e status do painel VIGIAR funcionam online", {
  conectar_online()
  status <- vigiar_status()
  expect_true(isTRUE(status$online))
  expect_true(isTRUE(status$tables_ok))
  expect_gt(length(vigiar_tabelas()), 0L)
})

test_that("download filtrado de Campos retorna dados processaveis", {
  conectar_online()
  dados <- vigiar_baixar_campos("df_anual")
  expect_gt(nrow(dados), 0L)
  expect_true(all(as.integer(dados$muni) == 330100L))
  pm25 <- process_pm25(dados, tipo = "anual")
  expect_true("pm25_media_anual" %in% names(pm25))
  expect_true(all(pm25$cod_municipio == 330100L))
})

test_that("download do RJ com filtro de UF cobre os 92 municipios e os anos", {
  conectar_online()
  dados <- vigiar_baixar_rj("df_anual")
  expect_equal(length(unique(dados$muni)), 92L)
  expect_true(all(2010:2025 %in% dados$ano))
  pm25 <- process_pm25(dados, tipo = "anual")
  expect_equal(nrow(pm25), nrow(dados))
  expect_true(all(pm25$sigla_uf == "RJ"))
})
