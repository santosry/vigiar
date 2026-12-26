# Banco de referência e validação do pacote vigiar

Este diretório armazena os valores de referência obtidos **diretamente no
painel VIGIAR** (extração independente do pacote), a validação externa
contra estações INEA, o protocolo congelado e as evidências com manifesto
SHA-256.

Regras:

1. **Nunca** use dados extraídos pelo próprio pacote como referência.
2. Não invente valores. Toda observação deve ter fonte, data da consulta,
   filtros, precisão numérica apresentada e evidência documental.
3. Preserve a evidência original em `evidencias/` e registre o SHA-256 no
   manifesto `evidencias_manifesto.csv`.
4. Mantenha a dupla extração independente (A/B) e a dupla conferência.
5. Registre cada execução de validação em `historico_comparacoes.csv` com
   `vigiar_registrar_historico()`.

## Bancos de referência ampliados

Gerados por `coletar_referencia_multitabela.R` (extração independente do
Power BI, parser DSR próprio, duas extrações A/B em sessões novas e projeções
de colunas em ordens diferentes) e `gerar_referencia_multitabela.R`:

- `referencia_df_anual_rj_2010_2025.csv`: 1.472 observações (92 municípios,
  2010–2025).
- `referencia_df_anual_sp_2010_2025.csv`: 10.320 observações (645 municípios
  de SP, 2010–2025).
- `referencia_pop_rj_2010_2025.csv`: 4.416 observações (92 municípios,
  categorias de exposição, 2010–2025).
- `referencia_df_dias_rj_2010_2025.csv`: 35.328 observações (92 municípios,
  meses de 2010 a 2025, indicadores OMS e CONAMA).
- `referencia_tb_muni_rj_2011_2025.csv`: 7.740 observações (92 municípios,
  todos os períodos; 540 registros com estimativa ausente por alerta de
  população < 10 mil habitantes foram excluídos sem imputação).
- `referencias_bancos.csv`: índice com número de observações, SHA-256 e
  status da dupla conferência.
- `referencia_df_anual_rj_2021_2022.csv`: recorte histórico usado na
  validação online principal (184 observações).
- `inst/extdata/protocolo_concordancia.json`: protocolo congelado
  consultado por `vigiar_protocolo_concordancia()`.

## Validação externa

- `validacao_externa_inea.R`: baixa dados horários de MP2,5 do INEA AQMIS
  público, agrega médias diárias (>=18 horas válidas) e anuais (>=180 dias
  válidos), agrega estações por município e compara com a referência do
  painel VIGIAR.
- `evidencias_externas/ineia/`: respostas brutas, estações, séries anuais,
  pares município-ano e métricas.
- `evidencias_externas/fontes_externas_avaliadas.csv`: registro das fontes
  testadas (NOAA/NCEI e `worldmet` sem PM2,5; OpenAQ v3 exigindo chave;
  INEA usada).
- `evidencias_externas/manifesto_evidencias_externas.csv`: manifesto SHA-256.

## Monitoramento e CI

- `schema_locks/`: locks históricos do esquema para
  `vigiar_monitorar_esquema()`.
- `monitorar_esquema.R`: execução standalone do monitoramento.
- `validar_online_ci.R`: validação online agendada (monitoramento de esquema,
  repetibilidade em múltiplas sessões e múltiplas tabelas, resumo JSON).
- `validar_online.R`: validação online completa com bootstrap, relatório
  consolidado e atualização de evidências/histórico.

## Arquivos auxiliares

- `coletar_referencia.R` e `gerar_referencia_rj.R`: extração histórica de
  `df_anual` RJ 2021–2022.
- `coletar_referencia_multitabela.R` e `gerar_referencia_multitabela.R`:
  extração e geração dos bancos ampliados.
- `dicionario_referencia.csv`, `modelo_referencia.csv`.
- `historico_comparacoes.csv`.

Observação: o pacote não é oficial do Ministério da Saúde e o endpoint do
Power BI não é uma API contratual; a referência deve ser coletada de forma
independente e datada.
