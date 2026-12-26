# vigiar 0.8.0

## Referência ampliada, validação externa, protocolo e monitoramento

* Banco de referência independente ampliado com dupla extração e dupla
  conferência: `df_anual` RJ e SP (2010-2025), `pop` RJ (2010-2025),
  `df_dias` RJ (2010-2025, 2 indicadores) e `tb_muni` RJ (todos os períodos).
* Validação externa contra medições horárias de MP2,5 da rede INEA (AQMIS),
  com agregação diária/anual, evidências SHA-256 e comparação com o painel
  VIGIAR; fontes NOAA/NCEI e OpenAQ testadas e registradas.
* Protocolo de concordância congelado em JSON (`vigiar_protocolo_concordancia()`),
  com tabelas, chaves, tolerâncias, bootstrap, semente, exclusões e status.
* Monitoramento contínuo de esquema contra locks históricos
  (`vigiar_monitorar_esquema()`), com alertas para eventos que comprometem
  extrações anteriores.
* Workflow agendado de validação online com monitoramento de esquema e
  repetibilidade em múltiplas sessões (`validar_online_ci.R`).
* Versão 0.8.0 preparada para release (DOI pendente de submissão do manuscrito).

## Concordância mais robusta e repetibilidade da aquisição

* `vigiar_concordancia()` ganhou intervalos de confiança bootstrap não
  paramétricos (`n_bootstrap`, `conf_level`, `seed`) para viés, MAE, RMSE,
  CCC, percentual dentro da tolerância e, opcionalmente, acordo e kappa por
  limiar. O gerador de números aleatórios é restaurado ao final da chamada.
* O acordo de classificação por limiar agora reporta intervalos de confiança
  de Wilson (`acordo_ic95_inferior`, `acordo_ic95_superior`).
* `.vigiar_concordancia_kappa()` foi corrigido para níveis ausentes em uma das
  amostras de bootstrap, evitando avisos de reciclagem em indicadores
  categóricos.
* `vigiar_validacao_completa()` repassa `n_bootstrap`, `conf_level` e `seed`
  para a avaliação de concordância.
* `data-raw/reference/validar_online.R` passou a usar o bootstrap do pacote e
  a documentar a repetibilidade da aquisição online em três sessões novas.
* Seção 3.5 do manuscrito reescrita com desenho pareado, integridade de
  pareamento, tolerâncias predefinidas, bootstrap, IC de Wilson, critérios de
  status e referências metodológicas (Bland & Altman, Lin, Cohen, Efron &
  Tibshirani, Wilson).
* Seção de Resultados restrita aos resultados do estudo; comparações com a
  literatura e com o AlertAr Saúde deslocadas para a Discussão, com referência
  explícita a métodos e estudos.
* Evidências atualizadas com bootstrap do pacote, IC de Wilson e
  repetibilidade da aquisição online em três sessões novas.

## Foco inicial em Campos dos Goytacazes, aquisição filtrada e correções

* `vigiar_baixar()` ganhou `filtro_uf`, aplicado no servidor do Power BI para
  tabelas com coluna de UF. `vigiar_baixar_rj()` usa esse filtro quando a
  coluna existe, reduzindo o volume transferido e eliminando lacunas de anos
  que a particao ASC/DESC produzia pelo limite de linhas da API.
* `vigiar_baixar_campos()`, `vigiar_campos_codigo()` e
  `vigiar_filtrar_municipio()`: foco inicial no município de Campos dos
  Goytacazes (IBGE 330100), com filtro municipal aplicado no servidor do
  Power BI (`filtro_municipio` em `vigiar_baixar()`), evitando baixar a
  tabela do Brasil inteiro quando apenas um município e necessário.
* `R/rj.R`: cadastro dos 92 municípios corrigido e conferido contra a API
  oficial do IBGE; intervalo oficial passa a ser 330010 a 330630 (Campos
  dos Goytacazes = 330100).
