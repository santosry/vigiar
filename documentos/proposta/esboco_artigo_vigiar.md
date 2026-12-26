# Esboço de artigo — pacote vigiar

**Título provisório:** *vigiar: um pacote em R para aquisição, validação e
reprodutibilidade de dados de vigilância ambiental em saúde a partir do painel
VIGIAR do Ministério da Saúde*

**Autores:** Ryan de Paulo Santos, Raphael de Freitas Saldanha, [demais
coautores a definir]

**Formato pretendido:** artigo metodológico/software aplicado à saúde pública,
com exemplo de aplicação em epidemiologia ambiental.

---

## Resumo estruturado (rascunho)

**Introdução.** Os dados de vigilância em saúde ambiental do Ministério da
Saúde, disponibilizados no painel VIGIAR, são essenciais para investigar a
exposição da população brasileira à poluição do ar. O acesso é público, mas a
obtenção programática, a validação e o registro das mudanças de estrutura do
painel ainda não estão padronizados, o que limita a reprodutibilidade e a
escala das análises.

**Objetivo.** Apresentar o desenvolvimento, a arquitetura e as funcionalidades
do pacote `vigiar`, avaliar sua concordância com os dados do painel original e
demonstrar uma aplicação em epidemiologia ambiental no estado do Rio de Janeiro.

**Métodos.** O pacote foi desenvolvido em R com arquitetura em camadas
(conexão, aquisição, validação, processamento, auditoria/diagnóstico,
reprodutibilidade e exportação). A validação inclui checagens de integridade,
esquema, códigos IBGE, datas, unidades, duplicatas e quebras de série, com
detecção de mudanças estruturais por *schema lock*. A concordância entre os
dados obtidos pelo pacote e uma referência exportada do painel foi avaliada por
pareamento por município/ano, com viés, MAE, RMSE, correlações de Pearson e
Spearman, CCC de Lin, limites de Bland-Altman, percentual de concordância
absoluta e kappa por limiares de referência. Como aplicação, estimaram-se
séries descritivas de PM2,5 e indicadores de exposição/limiares para municípios
e macrorregiões de saúde do Rio de Janeiro.

**Resultados esperados/demonstração.** Descrição das tabelas, funções e fluxo
de uso; taxas de concordância com o painel original; séries e indicadores
ambientais ilustrativos, com código e dados reprodutivelmente disponíveis.

**Conclusão.** O `vigiar` reduz o trabalho manual e o risco de erro na obtenção
de dados do VIGIAR, incorpora controle de qualidade e registro de mudanças do
painel, e fornece uma base reprodutível para pesquisas em epidemiologia
ambiental e para o fortalecimento do SUS.

**Palavras-chave:** vigilância em saúde ambiental; poluição do ar; PM2,5;
ciência aberta; software em R; reprodutibilidade; SUS.

---

## 1. Introdução

Redigir abordando:

- carga da poluição do ar para a saúde e relevância da vigilância ambiental no
  SUS (VIGIAR);
- disponibilidade dos dados no painel VIGIAR/Power BI e limitações do acesso
  manual: esforço, fragilidade, ausência de registro de versão e de controle de
  qualidade;
- papel de ferramentas abertas como o `microdatasus` na democratização do
  acesso a dados de saúde;
- lacuna: ausência de ferramenta em R dedicada à obtenção, validação,
  monitoramento de esquema e auditoria dos dados do VIGIAR;
- contribuição do trabalho: (i) arquitetura e funcionalidades do pacote;
  (ii) mecanismos de validação e detecção de mudanças no painel; (iii)
  avaliação formal de concordância com o painel original; (iv) exemplo de
  aplicação em epidemiologia ambiental; (v) disponibilização em código aberto.

## 2. Objetivo

Desenvolver, documentar e avaliar o pacote `vigiar` para aquisição,
processamento, validação e análise reprodutível de dados do VIGIAR, avaliando
sua concordância com o painel original e demonstrando sua aplicação em um
estudo descritivo de exposição a PM2,5 em municípios do Rio de Janeiro.

**Objetivos específicos:**

1. descrever a arquitetura e a API pública do pacote;
2. implementar e demonstrar controles de qualidade e de mudança estrutural do
   painel;
3. quantificar a concordância entre os dados obtidos pelo pacote e os dados
   apresentados no painel VIGIAR;
