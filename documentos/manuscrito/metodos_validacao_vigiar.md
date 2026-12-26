# Métodos de validação e concordância do pacote vigiar

Este documento organiza os procedimentos metodológicos implementados no pacote
`vigiar` de forma aproveitável para a seção de Métodos de um artigo científico.

## 1. Delineamento

Estudo metodológico de desenvolvimento e avaliação de software científico,
combinando: (i) avaliação estrutural e de qualidade dos dados recuperados;
(ii) estudo de concordância entre os dados obtidos pelo pacote e uma referência
independente exportada do painel VIGIAR original; (iii) avaliação de
reprodutibilidade; e (iv) aplicação demonstrativa descritiva em epidemiologia
ambiental.

## 2. Fonte de dados e acesso

Os dados são provenientes do painel público VIGIAR (Vigilância em Saúde
Ambiental) do Ministério da Saúde, hospedado no Power BI ("Publish to Web",
acesso anônimo). O acesso programático é realizado pelo pacote `vigiar` e não
constitui uma API pública contratual; por isso, a estabilidade da fonte é
monitorada explicitamente.

## 3. Validação estrutural e de qualidade

Cada tabela é submetida a:

- verificação de esquema: tabelas e colunas esperadas, tipos de dados e
  alterações inesperadas;
- integridade: número de registros, duplicatas, valores ausentes;
- consistência geográfica: validade dos códigos IBGE e cobertura espacial;
- consistência temporal: anos/meses plausíveis, cobertura e anos faltantes;
- unidades e plausibilidade: faixas fisicamente plausíveis para PM2,5,
  população e frações;
- consistência de séries: variações abruptas (quebra de série);
- classificação de severidade em `ok`, `aviso`, `problema` e `crítico`.

Mudanças estruturais são detectadas por *schema lock* (nome de tabelas,
colunas e tipos), sem modificação silenciosa dos dados.

## 4. Banco de referência independente

A referência é obtida **diretamente no painel VIGIAR** (exportação oficial ou
leitura manual documentada), nunca a partir dos dados extraídos pelo próprio
pacote. Cada observação registra:

- indicador, tabela de origem, código e nome do município, ano e mês;
- valor apresentado no painel e valor recuperado pelo pacote;
- data da consulta, filtros aplicados e precisão numérica apresentada;
- fonte de referência e evidência documental preservada;
- conferente 1 e 2 e valores de dupla conferência independente.

As evidências originais são armazenadas em `evidencias/` com manifesto SHA-256.
A dupla conferência é avaliada por `vigiar_referencia_conferir()`.

## 4.1. Bancos de referência ampliados

Foram gerados bancos independentes com dupla extração A/B e dupla conferência:
`df_anual` RJ (2010-2025; 1.472), `df_anual` SP (2010-2025; 10.320), `pop` RJ
(2010-2025; 4.416), `df_dias` RJ (2010-2025; 35.328 para dois indicadores) e
`tb_muni` RJ (todos os períodos; 7.740; 540 sem estimativa excluídos sem
imputação). O protocolo congelado está em `inst/extdata/protocolo_concordancia.json`
e é lido por `vigiar_protocolo_concordancia()`, com SHA-256 versionado.

## 5. Avaliação da concordância

Para indicadores numéricos, com valor do pacote \(X_i\) e valor do painel
\(Y_i\), e erro \(d_i = X_i - Y_i\):

- concordância exata: proporção de \(d_i = 0\);
- viés: \(\bar{d} = \frac{1}{n}\sum d_i\);
- erro absoluto médio (MAE): \(\frac{1}{n}\sum |d_i|\);
- raiz do erro quadrático médio (RMSE): \(\sqrt{\frac{1}{n}\sum d_i^2}\);
- erro máximo e mediano absoluto;
- erro relativo médio/mediano apenas quando \(Y_i \neq 0\);
- percentual de concordância: proporção de pares com \(|d_i| \le \tau\), com
  tolerância \(\tau\) definida a priori pela precisão de apresentação do painel;
