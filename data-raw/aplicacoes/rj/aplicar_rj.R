# Aplicação descritiva em epidemiologia ambiental para os 92 municípios do RJ
# Dados reais do painel VIGIAR via filtro de UF no servidor do pacote vigiar.

if (requireNamespace("pkgload", quietly = TRUE)) {
  pkgload::load_all(".", quiet = TRUE)
} else {
  library(vigiar)
}
if (!requireNamespace("ggplot2", quietly = TRUE)) stop("ggplot2 necessario.")

dir.create("data-raw/aplicacoes/rj/dados", showWarnings = FALSE, recursive = TRUE)
dir.create("data-raw/aplicacoes/rj/tabelas", showWarnings = FALSE, recursive = TRUE)
dir.create("documentos/manuscrito/figuras", showWarnings = FALSE, recursive = TRUE)

vigiar_conectar(timeout = 60, max_retries = 2)
st <- vigiar_status()
stopifnot(isTRUE(st$online), isTRUE(st$tables_ok))

# 1. Coleta e processamento (filtro de UF no servidor)
raw_anual <- vigiar_baixar_rj("df_anual")
pm25 <- process_pm25(raw_anual, tipo = "anual")
raw_mensal <- vigiar_baixar_rj(
  "df_mensal",
  colunas = c("muni", "UF", "ano", "mes", "n_dias", "n_dias_conama")
)
dias <- process_pm25(raw_mensal, tipo = "mensal")
raw_pop <- vigiar_baixar_rj("pop")
pop <- process_populacao_exposta(raw_pop)
raw_muni <- vigiar_baixar_rj("df_muni")
muni <- process_municipios(raw_muni)

cat("anual:", dim(pm25), "| mensal:", dim(dias), "| pop:", dim(pop), "| muni:", dim(muni), "\n")
cat("anos anual:\n")
print(table(pm25$ano))
cat("auditorias:\n")
cat(
  "anual:", vigiar_auditar(pm25, "df_anual", verbose = FALSE)$passed,
  "| pop:", vigiar_auditar(pop, "pop", verbose = FALSE)$passed,
  "| muni:", vigiar_auditar(muni, "df_muni", verbose = FALSE)$passed, "\n"
)

write.csv(pm25, "data-raw/aplicacoes/rj/dados/pm25_rj.csv", row.names = FALSE)
write.csv(dias, "data-raw/aplicacoes/rj/dados/dias_rj.csv", row.names = FALSE)
write.csv(pop, "data-raw/aplicacoes/rj/dados/pop_rj.csv", row.names = FALSE)
write.csv(muni, "data-raw/aplicacoes/rj/dados/muni_rj.csv", row.names = FALSE)

# 2. Séries estaduais e tabelas
serie <- aggregate(
  pm25_media_anual ~ ano, data = pm25,
  FUN = function(x) {
    c(
      n = sum(!is.na(x)), media = mean(x, na.rm = TRUE),
      mediana = median(x, na.rm = TRUE),
      min = min(x, na.rm = TRUE), max = max(x, na.rm = TRUE)
    )
  }
)
serie <- data.frame(ano = serie$ano, serie$pm25_media_anual)
names(serie) <- c("ano", "n_municipios", "pm25_media", "pm25_mediana", "pm25_min", "pm25_max")
serie$n_acima_oms <- vapply(
  serie$ano,
  function(a) sum(pm25$pm25_media_anual[pm25$ano == a] > 5, na.rm = TRUE),
  integer(1)
)
serie$n_acima_conama_anual <- vapply(
  serie$ano,
  function(a) sum(pm25$pm25_media_anual[pm25$ano == a] > 20, na.rm = TRUE),
  integer(1)
)
write.csv(serie, "data-raw/aplicacoes/rj/tabelas/serie_pm25_rj.csv", row.names = FALSE)

pm25_2025 <- pm25[pm25$ano == 2025, ]
pm25_2025 <- merge(
  pm25_2025,
  muni[, c("cod_municipio", "nome_municipio", "latitude", "longitude")],
  by = "cod_municipio", all.x = TRUE
)
pm25_2025 <- pm25_2025[order(-pm25_2025$pm25_media_anual), ]
write.csv(pm25_2025, "data-raw/aplicacoes/rj/tabelas/pm25_rj_2025.csv", row.names = FALSE)

dias_ano <- aggregate(
  cbind(n_dias_criticos, n_dias_criticos_conama) ~ ano + cod_municipio,
  data = dias, FUN = sum, na.rm = TRUE
)
dias_serie <- aggregate(
  cbind(n_dias_criticos, n_dias_criticos_conama) ~ ano,
  data = dias_ano, FUN = mean, na.rm = TRUE
)
names(dias_serie)[2:3] <- c(
  "media_dias_oms_por_municipio",
  "media_dias_conama_por_municipio"
)
write.csv(dias_serie, "data-raw/aplicacoes/rj/tabelas/dias_rj_ano.csv", row.names = FALSE)

pop_2025 <- pop[pop$ano == 2025, ]
pop_total <- aggregate(
  populacao ~ cod_municipio,
  data = pop_2025[pop_2025$categoria_exposicao == "Geral", ],
  FUN = sum
)
names(pop_total)[2] <- "populacao_geral"
pop_total <- merge(
  pop_total,
  vigiar_rj_municipios(),
  by.x = "cod_municipio", by.y = "codigo_ibge", all.x = TRUE
)
pop_macro <- aggregate(
  populacao_geral ~ macrorregiao_saude,
  data = pop_total, FUN = sum
)
write.csv(pop_macro, "data-raw/aplicacoes/rj/tabelas/pop_macro_rj_2025.csv", row.names = FALSE)

