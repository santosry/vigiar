# Aplicação descritiva em epidemiologia ambiental: Campos dos Goytacazes (RJ)
# Coleta dados reais do painel VIGIAR via filtro server-side do pacote vigiar.

if (requireNamespace("pkgload", quietly = TRUE)) {
  pkgload::load_all(".", quiet = TRUE)
} else {
  library(vigiar)
}

if (!requireNamespace("ggplot2", quietly = TRUE)) {
  stop("ggplot2 e necessario para gerar as figuras desta aplicacao.")
}

dir.create("data-raw/aplicacoes/campos/dados", showWarnings = FALSE, recursive = TRUE)
dir.create("data-raw/aplicacoes/campos/tabelas", showWarnings = FALSE, recursive = TRUE)

vigiar_conectar(timeout = 60, max_retries = 2)
st <- vigiar_status()
stopifnot(isTRUE(st$online), isTRUE(st$tables_ok))

# 1. Coleta e processamento
raw_anual <- vigiar_baixar_campos("df_anual")
raw_dias <- vigiar_baixar_campos("df_dias")
raw_pop <- vigiar_baixar_campos("pop")
raw_saude <- vigiar_baixar_campos("tb_muni")

pm25 <- process_pm25(raw_anual, tipo = "anual")
dias <- process_pm25(raw_dias, tipo = "dias")
pop <- process_populacao_exposta(raw_pop)
saude <- process_indicadores_saude(raw_saude, agregacao = "municipio")

# 2. Auditoria e diagnóstico
audit_anual <- vigiar_auditar(pm25, tabela = "df_anual", verbose = FALSE)
audit_dias <- vigiar_auditar(dias, tabela = "df_dias", verbose = FALSE)
audit_pop <- vigiar_auditar(pop, tabela = "pop", verbose = FALSE)
audit_saude <- vigiar_auditar(saude, tabela = "tb_muni", verbose = FALSE)

cat("Auditorias:\n")
cat("  df_anual:", audit_anual$passed, "| df_dias:", audit_dias$passed,
    "| pop:", audit_pop$passed, "| tb_muni:", audit_saude$passed, "\n")

# 3. Salvar dados processados (formato aberto)
write.csv(pm25, "data-raw/aplicacoes/campos/dados/pm25_campos.csv", row.names = FALSE)
write.csv(dias, "data-raw/aplicacoes/campos/dados/dias_criticos_campos.csv", row.names = FALSE)
write.csv(pop, "data-raw/aplicacoes/campos/dados/populacao_campos.csv", row.names = FALSE)
write.csv(saude, "data-raw/aplicacoes/campos/dados/indicadores_saude_campos.csv", row.names = FALSE)

# 4. Tabelas descritivas
tab_anual <- as.data.frame(pm25[, c("cod_municipio", "sigla_uf", "ano", "pm25_media_anual", "categoria_oms")])
tab_anual <- tab_anual[order(tab_anual$ano), ]
write.csv(tab_anual, "data-raw/aplicacoes/campos/tabelas/pm25_campos_anual.csv", row.names = FALSE)

tab_dias <- aggregate(
  cbind(n_dias_criticos, n_dias_criticos_conama) ~ ano,
  data = dias, FUN = sum, na.rm = TRUE
)
colnames(tab_dias)[2:3] <- c("dias_acima_oms", "dias_acima_conama")
write.csv(tab_dias, "data-raw/aplicacoes/campos/tabelas/dias_criticos_campos_ano.csv", row.names = FALSE)

tab_pop <- aggregate(
  populacao ~ ano + categoria_exposicao,
  data = pop, FUN = sum, na.rm = TRUE
)
write.csv(tab_pop, "data-raw/aplicacoes/campos/tabelas/populacao_campos_ano.csv", row.names = FALSE)

tab_saude <- as.data.frame(saude[, c(
  "cod_municipio", "indicador", "desfecho", "ano", "estimativa",
  "ic_inferior", "ic_superior"
)])
write.csv(tab_saude, "data-raw/aplicacoes/campos/tabelas/indicadores_saude_campos.csv", row.names = FALSE)

# 5. Figuras
dir.create("documentos/manuscrito/figuras", showWarnings = FALSE, recursive = TRUE)

