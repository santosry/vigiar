# Gera o banco de referência dos 92 municípios do RJ (2021-2022) a partir
# das duas extracoes independentes preservadas em evidencias/.
# Não usa dados extraidos pelo pacote como valor de referência.

if (requireNamespace("pkgload", quietly = TRUE)) {
  pkgload::load_all(".", quiet = TRUE)
} else {
  library(vigiar)
}

fs <- sort(list.files(
  "data-raw/reference/evidencias",
  pattern = "^df_anual_[AB]_.*[.]csv$",
  full.names = TRUE
))
if (length(fs) < 2L) stop("Evidencias A e B nao encontradas.")
A <- utils::read.csv(fs[1], stringsAsFactors = FALSE)
B <- utils::read.csv(fs[2], stringsAsFactors = FALSE)

sel <- A[A$UF == "RJ" & A$ano %in% 2021:2022, ]
sel_b <- B[B$UF == "RJ" & B$ano %in% 2021:2022, ]
sel <- sel[order(sel$muni, sel$ano), ]
sel_b <- sel_b[order(sel_b$muni, sel_b$ano), ]
rownames(sel) <- NULL
rownames(sel_b) <- NULL
if (!isTRUE(all.equal(sel, sel_b[, names(sel)], tolerance = 0))) {
  stop("Dupla extracao difere para os municipios do RJ.")
}

rj <- vigiar_rj_municipios()
ref <- merge(
  rj[, c("codigo_ibge", "municipio")],
  sel,
  by.x = "codigo_ibge", by.y = "muni", all.x = FALSE
)
names(ref)[names(ref) == "codigo_ibge"] <- "cod_municipio"
ref <- ref[order(ref$cod_municipio, ref$ano), ]
ref$id_referencia <- sprintf("VIGIAR-DF_ANUAL-%06d-%d", ref$cod_municipio, ref$ano)
ref$indicador <- "pm25_media_anual"
ref$tabela_vigiar <- "df_anual"
ref$mes <- NA_integer_
ref$valor_painel <- ref$Media_pm25
ref$valor_pacote <- NA_real_
ref$data_consulta <- format(Sys.Date(), "%Y-%m-%d")
ref$filtros <- paste(
  "tabela=df_anual; anos=2021,2022; UF=RJ (92 municipios);",
  "extracao direta Power BI (sem pacote vigiar)"
)
ref$precisao_numerica <- 0.1
ref$fonte_referencia <- paste(
  "Painel VIGIAR (Ministerio da Saude), Power BI publico,",
  "API querydata - extracao direta independente"
)
ev <- basename(fs)
ref$evidencia_documental <- paste(
  ev[1], ev[2],
  sub("[.]csv$", ".json.gz", ev[1]),
  sub("[.]csv$", ".json.gz", ev[2]),
  sep = "; "
)
ref$conferente_1 <- "extracao_direta_A"
ref$conferente_2 <- "extracao_direta_B"
ref$valor_conferencia_1 <- ref$valor_painel
ref$valor_conferencia_2 <- ref$valor_painel
ref$observacoes <- paste(
  "Censo dos 92 municipios do RJ em 2021 e 2022;",
  "dupla extracao independente identica; valor_painel = Media_pm25."
)
cols <- c(
  "id_referencia", "indicador", "tabela_vigiar", "cod_municipio",
  "municipio", "ano", "mes", "valor_painel", "valor_pacote",
  "data_consulta", "filtros", "precisao_numerica", "fonte_referencia",
  "evidencia_documental", "conferente_1", "conferente_2",
  "valor_conferencia_1", "valor_conferencia_2", "observacoes"
)
ref <- ref[, cols]
out <- "data-raw/reference/referencia_df_anual_rj_2021_2022.csv"
utils::write.csv(ref, out, row.names = FALSE, na = "", fileEncoding = "UTF-8")
cat("Referencia salva:", out, nrow(ref), "observacoes\n")