4. apresentar uma aplicação reprodutível em epidemiologia ambiental;
5. disponibilizar código, documentação, testes e dados de exemplo abertamente.

## 3. Métodos

### 3.1. Delineamento e fonte de dados

Estudo metodológico de desenvolvimento e avaliação de software, com estudo de
validação de medidas (concordância entre duas formas de obtenção do mesmo dado)
e exemplo aplicado de delineamento ecológico descritivo de séries temporais.

Os dados são provenientes do painel público **VIGIAR — Vigilância em Saúde
Ambiental** do Ministério da Saúde, hospedado no Power BI ("Publish to Web",
acesso anônimo). As tabelas utilizadas serão descritas conforme o domínio:
concentração de PM2,5 anual e mensal, dias acima de limiares da OMS e do
CONAMA, população exposta por faixa de concentração, indicadores de saúde,
exposição indoor a combustíveis sólidos e cadastro de municípios.

Para o exemplo aplicado, considerar-se-á o estado do Rio de Janeiro, seus 92
municípios e as 9 macrorregiões de saúde definidas pela SES-RJ, no período de
[definir período, ex.: 2010–2024] para as séries anuais e [definir período]
para as séries mensais. A escolha do recorte deverá ser justificada pela
disponibilidade e completude dos dados, documentada no fluxo de auditoria.

### 3.2. Desenvolvimento e arquitetura do pacote

O pacote foi desenvolvido em R (versão mínima 4.1.0), com licença MIT e código
aberto no GitHub. A arquitetura segue sete camadas:

1. **Conexão e sessão:** estabelecimento de sessão anônima com o endpoint
   público do Power BI (`vigiar_conectar()`, `vigiar_status()`,
   `vigiar_desconectar()`).
2. **Aquisição:** listagem de tabelas e esquema (`vigiar_tabelas()`,
   `vigiar_esquema()`), download geral e filtrado para o Rio de Janeiro
   (`vigiar_baixar()`, `vigiar_baixar_rj()`, `vigiar_baixar_com_cache()`), com
   decodificação do formato colunar DSR retornado pelo Power BI.
3. **Validação e esquema:** padronização de colunas, checagens de códigos IBGE,
   datas, unidades, duplicatas, valores ausentes e plausibilidade
   (`vigiar_padronizar_colunas()`, `vigiar_validar_*()`,
   `vigiar_checar_dados()`), além de *schema lock* e detecção de alterações
   estruturais (`vigiar_esquema_lock()`, `vigiar_esquema_verificar()`).
4. **Processamento:** conversão tipada e padronização por domínio
   (`process_pm25()`, `process_populacao_exposta()`,
   `process_indicadores_saude()`, `process_fracao_atribuivel()`,
   `process_exposicao_indoor()`, `process_municipios()`, `process_ufs()`).
5. **Auditoria e diagnóstico:** auditoria estruturada com checksums SHA-256,
   perfis de *compliance* e diagnóstico de séries com classificação de
   severidade (`vigiar_auditar()`, `vigiar_compliance_check()`,
   `vigiar_diagnosticar_serie()`, `vigiar_checar_quebra_serie()`).
6. **Reprodutibilidade:** cache local, snapshots com checksum, congelamento de
   esquema e exportação em CSV, RDS e Parquet (`vigiar_cache_*()`,
   `vigiar_snapshot()`, `vigiar_salvar_snapshot()`, `vigiar_esquema_lock()`,
   `vigiar_exportar_*()`).
7. **Documentação e ciclo de vida:** documentação com `roxygen2`, site e
   e-book, exemplos executáveis, registro de ciclo de vida da API
   (`vigiar_lifecycle()`) e testes automatizados.

A descrição deverá incluir um diagrama do fluxo:

```
painel VIGIAR (Power BI)
  → conexão/sessão → aquisição (DSR) → validação/schema → processamento
  → auditoria/diagnóstico → reprodutibilidade (cache/snapshot/checksum)
  → exportação/análise
```

### 3.3. Validação de dados e monitoramento de mudanças do painel

A qualidade dos dados será avaliada em duas dimensões:

**(a) Validação intrínseca.** Cada tabela processada passa por checagens:

- integridade: número de linhas/colunas, duplicatas, valores ausentes;
- domínio: códigos IBGE no intervalo válido e pertencentes à UF de interesse;
- temporal: anos e meses plausíveis, cobertura temporal e anos faltantes;
- unidades: valores de PM2,5 dentro de faixa fisicamente plausível
  (0–1000 µg/m³), populações positivas, frações em [0, 1];
