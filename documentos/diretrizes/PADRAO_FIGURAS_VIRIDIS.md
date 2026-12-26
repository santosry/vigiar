# Padrão de figuras — paleta viridis

Todos os estudos deste repositório devem usar a paleta **viridis** em todas as figuras, incluindo gráficos de linhas, pontos, barras, mapas, heatmaps e forest plots.

## Regras

- Usar `viridisLite::viridis()` ou as escalas `ggplot2::scale_*_viridis_*`, preferencialmente com `option = "D"`.
- Para variáveis categóricas, usar cores igualmente espaçadas da paleta viridis.
- Para variáveis contínuas, usar `scale_fill_viridis_c()` ou `scale_colour_viridis_c()`.
- Não usar paletas manuais fora da viridis, exceto preto, branco e cinza para textos, eixos e grades.
- Preservar legibilidade em escala de cinza e segurança para daltonismo.
- Figuras já padronizadas: artigo cerebrovascular, artigo conjunto e Frente 03.
- Scripts atualizados para viridis: `02_DLNMs_RJ_cardiovascular/02_scripts/09_gerar_figuras.R`, `07_comparar_cerebrovascular.R` e `08b_sintese_comparacao.R`.
- A Frente 03 já usa viridis em todos os scripts de figura.
