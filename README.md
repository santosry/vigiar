# vigiar

<!-- badges: start -->
[![R-CMD-check](https://github.com/santosry/vigiar/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/santosry/vigiar/actions/workflows/R-CMD-check.yaml)
[![lint](https://github.com/santosry/vigiar/actions/workflows/lint.yaml/badge.svg)](https://github.com/santosry/vigiar/actions/workflows/lint.yaml)
[![codecov](https://codecov.io/gh/santosry/vigiar/branch/main/graph/badge.svg)](https://codecov.io/gh/santosry/vigiar)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![R >= 4.1.0](https://img.shields.io/badge/R-%3E%3D%204.1.0-blue.svg)](https://www.r-project.org/)
<!-- badges: end -->

Pacote R para download, processamento, validação, auditoria, concordância e
diagnóstico dos dados do [VIGIAR](https://app.powerbi.com/view?r=eyJrIjoiNmRhODQwNzItNThlOS00ZmQ4LWJjZmItZDYxOTNhOTRmYmFhIiwidCI6IjlhNTU0YWQzLWI1MmItNDg2Mi1hMzZmLTg0ZDg5MWU1YzcwNSJ9)
(Vigilância em Saúde Ambiental) do Ministério da Saúde. O foco inicial é o
município de **Campos dos Goytacazes (RJ, IBGE 330100)**, com suporte ao estado
do Rio de Janeiro (92 municípios e 9 macrorregiões de saúde SES-RJ).

Para baixar primeiro os dados de Campos, sem trazer a tabela do Brasil inteiro
para a memória, use o filtro municipal no servidor do Power BI:

```r
library(vigiar)

vigiar_conectar()
vigiar_status()

# Apenas Campos dos Goytacazes, filtrado na consulta (IBGE 330100)
pm25_campos <- vigiar_baixar_campos("df_anual")
dias_campos <- vigiar_baixar_campos("df_dias")
pop_campos  <- vigiar_baixar_campos("pop")
saude_campos <- vigiar_baixar_campos("tb_muni")
```

O pacote também mantém o fluxo para o estado do Rio de Janeiro
(`vigiar_baixar_rj()`), agora com o cadastro dos 92 municípios corrigido e
auditado contra a API oficial do IBGE.

> **O vigiar desconfia dos dados antes de seduzir o pesquisador com gráficos.**

## O que o pacote faz

O pacote segue a arquitetura:

```
fonte externa (Power BI)
  → aquisição (vigiar_conectar, vigiar_baixar)
  → validação (vigiar_validar_*, vigiar_checar_*)
  → processamento (process_*)
  → auditoria (vigiar_auditar, vigiar_compliance_check)
  → diagnóstico (vigiar_diagnosticar_serie)
  → reprodutibilidade (snapshots, checksums, schema lock)
```

Ele disponibiliza:

- concentração de PM2.5 por município (séries anuais e mensais);
- dias acima dos limites da OMS e do CONAMA;
- população exposta por faixa de concentração;
- indicadores de saúde (fração atribuível, desfechos);
- exposição indoor a combustíveis sólidos;
- cadastro oficial dos 92 municípios do Rio de Janeiro e das macrorregiões de saúde;
- dicionário de variáveis consultável, com auditoria de cobertura documental;
- validação da concordância contra o painel original (`vigiar_concordancia()`),
  banco de referência independente (`vigiar_referencia_*()`), monitoramento de
  estabilidade da fonte (`vigiar_estabilidade_fonte()`), avaliação de
  reprodutibilidade (`vigiar_avaliar_reprodutibilidade()`) e relatório
  consolidado (`vigiar_validacao_completa()`).

## Qualidade e confiabilidade

O pacote trata a qualidade dos dados — e do próprio código — como parte do
resultado. Todos esses controles rodam no CI a cada alteração:

| Controle | O que garante |
|----------|---------------|
| `R CMD check` | Linux (release, devel, oldrel-1), macOS e Windows, sem ERRORs. |
| `R CMD check --as-cran` | Verificações adicionais de submissão (incoming). |
| `test-coverage` | Cobertura de ~90%, com **ratchet** por arquivo que falha em regressões. |
| `lint` | `lintr` **bloqueante** (0 lints tolerados). |
| `pkgdown` | Site e e-book renderizam a cada push. |
| `version-consistency` | `DESCRIPTION`, `CITATION.cff` e `codemeta.json` sempre em sincronia. |
| testes online agendados | O contrato de conexão com o dashboard real é validado semanalmente. |

Além disso:

- **Toda a API pública tem exemplos executáveis** (`@examples`) — conexão/rede
  usam `\dontrun{}`; o restante roda offline com o dado de exemplo embutido.
- **`vigiar_lifecycle()`** informa o status (estável/experimental) de cada
  função exportada, e um teste garante que todo export está registrado.
- O **dicionário de variáveis** é auditável: `vigiar_variaveis_nao_documentadas()`
  e `vigiar_variaveis_orfas()` comparam a documentação com o esquema ao vivo.

## Origem dos dados

Os dados são públicos e disponibilizados pelo VIGIAR (Ministério da Saúde) por
meio de um dashboard **Power BI "Publish to Web"** (acesso anônimo, sem login).
O pacote **não é oficial do Ministério da Saúde**.

A disponibilidade, a URL e o esquema (tabelas/colunas) da fonte externa podem
mudar independentemente do pacote. O pacote tenta detectar essas mudanças
(`vigiar_status()`, `vigiar_esquema_verificar()`) e falhar com mensagens
claras, mas o acesso programático é engenharia reversa de um endpoint interno
e não contratual do Power BI. Consulte a vinheta de
[uso responsável](https://santosry.github.io/vigiar/articles/uso-responsável-dados.html).

## Instalação

O pacote é distribuído pelo GitHub (não está no CRAN).

```r
install.packages("remotes")
remotes::install_github("santosry/vigiar")
```

Requer R >= 4.1.0 e acesso à internet para as funções de download. O
processamento, a validação e a auditoria funcionam offline.

## Uso mínimo

```r
library(vigiar)

# 1. Conecta ao dashboard (requer internet)
vigiar_conectar()

# 2. Lista tabelas e baixa dados
vigiar_tabelas()
df_anual <- vigiar_baixar("df_anual")

# 3. Processa e valida
pm25 <- process_pm25(df_anual, tipo = "anual")
vigiar_checar_dados(pm25, tabela = "df_anual")

# 4. Diagnostica a série temporal do RJ
diag <- vigiar_diagnosticar_serie(pm25, escopo = "rj")
vigiar_relatorio_diagnostico(diag)

# 5. Encerra a sessão
vigiar_desconectar()
```

### Sem internet

Para conhecer o pacote (e rodar os exemplos) sem conexão, use o dado sintético
incluído:

```r
library(vigiar)
data(pm25_rj_sample)

summary(pm25_rj_sample)

diag <- vigiar_diagnosticar_serie(pm25_rj_sample, escopo = "rj")
print(diag)

# Quais funções são estáveis?
vigiar_lifecycle()
```

## Validação, concordância e FAIR

- `vigiar_concordancia()`: concordância numérica e categórica contra uma
  referência independente exportada do painel.
- `vigiar_referencia_*()`: banco de referência com metadados, evidências,
  dupla conferência e histórico.
- `vigiar_estabilidade_fonte()`: classificação de eventos de alteração
  estrutural, de conteúdo, indisponibilidade, falha de comunicação e mudança
  semântica.
- `vigiar_avaliar_reprodutibilidade()`: repetibilidade de processamento,
  snapshots e metadados.
- `vigiar_tolerancias_indicadores()`: tolerâncias pré-especificadas por
  indicador conforme a precisão de exibição do painel.
- `vigiar_validacao_completa()`: relatório consolidado com exportação HTML,
  CSV e JSON.

Consulte `documentos/FAIR.md` e `documentos/README.md` para a organização dos artefatos,
metadados e princípios FAIR.

## Documentação completa

Toda a documentação — instalação, guia de uso, qualidade/testes, exemplos,
auditoria, reprodutibilidade e limitações — está no
[e-book do vigiar](https://santosry.github.io/vigiar/ebook/).
As vinhetas (`vignette(package = "vigiar")`) cobrem convenções de variáveis,
fluxo de download/processamento e uso responsável dos dados.

## Desenvolvimento

```r
# Carregar e rodar os testes (offline, determinísticos)
devtools::load_all()
devtools::test()

# Cobertura (a mesma checagem do CI, com ratchet)
# Rscript .github/coverage-check.R

# Estilo e lint
lintr::lint_package()
```

O CI fixa as GitHub Actions por SHA e usa `dependabot` para mantê-las
atualizadas.

## Limitações

- PM2.5 é estimado por satélite/modelagem, não medido em superfície.
- População exposta usa projeções do IBGE, não contagens censitárias.
- Indicadores de saúde são estimativas epidemiológicas com intervalo de confiança.
- Os dados são agregados por município/ano — não há dados individuais.
- O dashboard do Power BI pode ficar temporariamente indisponível ou mudar de esquema.
