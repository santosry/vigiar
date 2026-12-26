# vigiar: desenvolvimento e validação de um pacote R para aquisição automatizada, auditoria e reprodutibilidade de dados ambientais em saúde no Brasil

**Título em inglês:** *vigiar: development and validation of an R package for automated acquisition, auditing and reproducible analysis of environmental health data in Brazil.*

## Natureza do estudo

Estudo metodológico de desenvolvimento e avaliação de software científico, acompanhado de uma aplicação demonstrativa em epidemiologia ambiental.

## Justificativa

Painéis interativos governamentais ampliam a disponibilidade de informações ambientais e epidemiológicas, mas nem sempre oferecem mecanismos documentados para aquisição automatizada e reprodutível de seus dados.

Essa limitação dificulta a incorporação sistemática dessas informações em pesquisas epidemiológicas, especialmente quando são necessárias séries históricas, integração de diferentes indicadores e processamento em larga escala.

O pacote **vigiar** foi desenvolvido em R para automatizar a aquisição, organização, validação e auditoria dos dados disponibilizados pelo painel VIGIAR, do Ministério da Saúde, com foco inicial no município de Campos dos Goytacazes e suporte aos 92 municípios e às nove macrorregiões de saúde do estado do Rio de Janeiro.

## Objetivo geral

Desenvolver e avaliar um pacote computacional em R para aquisição automatizada, validação, auditoria e processamento reprodutível dos dados disponibilizados pelo painel VIGIAR.

## Objetivos específicos

- Descrever a arquitetura computacional e as funcionalidades do pacote.
- Avaliar a estabilidade e a confiabilidade do mecanismo de aquisição.
- Investigar a integridade, a completude e a consistência dos dados recuperados.
- Avaliar a concordância entre os valores obtidos pelo pacote e aqueles apresentados no painel original.
- Avaliar a reprodutibilidade das extrações e dos procedimentos de processamento.
- Monitorar e classificar alterações estruturais e semânticas na fonte de dados.
- Demonstrar a aplicabilidade do pacote em uma investigação de epidemiologia ambiental.

## Proposta metodológica

O estudo será organizado em quatro componentes principais, detalhados a seguir, com uma estratégia de validação independente e um relatório consolidado.

### Desenvolvimento computacional

Descrição da arquitetura, das dependências, dos mecanismos de aquisição, processamento, validação, auditoria, armazenamento e documentação.

### Avaliação da aquisição e qualidade dos dados

Avaliação da completude, integridade estrutural, consistência temporal, consistência geográfica e capacidade de detecção de alterações no esquema da fonte.

A avaliação estrutural verificará a existência das tabelas e variáveis documentadas, tipos de dados, número de registros, duplicidades, integridade geográfica, integridade temporal, valores ausentes e alterações inesperadas de esquema. Mecanismos de *schema lock* identificarão alterações estruturais sem modificar silenciosamente os dados. A aquisição inicial usará filtro municipal no servidor do Power BI para o código IBGE 330100 (Campos dos Goytacazes), evitando o download da tabela do Brasil inteiro quando apenas o município é necessário.

O monitoramento da estabilidade da fonte classificará eventos em: alteração estrutural, alteração de conteúdo, indisponibilidade temporária, falha de comunicação e mudança semântica, registrando se a alteração pode comprometer extrações anteriores.

### Avaliação da concordância

Comparação independente entre os valores apresentados no painel VIGIAR e aqueles recuperados pelo pacote.

A referência será construída em banco próprio, obtida diretamente do painel (exportação oficial ou leitura manual documentada) e nunca a partir dos dados extraídos pelo próprio pacote. Cada observação registrará: indicador, município, período, valor apresentado no painel, valor recuperado pelo pacote, data da consulta, filtros utilizados, precisão numérica apresentada, fonte de referência, evidência documental preservada e dupla conferência independente.

A comparação deverá considerar indicadores, municípios, períodos de referência, precisão numérica e eventuais diferenças decorrentes de arredondamento. Serão calculados: concordância exata, diferença absoluta, diferença relativa quando matematicamente aplicável, erro absoluto médio (MAE), raiz do erro quadrático médio (RMSE), percentual de observações concordantes dentro de tolerância definida a priori, erros máximo e mediano, coeficiente de concordância de Lin (CCC) e limites de Bland-Altman (95%) quando houver dados pareados suficientes e as premissas forem pertinentes.

A correlação será reportada apenas de forma descritiva, sem ser utilizada como substituto da concordância. Para indicadores categóricos, serão usados concordância exata e kappa de Cohen; o acordo de classificação acima/abaixo de limiares (OMS/CONAMA) também será avaliado por percentual de acordo e kappa. Análises de sensibilidade considerarão diferentes tolerâncias.

A avaliação deverá considerar indicadores, municípios, períodos de referência, precisão numérica e eventuais diferenças decorrentes de arredondamento.

### Reprodutibilidade

Avaliação de consultas equivalentes e do processamento repetido: repetibilidade da aquisição, estabilidade dos resultados processados, integridade dos snapshots, consistência dos checksums, preservação dos metadados e capacidade de reconstrução dos resultados a partir dos dados brutos.

O relatório deverá diferenciar mudanças legítimas na fonte (por exemplo, atualização de conteúdo) de instabilidade do mecanismo de aquisição.

### Relatório consolidado de validação

O relatório consolidado integrará integridade estrutural, completude, consistência geográfica e temporal, concordância, reprodutibilidade e estabilidade da fonte, com exportação em HTML, CSV e JSON. Cada componente receberá status explícito: **Aprovado**, **Aprovado com ressalvas**, **Reprovado** ou **Não avaliado**. Componentes não testados não serão classificados como aprovados.

### Aplicação epidemiológica

Demonstração do uso do pacote em uma análise descritiva ou temporal de indicadores ambientais e de saúde, conforme a disponibilidade e a estrutura dos dados.

A aplicação deverá demonstrar a utilidade científica da ferramenta, sem confundir associações ecológicas com relações causais e sem confundir estimativas ambientais modeladas com medições diretas em estações de monitoramento. As limitações epidemiológicas dos dados agregados serão explicitamente documentadas.

## Resultados esperados

Disponibilização de um pacote R documentado, testável e reprodutível; avaliação quantitativa da concordância com o painel original; identificação de limitações da aquisição automatizada; classificação de alterações da fonte e de seu impacto em extrações anteriores; relatório consolidado com critérios explícitos de aprovação; e demonstração de uma aplicação em epidemiologia ambiental.

## Contribuição científica

O trabalho pretende contribuir para a infraestrutura computacional de pesquisa em saúde pública no Brasil, oferecendo mecanismos abertos para aquisição, validação e utilização reprodutível de dados ambientais disponibilizados em plataformas governamentais.

## Limitações metodológicas

- O endpoint público do Power BI não é uma API contratual e pode mudar sem aviso.
- As concentrações de PM2.5 do VIGIAR são estimativas modeladas, não medições diretas de estações de monitoramento.
- Os dados são agregados por município e período, impedindo inferência individual ou causal.
- A concordância depende de referência independente disponível; ausência de referência é reportada como **Não avaliado**.
- A repetibilidade da aquisição online não é testada offline; o componente de reprodutibilidade cobre checksum e processamento.

## Perspectiva futura

Investigar possibilidades de integração com outras infraestruturas de monitoramento ambiental, incluindo o AlertAr Saúde, ampliando as possibilidades de construção e análise de séries históricas de poluentes atmosféricos. A integração deverá preservar a separação metodológica entre fontes, documentar compatibilidades temporais, geográficas e de indicadores e não misturar fontes sem validação própria.