* `R/parse.R`: deteccao do mapa de nulos do DSR em qualquer chave não
  C/R/S (incluindo `Ø`), corrigindo o alinhamento de colunas em tabelas
  com campos nulos (por exemplo, `tb_muni`).
* `R/process.R`: mapeamento de `n_dias_oms` para `n_dias_criticos`,
  `cod_mun` para `cod_municipio` e preservacao de períodos como
  "2023-2025" em `process_indicadores_saude()`.
* `R/compliance.R`: auditoria de esquema reconhece nomes padronizados e
  separa colunas ausentes de colunas extras; `vigiar_validacao_completa()`
  classifica ausencia de colunas opcionais como ressalva.
* Novo arquivo de tolerâncias pre-especificadas por indicador em
  `inst/extdata/tolerancias_indicadores.csv`, exposto por
  `vigiar_tolerancias_indicadores()` e `vigiar_tolerancia_indicador()`.

## Validação contra o painel original e mudanças de schema

* Nova função `vigiar_concordancia()`: compara dados obtidos pelo pacote
  (`pacote`) com uma referência exportada do painel VIGIAR (`painel`),
  pareando por chaves (município, ano e, opcionalmente, mes). Retorna
  vies, MAE, RMSE, erro máximo/mediano absoluto, correlação de Pearson e
  Spearman, CCC de Lin, limites de Bland-Altman, percentual de pares
  dentro da tolerância, listas de divergências e, opcionalmente, acordo
  de classificacao por limiares (percentual de acordo e kappa de Cohen).
* `vigiar_esquema_verificar()` agora também detecta mudanças de tipo de
  coluna em relacao ao schema lock, além de tabelas e colunas
  adicionadas/removidas, reportando-as em `type_changes`.
* Documentação: novo capítulo de concordância no e-book e registro da
  nova função no lifecycle (`stable`) e no _pkgdown.

## Validação científica, referência independente e estabilidade da fonte

* `vigiar_concordancia()` ampliada: concordância exata, erro relativo
  (quando aplicavel), sensibilidade a tolerâncias, suporte a indicadores
  categóricos (concordância exata e kappa) e correlação explicitamente
  descritiva, sem substituir os critérios de concordância.
* Novo banco de referência independente (`R/referencia.R` e
  `data-raw/reference/`): `vigiar_referencia_modelo()`,
  `vigiar_referencia_validar()`, `vigiar_referencia_salvar()` (com
  preservacao de evidências e manifesto SHA-256),
  `vigiar_referencia_ler()`, `vigiar_referencia_conferir()` (dupla
  conferencia independente) e `vigiar_registrar_historico()`.
* Novo monitoramento de estabilidade da fonte
  (`vigiar_estabilidade_fonte()`): classifica alteração estrutural,
  alteração de conteudo, indisponibilidade temporária, falha de
  comunicação e mudança semântica, indicando se extracoes anteriores
  podem estar comprometidas.
* Nova avaliação de reprodutibilidade
  (`vigiar_avaliar_reprodutibilidade()`): repetibilidade de processamento,
  integridade/coerencia de snapshots e preservacao de metadados.
* Novo relatório consolidado `vigiar_validacao_completa()`: integridade
  estrutural, completude, consistência geográfica e temporal, concordância,
  reprodutibilidade e estabilidade, com status Aprovado / Aprovado com
  ressalvas / Reprovado / Não avaliado e exportação HTML/CSV/JSON.
* Novas vinhetas: `validation-and-agreement.Rmd` e
  `aplicacao-epidemiologia-ambiental.Rmd`.

## Qualidade de código, testes e infraestrutura

* Exemplos adicionados a toda a API pública: 97 de 112 arquivos `.Rd`
  agora tem exemplos (os demais são internos ou de pacote).
* Cobertura de testes elevada de 58.4% para 90.5%, com testes offline
  deterministicos (mock de `httr2`) para conexão, schema, cache, snapshots,
  downloads, benchmark, dicionario, auditoria e validação.