- consistência: valores constantes, quebras abruptas de série (variação
  > 200% e > 10 µg/m³ entre anos consecutivos), cobertura espacial;
- classificação de severidade: `ok`, `aviso`, `problema`, `crítico`.

**(b) Monitoramento estrutural do painel.** O esquema lógico do painel (nomes de
tabelas, colunas e tipos) é congelado em um arquivo JSON de *schema lock*
(`vigiar_esquema_lock()`). A cada verificação
(`vigiar_esquema_verificar()`), o esquema ao vivo é comparado ao congelado,
registrando tabelas adicionadas/removidas, colunas adicionadas/removidas e
mudanças de tipo de coluna. Mudanças são reportadas explicitamente, com
classificação de impacto e orientação de atualização, evitando falhas
silenciosas ou interpretações equivocadas. Esse mecanismo atende diretamente
ao desafio de manutenção de pacotes que dependem de endpoints não contratuais.

### 3.4. Avaliação de concordância com o painel original

**Desenho.** Estudo de concordância entre dados obtidos pelo pacote
(`pacote`) e dados de referência exportados diretamente do painel VIGIAR
(`painel`), considerando a mesma tabela, período, agregação e unidade.

**Procedimento de extração da referência.** A referência será exportada do
painel em formato tabular (CSV), com data/hora de exportação registrada e
identificação da versão do painel. Os registros serão pareados por chave
composta por código do município (IBGE), ano e, quando aplicável, mês. Pares
com chaves duplicadas, incompletas ou não correspondentes serão documentados
e tratados conforme regra pré-especificada (exclusão de chaves incompletas;
inspeção manual de duplicatas).

**Tamanho da amostra.** Serão incluídos todos os registros disponíveis no
período definido, sem amostragem, totalizando [N] observações pareadas
potenciais (com base em 92 municípios × [anos] para a série anual; e
92 × [meses] para a série mensal). A análise será estratificada por ano e por
município/macrorregião quando pertinente.

**Medidas de concordância.** Para a variável de interesse principal (PM2,5),
com pacote \(X_i\) e painel \(Y_i\), e erro \(d_i = X_i - Y_i\):

- **viés:** \(\bar{d} = \frac{1}{n}\sum d_i\);
- **erro absoluto médio (MAE):** \(\frac{1}{n}\sum |d_i|\);
- **erro quadrático médio (RMSE):** \(\sqrt{\frac{1}{n}\sum d_i^2}\);
- **erro máximo e mediano absoluto;**
- **correlação linear de Pearson** e **correlação de postos de Spearman**;
- **coeficiente de correlação de concordância de Lin (CCC):**
  \[
  \rho_c = \frac{2\,\mathrm{cov}(X,Y)}
  {\mathrm{var}(X)+\mathrm{var}(Y)+(\bar{X}-\bar{Y})^2};
  \]
- **limites de concordância de Bland–Altman (95%):**
  \(\bar{d} \pm 1{,}96\,s_d\), com \(s_d\) o desvio-padrão de \(d_i\);
- **percentual de concordância absoluta:** proporção de pares com
  \(|d_i| \le \tau\), com tolerância \(\tau\) pré-especificada
  (padrão de 0,01 µg/m³; análise de sensibilidade com \(\tau = 0{,}1\),
  \(0{,}5\) e \(1{,}0\) µg/m³);
- **acordo de classificação por limiares de referência** (por exemplo, 5, 15
  e 25 µg/m³, conforme diretrizes OMS/CONAMA): percentual de acordo e
  **kappa de Cohen** para classificação binária acima/abaixo do limiar.

**Critérios de interpretação.** Serão reportados, de forma descritiva, o
viés, os limites de Bland–Altman e a proporção de pares dentro da tolerância.
O status global será classificado como: `idêntico` (todos os pares dentro da
tolerância), `concordante` (≥ 95% dos pares dentro da tolerância) ou
`divergente` (< 95%). As análises serão conduzidas no R com a função
`vigiar_concordancia()`, que implementa todas as métricas acima e retorna a
tabela de pares e a lista de divergências.