# 3. Figuras com paleta viridis
p1 <- ggplot2::ggplot(serie, ggplot2::aes(x = ano, y = pm25_media)) +
  ggplot2::geom_ribbon(
    ggplot2::aes(ymin = pm25_min, ymax = pm25_max),
    fill = viridisLite::viridis(1, option = "D", begin = 0.75, end = 0.75),
    alpha = 0.25
  ) +
  ggplot2::geom_line(
    color = viridisLite::viridis(1, option = "D"),
    linewidth = 0.8
  ) +
  ggplot2::geom_point(
    color = viridisLite::viridis(1, option = "D"),
    size = 1.8
  ) +
  ggplot2::geom_hline(yintercept = 5, linetype = "dashed", color = "black") +
  ggplot2::annotate(
    "text", x = min(serie$ano), y = 5.5,
    label = "Diretriz OMS 2021 (5 µg/m³)",
    hjust = 0, size = 3, color = "black"
  ) +
  ggplot2::labs(
    x = "Ano", y = "PM2,5 (µg/m³)"
  ) +
  ggplot2::theme_minimal(base_size = 11)
ggplot2::ggsave(
  "documentos/manuscrito/figuras/fig1_pm25_rj.png",
  p1, width = 7, height = 4, dpi = 300
)

mapa <- pm25_2025[!is.na(pm25_2025$latitude) & !is.na(pm25_2025$longitude), ]
p2 <- ggplot2::ggplot(
  mapa,
  ggplot2::aes(x = longitude, y = latitude, color = pm25_media_anual)
) +
  ggplot2::geom_point(size = 2.2, alpha = 0.85) +
  ggplot2::scale_color_viridis_c(option = "D") +
  ggplot2::coord_fixed(ratio = 1) +
  ggplot2::labs(
    x = "Longitude", y = "Latitude", color = "PM2,5 (µg/m³)"
  ) +
  ggplot2::theme_minimal(base_size = 11)
ggplot2::ggsave(
  "documentos/manuscrito/figuras/fig2_mapa_pm25_rj_2025.png",
  p2, width = 7, height = 5, dpi = 300
)

p3 <- ggplot2::ggplot(dias_serie, ggplot2::aes(x = ano)) +
  ggplot2::geom_col(
    ggplot2::aes(y = media_dias_oms_por_municipio, fill = "OMS"),
    width = 0.7, alpha = 0.85
  ) +
  ggplot2::geom_line(
    ggplot2::aes(y = media_dias_conama_por_municipio, color = "CONAMA"),
    linewidth = 0.8
  ) +
  ggplot2::geom_point(
    ggplot2::aes(y = media_dias_conama_por_municipio, color = "CONAMA"),
    size = 1.8
  ) +
  ggplot2::scale_fill_viridis_d(option = "D", begin = 0.1, end = 0.55) +
  ggplot2::scale_color_viridis_d(option = "D", begin = 0.65, end = 1) +
  ggplot2::labs(
    x = "Ano", y = "Dias por município no ano", fill = "", color = ""
  ) +
  ggplot2::theme_minimal(base_size = 11) +
  ggplot2::theme(legend.position = "bottom")
ggplot2::ggsave(
  "documentos/manuscrito/figuras/fig3_dias_rj.png",
  p3, width = 7, height = 4, dpi = 300
)

p4 <- ggplot2::ggplot(
  pop_macro,
  ggplot2::aes(
    x = reorder(macrorregiao_saude, populacao_geral),
    y = populacao_geral
  )
) +
  ggplot2::geom_col(fill = viridisLite::viridis(1, option = "D")) +
  ggplot2::coord_flip() +
  ggplot2::labs(
    x = "Macrorregião de saúde", y = "População (pessoas)"
  ) +
  ggplot2::theme_minimal(base_size = 11)
ggplot2::ggsave(
  "documentos/manuscrito/figuras/fig4_populacao_rj_2025.png",
  p4, width = 7, height = 4.5, dpi = 300
)

cat("\n=== Serie PM2.5 RJ ===\n")
print(serie)
cat("\n=== 2025: resumo municipal ===\n")
print(summary(pm25_2025$pm25_media_anual))
cat("acima de 5 em 2025:", sum(pm25_2025$pm25_media_anual > 5), "de", nrow(pm25_2025), "\n")
cat("acima de 10 em 2025:", sum(pm25_2025$pm25_media_anual > 10), "\n")
cat("maior 2025:", pm25_2025$nome_municipio[1], pm25_2025$pm25_media_anual[1], "\n")
cat("menor 2025:", tail(pm25_2025$nome_municipio, 1), tail(pm25_2025$pm25_media_anual, 1), "\n")
cat("\n=== Dias RJ ===\n")
print(dias_serie)
cat("\n=== Populacao macro 2025 ===\n")
print(pop_macro)
cat("pop total:", sum(pop_macro$populacao_geral), "\n")
cat("\n=== Campos 2025 ===\n")
print(pm25_2025[pm25_2025$cod_municipio == 330100, c("nome_municipio", "ano", "pm25_media_anual")])