p1 <- ggplot2::ggplot(
  tab_anual,
  ggplot2::aes(x = ano, y = pm25_media_anual)
) +
  ggplot2::geom_line(color = viridisLite::viridis(1, option = "D"), linewidth = 0.8) +
  ggplot2::geom_point(color = viridisLite::viridis(1, option = "D"), size = 1.8) +
  ggplot2::geom_hline(yintercept = 5, linetype = "dashed", color = "black") +
  ggplot2::annotate(
    "text", x = min(tab_anual$ano), y = 5.6,
    label = "Diretriz OMS 2021 (5 ug/m3)",
    hjust = 0, size = 3, color = "black"
  ) +
  ggplot2::labs(
    title = "PM2,5 medio anual em Campos dos Goytacazes (RJ)",
    x = "Ano", y = "PM2,5 (ug/m3)",
    caption = "Fonte: painel VIGIAR (Ministerio da Saude), extracao via pacote vigiar."
  ) +
  ggplot2::theme_minimal(base_size = 11)
ggplot2::ggsave(
  "documentos/manuscrito/figuras/fig1_pm25_campos.png",
  p1, width = 7, height = 4, dpi = 300
)

p2 <- ggplot2::ggplot(
  tab_dias,
  ggplot2::aes(x = ano)
) +
  ggplot2::geom_col(
    ggplot2::aes(y = dias_acima_oms, fill = "OMS"),
    width = 0.7, alpha = 0.8
  ) +
  ggplot2::geom_line(
    ggplot2::aes(y = dias_acima_conama, color = "CONAMA"),
    linewidth = 0.8
  ) +
  ggplot2::geom_point(
    ggplot2::aes(y = dias_acima_conama, color = "CONAMA"),
    size = 1.8
  ) +
  ggplot2::scale_fill_viridis_d(option = "D", begin = 0.1, end = 0.55) +
  ggplot2::scale_color_viridis_d(option = "D", begin = 0.65, end = 1) +
  ggplot2::labs(
    title = "Dias com PM2,5 acima de limiares em Campos dos Goytacazes (RJ)",
    x = "Ano", y = "Numero de dias no ano", fill = "", color = "",
    caption = "Fonte: painel VIGIAR (Ministerio da Saude)."
  ) +
  ggplot2::theme_minimal(base_size = 11) +
  ggplot2::theme(legend.position = "bottom")
ggplot2::ggsave(
  "documentos/manuscrito/figuras/fig2_dias_criticos_campos.png",
  p2, width = 7, height = 4, dpi = 300
)

p3 <- ggplot2::ggplot(
  tab_pop,
  ggplot2::aes(x = ano, y = populacao, color = categoria_exposicao)
) +
  ggplot2::geom_line(linewidth = 0.8) +
  ggplot2::geom_point(size = 1.5) +
  ggplot2::scale_color_viridis_d(option = "D") +
  ggplot2::labs(
    title = "Populacao por grupo etario em Campos dos Goytacazes (RJ)",
    x = "Ano", y = "Populacao (pessoas)", color = "Grupo",
    caption = "Fonte: painel VIGIAR (Ministerio da Saude)."
  ) +
  ggplot2::theme_minimal(base_size = 11) +
  ggplot2::theme(legend.position = "bottom")
ggplot2::ggsave(
  "documentos/manuscrito/figuras/fig3_populacao_campos.png",
  p3, width = 7, height = 4, dpi = 300
)

p4 <- ggplot2::ggplot(
  tab_saude[tab_saude$estimativa > 0, ],
  ggplot2::aes(x = ano, y = estimativa, fill = desfecho)
) +
  ggplot2::geom_col(position = "dodge", width = 0.7) +
  ggplot2::scale_fill_viridis_d(option = "D") +
  ggplot2::labs(
    title = "Indicadores de saude selecionados em Campos dos Goytacazes (RJ)",
    x = "Periodo", y = "Estimativa", fill = "Desfecho",
    caption = "Fonte: painel VIGIAR (Ministerio da Saude).",
    subtitle = "Barras com estimativa igual a zero omitidas."
  ) +
  ggplot2::theme_minimal(base_size = 11) +
  ggplot2::theme(
    axis.text.x = ggplot2::element_text(angle = 45, hjust = 1),
    legend.position = "bottom"
  )
ggplot2::ggsave(
  "documentos/manuscrito/figuras/fig4_indicadores_saude_campos.png",
  p4, width = 8, height = 4.5, dpi = 300
)

# 6. Resumos para o manuscrito
cat("\n=== Resumo PM2.5 Campos ===\n")
print(summary(tab_anual$pm25_media_anual))
print(tab_anual)
cat("\n=== Dias criticos por ano ===\n")
print(tab_dias)
cat("\n=== Populacao ultimo ano ===\n")
print(tab_pop[tab_pop$ano == max(tab_pop$ano), ])
cat("\n=== Indicadores de saude: indicadores/desfechos/periodos ===\n")
print(unique(tab_saude[, c("indicador", "desfecho", "ano")]))
cat("\n=== Estimativas positivas ===\n")
print(tab_saude[tab_saude$estimativa > 0, ])