* Gate de cobertura agora e um ratchet versionado em
  `.github/coverage-baseline.json`: falha se a cobertura global ou por
  arquivo regredir. Execução semanal com testes online habilitados.
* Actions do GitHub fixadas por SHA, `dependabot` semanal, permissões de
  menor privilegio e `concurrency` em todos os workflows; novo job
  `R CMD check --as-cran`.
* `testthat` em modo paralelo; testes isolam o estado global com
  `withr::defer` e nunca escrevem no repositório.

## Correções

* `R/rj.R`: `RJ_MUNI_RANGE` passa a ser derivado do registro (antes havia
  divergência entre 330630 e 330620); `.vigiar_filtrar_rj()` não quebra
  mais quando os dados so tem coluna de UF.
* `R/validar.R`: `vigiar_padronizar_colunas()` usa o fallback snake_case
  quando a tabela não consta no dicionario.
* `R/lifecycle.R`: registro completo (`vigiar_lifecycle` e `%||%`) e teste
  que amarra `NAMESPACE` ao registro.
* Dicionario: `df_muni` documentado (o dominio `municipios` estava vazio).
* `data/pm25_rj_sample.rda`: `cod_municipio`/`ano` como inteiro, batendo
  com a documentação.
* Conexão: handshake e obtencao de schema unificados entre
  `vigiar_conectar()` e `vigiar_client()`.

## Estilo, lint e idioma

* `.lintr`: corrigido para o lintr 3.x (`ALL_CAPS` -> `SNAKE_CASE`) e
  desabilitado `object_usage_linter`, que gerava ~170 falsos positivos para
  referências internas entre arquivos (o `R CMD check` já cobre isso).
* Código formatado com `styler`; o workflow de `lint` agora **falha** se
  houver qualquer lint (antes apenas imprimia o resultado e sempre passava).
* Mensagens ao usuário padronizadas em pt-BR (métodos `print.vigiar_client`
  e `summary.vigiar_diagnostic`, antes com termos em inglês).

# vigiar 0.7.2

Esta e a versão estavel atual, distribuida via GitHub.

## Qualidade de código e ciclo de vida

* `R/rj.R`: trocado `sapply()` por `vapply()` (retorno tipado e previsivel).
* `R/conexao.R`: removido `<<-` do `tryCatch()` em `vigiar_status()`;
  as variáveis agora são inicializadas antes do bloco.
* Pipe padronizado no operador nativo `|>`; removidos o re-export de `%>%`
  e a dependência de `magrittr` (arquivo `R/utils-pipe.R` removido).
* `NEWS.md` agora e incluido no pacote (removido do `.Rbuildignore`).
* `R/zzz.R`: estado interno inicializado em `.onLoad()`, e `.vigiar_retry()`
  reescrita sem `<<-`.
* Novo registro de ciclo de vida da API pública: `R/lifecycle.R` com a função
  `vigiar_lifecycle()` e badges `lifecycle` na documentação do pacote.
* `tests`: adicionados snapshot tests para `print.vigiar_tbl` e
  `summary.vigiar_tbl`.
* CI: piso de cobertura (50%) em `test-coverage.yaml`.
* `DESCRIPTION`: `withr` removido de `Suggests` (não era usado diretamente)
  e titular do copyright do arquivo `LICENSE` alinhado com `LICENSE.md`.
* `R/dictionary.R`: `vigiar_variaveis()` agora tem `dominio = "all"` como
  padrão (antes o `match.arg()` com vetor de default retornava `"pm25"`).

## Higienizacao do controle de versão

* Removidas do working tree as copias completas e desatualizadas do pacote
  (`vigiar/`, `vigiar_audit/` e `vigiar_repo/`), que eram rastreadas pelo Git e
  causavam ambiguidade de fonte de verdade e inflacao do histórico/clone.
* O conteudo continua preservado no histórico do Git (commit `0a05cc8` e
  anteriores) para referência; nenhuma função ou teste exclusivo dessas
  arvores foi perdido -- os diffs função a função confirmaram que todas as
  implementacoes já existiam, superadas, na arvore raiz.