**Análises de sensibilidade.** Repetir a avaliação (i) por ano; (ii) por
macrorregião de saúde; (iii) excluindo valores ausentes; (iv) variando a
tolerância; e (v) comparando séries anuais e mensais. Divergências
sistemáticas deverão ser investigadas quanto a arredondamento, momento de
extração, filtros do painel e mudanças de esquema.

**Reprodutibilidade.** Serão registrados: versão do R, versão do pacote,
*commit* do GitHub, data de execução, checksum SHA-256 dos dados
(`vigiar_checksum()`) e, quando possível, snapshot dos dados
(`vigiar_salvar_snapshot()`). O código da análise será disponibilizado em
repositório público.

### 3.5. Exemplo de aplicação em epidemiologia ambiental

**Delineamento.** Estudo ecológico descritivo de séries temporais de exposição
a PM2,5 nos municípios do Rio de Janeiro, com objetivo de demonstrar o uso do
pacote em um fluxo analítico realista e reprodutível — sem inferência causal.

**Fluxo analítico:**

1. download e processamento das tabelas anuais e mensais de PM2,5, população
   exposta, dias críticos e indicadores de saúde;
2. validação e auditoria (`vigiar_checar_dados()`, `vigiar_auditar()`);
3. diagnóstico das séries (`vigiar_diagnosticar_serie()`);
4. cálculo de séries agregadas por ano, município e macrorregião de saúde
   (`vigiar_agregar_tempo()`, `vigiar_serie_temporal()`,
   `vigiar_tendencia_descritiva()`);
5. indicadores descritivos: média e distribuição municipal de PM2,5; número de
   municípios acima dos limiares OMS/CONAMA; população exposta por faixa de
   concentração; dias acima dos limiares; tendência anual descritiva;
6. figuras e tabelas: série temporal estadual com banda de dispersão
   municipal; mapa/ranking municipal no ano mais recente; comparação entre
   macrorregiões; distribuição da população exposta;
7. discussão dos resultados à luz da literatura, sem atribuição causal.

**Unidade de análise e variáveis.** Município (código IBGE) e ano/mês;
PM2,5 médio (µg/m³); população exposta por faixa; número de dias acima dos
limiares; indicadores de saúde disponibilizados pelo VIGIAR.

**Análise estatística.** Estatísticas descritivas (média, mediana, desvio
padrão, mínimo, máximo, percentis, número de municípios com dados), séries
temporais e variações anuais. Não serão ajustados modelos de associação
nesse primeiro artigo, para manter o foco na descrição e validação da
ferramenta; essa possibilidade fica registrada como extensão futura.

### 3.6. Aspectos éticos, uso responsável e declaração de IA

Por se tratar de dados públicos agregados por município, sem identificação
individual, o estudo não envolve dados pessoais. Serão respeitadas as
limitações de uso dos dados do VIGIAR, com explicitação de que o pacote não é
oficial do Ministério da Saúde e de que o acesso programático depende de um
endpoint público sujeito a mudanças. O uso de ferramentas de inteligência
artificial no desenvolvimento será declarado conforme política do periódico e
documento de transparência do projeto (`AI_USE_DECLARATION.md`).

### 3.7. Software e disponibilidade

- Linguagem: R >= 4.1.0;
- pacotes principais: httr2, dplyr, jsonlite, tibble, checkmate, cli, openssl;
- testes: testthat, com cobertura controlada por *ratchet* em integração
  contínua;
- documentação: pkgdown e e-book;
- licença: MIT;
- disponibilidade: GitHub (`https://github.com/santosry/vigiar`) e arquivo de
  versão citável (`CITATION.cff`).

---

## 4. Resultados (estrutura prevista)

### 4.1. Arquitetura e funcionalidades do pacote

- Quadro 1: camadas, funções principais e finalidade.
- Figura 1: diagrama do fluxo de dados e validação.
- Quadro 2: tabelas disponíveis e domínios cobertos.
- Descrição da API, exemplos mínimos de uso e desempenho dos testes.

### 4.2. Validação e monitoramento estrutural

- Resultados das checagens de integridade da base analisada (número de
  registros, ausentes, duplicatas, cobertura).
- Demonstração da detecção de mudança de esquema (exemplo simulado ou
  observado) e do comportamento do *schema lock*.

### 4.3. Concordância com o painel original

- Tabela 1: número de pares, viés, MAE, RMSE, erro máximo, correlação de
  Pearson/Spearman, CCC, limites de Bland–Altman, percentual dentro da
  tolerância e status, por tabela/período.