- CCC de Lin e limites de Bland–Altman (95%) quando há pares suficientes;
- correlações de Pearson/Spearman apenas descritivas, **não utilizadas como
  critério de concordância**;
- intervalos de confiança de 95% por bootstrap não paramétrico dos pares
  (10.000 reamostragens, percentis 2,5% e 97,5%, semente fixa) para viés, MAE,
  RMSE, CCC, percentual dentro da tolerância e kappa por limiar;
- intervalos de confiança de Wilson para o percentual de acordo por limiar;
- análise de sensibilidade para diferentes tolerâncias;
- para indicadores categóricos: concordância exata e kappa de Cohen, com IC
  bootstrap;
- verificação explícita de integridade do pareamento: chaves duplicadas
  geram erro, chaves incompletas e pares não correspondentes são contados e
  reportados, sem imputação.

Critérios de status: `identico` (todos os pares dentro da tolerância),
`concordante` (≥ 95% dentro da tolerância) e `divergente` (< 95%). O acordo de
classificação acima/abaixo de limiares (OMS/CONAMA) é avaliado por percentual de
acordo e kappa.

## 5.1. Validação externa

Comparação independente com séries horárias de MP2,5 do INEA AQMIS
(`data-raw/reference/validacao_externa_inea.R`), agregadas em médias diárias
(>=18 horas) e anuais (>=180 dias) e por município. NOAA/NCEI e `worldmet`
foram testados e não contêm PM2,5; OpenAQ v3 exige chave de API. A comparação
externa não é critério de concordância de extração, pois difere em suporte
espacial e natureza (modelo versus estação).

## 6. Reprodutibilidade

- repetição do mesmo processamento com verificação de checksums SHA-256
  idênticos;
- preservação de metadados e de attributes de origem;
- integridade de snapshots (checksum armazenado versus recomputado);
- coerência entre snapshot e dados processados;
- distinção entre mudança legítima na fonte (atualização de conteúdo) e
  instabilidade do mecanismo de aquisição.

## 7. Estabilidade da fonte

Eventos são classificados em: alteração estrutural, alteração de conteúdo,
indisponibilidade temporária, falha de comunicação e mudança semântica. Para
cada evento registra-se se ele pode comprometer extrações anteriores. A
classificação é produzida por `vigiar_estabilidade_fonte()` a partir do schema
lock, do status da fonte, de erros de comunicação e de checksums de conteúdo.

## 7.1. Monitoramento contínuo

`vigiar_monitorar_esquema()` compara o esquema atual com todos os locks
históricos em `data-raw/reference/schema_locks/`, consolida eventos e alertas
e classifica o status em estável, ressalva ou alerta crítico. O workflow
`.github/workflows/validacao-online.yaml` executa semanalmente o monitoramento
e a repetibilidade da aquisição em múltiplas sessões e tabelas.

## 8. Relatório consolidado

`vigiar_validacao_completa()` integra integridade estrutural, completude,
consistência geográfica e temporal, concordância, reprodutibilidade e
estabilidade da fonte. Cada componente recebe um status explícito: **Aprovado**,
**Aprovado com ressalvas**, **Reprovado** ou **Não avaliado**. Componentes não
testados não são classificados como aprovados. O relatório pode ser exportado em
HTML, CSV e JSON.

## 9. Aplicação demonstrativa

Análise ecológica descritiva de séries temporais de PM2,5 nos municípios e
macrorregiões de saúde do Rio de Janeiro, incluindo validação, diagnóstico,
agregação temporal, indicadores de exposição e visualizações. Não há inferência
causal nem confusão entre estimativas modeladas de PM2,5 e medições diretas de
estações de monitoramento.

## 10. Limitações

- Endpoint público do Power BI não contratual e sujeito a mudanças.
- PM2,5 do VIGIAR é estimativa modelada, não medição de superfície.
- Dados agregados por município/período impedem inferência individual/causal.
- A concordância depende de referência independente disponível; ausência de
  referência é reportada como **Não avaliado**.
- A repetibilidade da aquisição online não é testada offline; o componente de
  reprodutibilidade cobre checksum e processamento.