* Removidas as entradas `^vigiar_audit$` e `^vigiar_repo$` do `.Rbuildignore`.
* `CONTRIBUTING.md` agora proibe explicitamente versionar copias completas do
  pacote dentro do próprio repositório.

# vigiar 0.7.0

## New: Benchmark & Performance

* `vigiar_benchmark()`: compare download strategies (direct, year_asc_desc,
  minimal_columns) with timing, row counts, and success rates.
* `vigiar_benchmark_tabelas()`: multi-table benchmark for API health monitoring.
* `vigiar_health_check()`: comprehensive health check (connection, schema,
  benchmark, compliance) returning a structured report.

## New: Compliance & Auditing

* `vigiar_auditar()`: full data audit covering schema, IBGE codes, temporal
  consistency, units, coverage, and checksums. Returns structured `vigiar_audit`
  object with S3 print method.
* `vigiar_auditar_tudo()`: batch audit across multiple tables.
* `vigiar_compliance_check()`: multi-profile compliance (básico, rigoroso, rj,
  corrupcao) with outlier detection and integrity checks.
* `vigiar_checksum()`: deterministic SHA256 checksum for any data frame.
* `vigiar_exportar_auditoria()`: export audit report as JSON for archiving.
* S3 classes: `vigiar_audit`, `vigiar_audit_list`, `vigiar_compliance` with
  print methods.

## New: Structured Logging

* `.vigiar_log()`: internal structured logger with INFO/WARN/ERROR/DEBUG levels.
* `vigiar_log()`: retrieve complete operation log as tibble.
* `vigiar_limpar_log()`: clear operation log.
* `vigiar_exportar_log()`: export log to CSV or JSON.
* `vigiar_resumo_log()`: summary statistics by level and table.
* `vigiar_historico_downloads()`: download history with timestamps and row counts.
* `vigiar_resumo_downloads()`: summary of all downloads in session.
* Automatic logging integrated into `vigiar_baixar()` via `.vigiar_registrar_download()`.

## New: Reproducibility & Snapshots

* `vigiar_snapshot()`: create data snapshots with SHA256 checksums, session info,
  and parameter provenance.
* `vigiar_verificar_snapshot()`: verify snapshot integrity.
* `vigiar_salvar_snapshot()` / `vigiar_carregar_snapshot()`: save/load snapshots.
* `vigiar_comparar_snapshots()`: diff two snapshots (dimensions, columns, checksums).

## New: Local Cache

* `vigiar_cache_dir()`: configure cache directory (defaults to platform-appropriate
  location).
* `vigiar_baixar_com_cache()`: download with automatic caching and TTL.
* `vigiar_cache_info()`: list cached tables with age and checksums.
* `vigiar_limpar_cache()`: clear cache by table or age.

## New: Schema Version Locking

* `vigiar_esquema_lock()`: freeze current schema to JSON for reproducibility.
* `vigiar_esquema_carregar_lock()`: load a schema lock file.
* `vigiar_esquema_verificar()`: compare live schema against a lock, detect changes.

## Changed

* `vigiar_baixar()` UF filter now tries multiple column names (UF, sigla_uf,
  UF_SIGLA, uf, cod_uf) and falls back to IBGE code range for RJ.
* `vigiar_baixar()` now uses `cli` for messages and integrates with logging.
* DESCRIPTION: added `cli`, `openssl`, `tools` to Imports. Bumped version to 0.7.0.
* NAMESPACE: added 30+ new exports for benchmark, audit, logging, cache, snapshots.
* Removed `stats::filter` import to avoid masking `dplyr::filter`.
* Fixed man page for `vigiar_baixar.Rd` to match `uf = "RJ"` default.
* Fixed non-ASCII characters in documentation files.

## Tests

* Added comprehensive offline tests for all new features (test-new-features.R).
* Added `tests/testthat.R` for proper testthat integration.

# vigiar 0.6.0
...