- Tabela 2: acordo de classificação por limiar (acordo % e kappa).
- Figura 2: diagrama de dispersão pacote × painel com linha de identidade.
- Figura 3: gráfico de Bland–Altman.
- Tabela suplementar: divergências individuais (município, ano, valores e
  erro).

### 4.4. Aplicação em epidemiologia ambiental

- Tabela 3: estatísticas descritivas de PM2,5 por ano e macrorregião.
- Figura 4: série temporal de PM2,5 no Rio de Janeiro (média e dispersão).
- Figura 5: municípios/macrorregiões acima dos limiares OMS/CONAMA.
- Figura 6: população exposta por faixa de concentração (se disponível).
- Síntese descritiva dos padrões observados.

---

## 5. Discussão (tópicos previstos)

- contribuição do pacote para reprodutibilidade, escala e transparência no uso
  de dados do VIGIAR;
- relevância dos controles de qualidade e do monitoramento de esquema em
  endpoints não contratuais;
- interpretação da concordância: implicações de arredondamento, atualização do
  painel e filtros de extração;
- potencial do fluxo para outras UFs e para integração com SIH, SIM e outros
  sistemas (via códigos IBGE);
- articulação com iniciativas como `microdatasus` e o Observatório de Clima e
  Saúde/Fiocruz;
- limitações: PM2,5 estimado por satélite/modelagem; população exposta por
  projeções; indicadores agregados; dependência do painel e possível
  indisponibilidade; natureza descritiva do exemplo; necessidade de validação
  contínua;
- perspectivas: extensão para outros poluentes e séries históricas
  construídas em colaboração com o Observatório de Clima e Saúde, integração
  com AlertAr Saúde, testes de associação em estudos futuros.

## 6. Conclusão

Retomar: o `vigiar` operacionaliza o acesso reprodutível aos dados do VIGIAR,
fortalece o controle de qualidade e a documentação de mudanças do painel,
apresenta concordância [resultado] com o painel original e viabiliza análises
em epidemiologia ambiental com código aberto, contribuindo para a pesquisa em
saúde pública e para o SUS.

---

## 7. Cronograma e divisão de tarefas (proposta)

| Etapa | Responsável principal | Apoio | Prazo |
|-------|-----------------------|-------|-------|
| Definição do recorte e exportação da referência do painel | Ryan | Raphael | [mês] |
| Execução da avaliação de concordância e análises de sensibilidade | Ryan | Raphael | [mês] |
| Aplicação em epidemiologia ambiental (séries, indicadores, figuras) | Ryan | Raphael | [mês] |
| Revisão da arquitetura, validação e texto de métodos | Raphael | Ryan | [mês] |
| Redação do manuscrito e submissão | Ryan + Raphael | — | [mês] |

## 8. Referências-base (a completar)

- Saldanha RF et al. `microdatasus`: pacote R para download e processamento de
  dados do DATASUS. (referência do autor)
- Saldanha RF. *Sistemas de Informação em Saúde no Brasil*. (referência do
  autor)
- Ministério da Saúde. VIGIAR — Vigilância em Saúde Ambiental.
- Organização Mundial da Saúde. Diretrizes globais de qualidade do ar (2021).
- CONAMA. Resolução sobre padrões de qualidade do ar.
- Lin LI-K. A concordance correlation coefficient to evaluate reproducibility.
  *Biometrics*. 1989.
- Bland JM, Altman DG. Statistical methods for assessing agreement between two
  methods of clinical measurement. *Lancet*. 1986.
- Cohen J. A coefficient of agreement for nominal scales. 1960.
- Artigos sobre reprodutibilidade computacional e ciência aberta em saúde.

---

## Notas para o debate com o Raphael

1. A avaliação de concordância já está implementada no pacote
   (`vigiar_concordancia()`), incluindo CCC, Bland–Altman e kappa por limiares.
   Definir apenas o recorte, a tolerância e o formato da referência exportada.
2. O monitoramento de esquema agora detecta também mudanças de tipo de coluna
   além de tabelas/colunas adicionadas ou removidas.
3. Sugestão de ampliar a aplicação com séries históricas de poluentes e/ou
   integração com o AlertAr Saúde, conforme disponibilidade de dados do
   Observatório de Clima e Saúde.
4. Definir periódico-alvo e ordem de autoria após alinhamento de contribuições.
