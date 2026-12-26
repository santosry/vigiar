# Princípios FAIR no projeto vigiar

Checklist verificável dos princípios Findable, Accessible, Interoperable e
Reusable aplicados ao código, aos dados de exemplo, ao banco de referência e
aos documentos do projeto.

## Findable (localizável)

- Código público: https://github.com/santosry/vigiar
- Versão citável e autores com ORCID em `CITATION.cff`, `codemeta.json` e
  `DESCRIPTION`.
- Identificadores únicos por observação de referência (`id_referencia`) e por
  indicador no dicionário (`standard_name`).
- Metadados ricos: `DESCRIPTION`, `CITATION.cff`, `codemeta.json`, `README.md`,
  dicionário de variáveis, dicionário de referência e manifesto de referências.
- Tabelas e colunas documentadas em `inst/extdata/vigiar_variable_dictionary.csv`
  e `data-raw/reference/dicionario_referencia.csv`.
- Tolerâncias pré-especificadas por indicador em
  `inst/extdata/tolerancias_indicadores.csv`.
- Artigos e documentos oficiais com DOI/URL, ano, autores e arquivo local em
  `referencias/manifest_referencias.csv`.

## Accessible (acessível)

- Licença aberta MIT (`LICENSE`, `LICENSE.md`) e declaração de uso de IA
  (`documentos/governanca/AI_USE_DECLARATION.md`).
- Acesso público ao código e aos documentos; dados do painel VIGIAR são
  públicos via Power BI "Publish to Web".
- Formatos abertos: CSV, JSON, RDS, HTML, Parquet (exportação opcional) e
  Markdown.
- Instalação e uso documentados em `README.md`, vinhetas e e-book.
- Evidências da validação preservadas em `data-raw/reference/evidencias/`, com
  hash SHA-256 em `evidencias_manifesto.csv`.

## Interoperable (interoperável)

- Códigos IBGE de município (6 dígitos) validados contra a API oficial do IBGE.
- Cadastro dos 92 municípios do Rio de Janeiro e 9 macrorregiões de saúde em
  `R/rj.R`, com código oficial conferido.
- Vocabulário controlado no dicionário de variáveis e nos nomes padronizados
  de colunas.
- Datas em formato ISO 8601, separador decimal e UTF-8 nos arquivos de
  referência; snapshots e schema locks em JSON.
- Chaves comuns por município, ano e mês facilitam integração com SIH, SIM,
  DATASUS e outras fontes.
- Estrutura de referência com campos explícitos para filtros, precisão
  numérica, fonte, evidência e dupla conferência.

## Reusable (reutilizável)

- Documentação de arquitetura, API, ciclo de vida e limitações em `README.md`,
  `NEWS.md`, `man/`, `vignettes/` e `ebook_vigiar/`.
- Testes automatizados offline (`tests/testthat/`) e testes online separados
  (`test-online.R`, `test-conexao-contract.R`).
- Integração contínua com `R CMD check`, `lintr`, cobertura com ratchet e
  verificação de consistência de versão.
- Reprodutibilidade: `vigiar_checksum()`, `vigiar_snapshot()`,
  `vigiar_verificar_snapshot()`, `vigiar_avaliar_reprodutibilidade()`,
  `vigiar_esquema_lock()` e `vigiar_esquema_verificar()`.
- Validação: `vigiar_concordancia()`, `vigiar_estabilidade_fonte()`,
  `vigiar_validacao_completa()` e histórico em
  `data-raw/reference/historico_comparacoes.csv`.
- Scripts reproduzíveis em `data-raw/reference/` e
  `data-raw/aplicacao_campos/`; ambiente R registrado nos metadados e nos
  snapshots.
- Proveniência: metadados de origem, data da consulta, filtros, precisão de
  exibição, versão do pacote e checksum dos dados.

## Limite e próximo passo de FAIR

O identificador persistente atual é o URL público do repositório GitHub,
com versão registrada em `CITATION.cff`. Para arquivamento de longo prazo e
citação com DOI próprio, recomenda-se depositar uma release versionada em um
repositório com DOI (por exemplo, Zenodo) na etapa de submissão do manuscrito.
