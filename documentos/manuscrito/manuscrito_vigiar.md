# Vigiar: desenvolvimento e validação de um pacote R para aquisição automatizada, auditoria e reprodutibilidade de dados ambientais em saúde no Brasil

## 1. Introdução

Diversos estudos apontam a poluição do ar como fator de risco ambiental para doenças respiratórias, cardiovasculares e neoplasias. Estudos recentes no Brasil mostraram associação entre exposição a PM2,5 e mortalidade por queimadas [7] e agravamento de doenças cardiorrespiratórias em dias de calor [8]. Na Amazônia, a fumaça de queimadas foi usada como indicador de exposição para milhões de habitantes [6], e padrões de queimada de biomassa foram associados a tendências de adenocarcinoma pulmonar em São Paulo [14].

Na vigilância em saúde ambiental, são necessários dados ambientais e de saúde organizados, comparáveis ao longo do tempo e acessíveis a pesquisadores e gestores [9,10].

Mantido pelo Ministério da Saúde, o painel da Vigilância em Saúde Ambiental (VIGIAR) reúne indicadores de qualidade do ar, população exposta, dias acima de limiares e indicadores de saúde em um dashboard Power BI de acesso público [18]. O painel amplia a transparência dos dados, porém não oferece uma interface de programação de aplicações (API) pública contratual com documentação estável. Além disso, a obtenção manual de tabelas, a repetição de filtros e a ausência de registro de versão dificultam a reprodutibilidade, a construção de séries históricas e a auditoria de extrações [3,11,12,15,16].

Por isso, ferramentas computacionais abertas para sistemas de informação em saúde, como o microdatasus [21,22], o Rtabnetsp [11] e o PaNasc [12], mostraram que a automação documentada reduz o esforço operacional e melhora a rastreabilidade. No entanto, a validação desses instrumentos contra a fonte original e o monitoramento de mudanças no esquema do painel permanecem desafios metodológicos [1,3,18].

Dados de saúde pública também devem seguir princípios FAIR (Findable, Accessible, Interoperable and Reusable) para que possam ser encontrados, compreendidos e reutilizados por outros grupos [1,13]. No caso de software científico, os princípios FAIR para software de pesquisa (FAIR for Research Software, FAIR4RS) orientam documentação, versionamento, metadados, testes e preservação de dependências [1,2,4]. Na literatura brasileira recente, diferentes iniciativas seguiram linha semelhante de automação e abertura de dados de saúde.

Voltado ao estado de São Paulo, o Rtabnetsp [11] organiza a extração de indicadores de saúde do estado de São Paulo a partir do Sistema TabNet (TABNET). O PaNasc [12] automatiza a extração e a análise de dados do Sistema de Informações sobre Nascimentos (SINASC). A Plataforma de Ciência de Dados aplicada à Saúde (PCDaS) [16] estrutura um ambiente de ciência de dados para o Sistema Único de Saúde (SUS), e o Centro de Integração de Dados e Conhecimentos para Saúde (CIDACS) [15] discute uma estratégia nacional de dados populacionais e de saúde.

Entretanto, o microdatasus consolidou o acesso programático a sistemas do Departamento de Informática do Sistema Único de Saúde (DATASUS) e foi a principal inspiração para a arquitetura em camadas e para a filosofia de validação adotada neste trabalho [21,22]. Iniciativas de vigilância ambiental também avançaram no monitoramento da qualidade do ar com sensores de baixo custo [10] e na discussão das diretrizes de vigilância de poluição por queimadas [9,17,20].

Não foi identificado um fluxo aberto que combine aquisição com filtro municipal no servidor, validação estrutural, banco de referência independente, avaliação de concordância contra o painel VIGIAR, monitoramento de alterações de esquema e demonstração de uso em epidemiologia ambiental.

Buscou-se responder em que medida o pacote vigiar reproduz os valores do painel VIGIAR e quais alterações da fonte podem comprometer essa reprodução.

## 2. Objetivos

Geral: desenvolver e avaliar o pacote computacional vigiar, em R, para aquisição automatizada, validação, auditoria, avaliação de concordância e processamento reprodutível dos dados disponibilizados pelo painel VIGIAR.

Metas específicas:

- Descrever a arquitetura computacional e as funcionalidades do pacote, incluindo o filtro municipal no servidor para o foco inicial em Campos dos Goytacazes e o filtro de Unidade Federativa (UF) para o estado do Rio de Janeiro.
- Avaliar a integridade, a completude, a consistência geográfica e temporal, a concordância com o painel original, a estabilidade da fonte e a reprodutibilidade das extrações e do processamento.
- Demonstrar a aplicação do pacote em uma análise descritiva de indicadores ambientais e de saúde nos 92 municípios do Rio de Janeiro, com destaque para Campos dos Goytacazes, sem inferência causal.

## 3. MATERIAIS, PROCEDIMENTOS E MÉTODOS

### 3.1. Desenho, fonte de dados e população de estudo

O estudo é metodológico e envolve o desenvolvimento e avaliação de software científico, com duas etapas analíticas: avaliação de concordância contra referência independente e aplicação descritiva em epidemiologia ambiental. A unidade de análise foi o município por ano ou mês. A fonte foi o painel público VIGIAR do Ministério da Saúde, hospedado no Power BI com acesso anônimo [18]. O painel possui 32 tabelas, incluindo df_anual (média anual de PM2,5), df_dias (dias mensais acima de limiares), pop (população por grupo) e tb_muni (indicadores de saúde municipais), usadas neste estudo.

Campos dos Goytacazes foi o foco inicial, no estado do Rio de Janeiro (código do Instituto Brasileiro de Geografia e Estatística (IBGE) 330100), com suporte ao cadastro dos 92 municípios e das 9 macrorregiões de saúde do Rio de Janeiro [19]. A escolha de Campos como foco inicial decorre do escopo inicial do projeto e da necessidade de demonstrar uma aquisição que não dependa do download da tabela completa do Brasil. O período da aplicação foi 2010 a 2025, conforme a disponibilidade das tabelas.

Para a validação de concordância, foi usado df_anual em 2021 e 2022 para todos os 92 municípios do Rio de Janeiro, totalizando 184 observações município-ano.

O ano de 2020 foi excluído porque a extração bruta tinha cobertura incompleta (2.150 de 5.570 municípios), o que impediria comparação homogênea. A referência é, portanto, um censo administrativo dos municípios do Rio de Janeiro nos dois anos disponíveis, e não uma amostra probabilística; não houve cálculo de tamanho amostral, e não foram realizados testes de hipótese formais, pois o objetivo é metodológico e descritivo.

Tais dados são agregados por município e período. As concentrações de PM2,5 são estimativas modeladas, não medições diretas de estações de monitoramento [17,18]. Os indicadores de saúde do VIGIAR são estimativas populacionais com intervalos de incerteza [18]. Por isso, a aplicação foi planejada como análise ecológica descritiva, sem atribuição de causalidade [6,8,14].

### 3.2. Arquitetura computacional e mecanismo de aquisição

Para essa finalidade, o pacote foi desenvolvido em R (versão mínima 4.1.0), com licença MIT e repositório público no GitHub. A arquitetura em camadas foi inspirada no microdatasus [21,22] e organizada em sete camadas. A primeira cuida da conexão e da sessão anônima com o endpoint público do Power BI (vigiar_conectar(), vigiar_status() e vigiar_desconectar()). A segunda realiza a aquisição de tabelas, com decodificação do formato colunar Data Shape Response (DSR) e filtros no servidor (vigiar_baixar(), vigiar_baixar_campos(), vigiar_baixar_rj(), vigiar_tabelas() e vigiar_esquema()).

Cabe à terceira camada fazer a validação e o monitoramento de esquema (vigiar_padronizar_colunas(), vigiar_validar_*(), vigiar_checar_dados(), vigiar_esquema_lock(), vigiar_esquema_verificar() e vigiar_estabilidade_fonte()). A quarta processa e padroniza colunas por domínio (process_pm25(), process_populacao_exposta(), process_indicadores_saude(), process_fracao_atribuivel(), process_exposicao_indoor(), process_municipios() e process_ufs()).

A quinta realiza auditoria, diagnóstico e classificação de severidade (vigiar_auditar(), vigiar_compliance_check(), vigiar_diagnosticar_serie() e vigiar_checar_quebra_serie()).

Já a sexta camada garante reprodutibilidade por cache, snapshots, checksums e schema lock (vigiar_cache_*(), vigiar_snapshot(), vigiar_verificar_snapshot(), vigiar_salvar_snapshot() e vigiar_avaliar_reprodutibilidade()). A sétima reúne documentação, testes, integração contínua e exportação em formatos abertos (vigiar_exportar_*(), vigiar_validacao_completa() e vigiar_lifecycle()).

Para acessar o painel, usa-se uma sessão anônima do tipo "Publish to Web", com extração de cookie e token de sessão, consulta ao esquema conceitual e envio de comandos SemanticQueryDataShapeCommand. O filtro municipal no servidor foi implementado com uma cláusula Where de comparação de igualdade (ComparisonKind = 0) sobre a coluna municipal da tabela, com o código IBGE em formato inteiro (330100L). A função vigiar_baixar_campos() solicita ao painel apenas os registros de Campos dos Goytacazes e aplica uma verificação local complementar.

Dessa forma, a consulta não precisa transferir a tabela completa do Brasil para a memória quando o interesse é um município.

Quando a tabela tem coluna de UF, vigiar_baixar_rj() aplica filtro de UF no servidor, o que evita o truncamento pelo limite de linhas da API e recupera todos os anos disponíveis. Essa correção foi necessária porque a estratégia anterior de partição por ano retornava apenas parte do período e podia omitir anos intermediários. O pacote mantém o fluxo para o estado do Rio de Janeiro e o cadastro de municípios foi corrigido e conferido contra a API oficial do IBGE [19], com 92 códigos, nomes e macrorregiões de saúde, faixa oficial de 330010 a 330630 e Campos dos Goytacazes em 330100.

No parser do formato DSR, ajustou-se o reconhecimento do mapa de valores nulos em qualquer chave diferente de C, R e S, incluindo o símbolo Unicode correspondente. Essa correção evitou deslocamento de colunas em tabelas com campos nulos, como tb_muni. O processamento também passou a mapear corretamente n_dias_oms para n_dias_criticos, cod_mun para cod_municipio e a preservar períodos epidemiológicos como "2023-2025" em process_indicadores_saude(). A coleta e o processamento foram documentados em scripts versionados em data-raw/reference/ e data-raw/aplicacoes/campos/.

**Quadro 1.** Principais funções do pacote vigiar.

| Camada | Principais funções | Finalidade |
|---|---|---|
| Conexão | vigiar_conectar(); vigiar_status(); vigiar_desconectar(); vigiar_sessao_ativa() | Abrir, verificar e encerrar a sessão anônima no painel. |
| Aquisição | vigiar_tabelas(); vigiar_esquema(); vigiar_baixar(); vigiar_baixar_campos(); vigiar_baixar_rj(); vigiar_filtrar_municipio(); vigiar_campos_codigo() | Listar, baixar e filtrar tabelas, com filtro municipal e de UF no servidor. |
| Processamento | process_pm25(); process_populacao_exposta(); process_indicadores_saude(); process_fracao_atribuivel(); process_exposicao_indoor(); process_municipios(); process_ufs() | Padronizar colunas, tipos e classes por domínio. |
| Validação e auditoria | vigiar_validar_ibge(); vigiar_validar_datas(); vigiar_validar_unidades(); vigiar_validar_rj(); vigiar_checar_dados(); vigiar_auditar(); vigiar_compliance_check(); vigiar_diagnosticar_serie(); vigiar_checar_quebra_serie() | Verificar integridade, consistência, severidade e séries temporais. |
| Concordância e referência | vigiar_concordancia(); vigiar_referencia_modelo(); vigiar_referencia_validar(); vigiar_referencia_salvar(); vigiar_referencia_ler(); vigiar_referencia_conferir(); vigiar_tolerancias_indicadores(); vigiar_tolerancia_indicador(); vigiar_registrar_historico() | Comparar com referência extraída do painel, validar evidências e registrar histórico. |
| Estabilidade e reprodutibilidade | vigiar_esquema_lock(); vigiar_esquema_verificar(); vigiar_estabilidade_fonte(); vigiar_checksum(); vigiar_snapshot(); vigiar_verificar_snapshot(); vigiar_comparar_snapshots(); vigiar_avaliar_reprodutibilidade() | Congelar esquema, classificar alterações, calcular checksums e verificar repetibilidade. |
| Relatório e exportação | vigiar_validacao_completa(); vigiar_relatorio_diagnostico(); vigiar_exportar_csv(); vigiar_exportar_rds(); vigiar_exportar_parquet(); vigiar_exportar_auditoria(); vigiar_exportar_log() | Consolidar a validação, gerar relatórios HTML e exportar tabelas e auditorias. |
| Governança da API | vigiar_lifecycle(); vigiar_dicionario(); vigiar_variaveis(); vigiar_descrever_variavel(); vigiar_info() | Consultar dicionário, catálogo, ciclo de vida e metadados. |

Fonte: elaboração própria (2026).

### 3.3. Validação estrutural e qualidade dos dados

Revisões recentes da literatura destacam a qualidade dos dados de sistemas de informação em saúde [23]. Cada tabela foi submetida a verificações de integridade e consistência implementadas em vigiar_auditar(), vigiar_checar_dados() e vigiar_diagnosticar_serie(). A auditoria verifica o esquema esperado, com existência de tabelas e colunas documentadas, tipos de dados e comparação com um schema lock. Também avalia integridade, número de linhas e colunas, duplicidades, valores ausentes e colunas com valor único.

A consistência geográfica verifica se os códigos IBGE estão no intervalo válido (110001 a 530010), se há municípios fora do escopo e se a cobertura dos 92 municípios do Rio de Janeiro está completa. A consistência temporal verifica anos entre 2000 e o ano corrente, meses entre 1 e 12, cobertura, anos faltantes e combinações inválidas. As unidades e a plausibilidade incluem PM2,5 entre 0 e 1000 µg/m³, populações não negativas, frações no intervalo esperado e valores zerados ou constantes.

Quebras abruptas de série são identificadas por variação relativa superior a 200% e diferença absoluta superior a 10 µg/m³ entre anos consecutivos. Valores extremos por intervalo interquartil são verificados no perfil de compliance rigoroso. Os problemas foram classificados em ok, aviso, problema e crítico.

A auditoria de esquema reconheceu nomes padronizados pelo dicionário de variáveis e separou colunas ausentes de colunas extras. No relatório consolidado, a ausência de colunas opcionais não incluídas no download foi classificada como ressalva, enquanto colunas extras, duplicidades, tabela vazia, valores implausíveis ou taxa de ausentes superior a 20% foram tratados como problemas graves. Nenhuma alteração foi aplicada silenciosamente aos dados; cada divergência foi registrada em mensagens, tabelas de auditoria e relatório.

### 3.4. Banco de referência por extração independente

Esse banco foi construído a partir de uma extração direta do painel, sem usar as funções de aquisição do pacote, seguindo princípios de documentação e rastreabilidade [1,3,13]. Essa independência é de implementação, pois o script data-raw/reference/coletar_referencia.R mantém cliente Hypertext Transfer Protocol (HTTP) e parser Data Shape Response (DSR) próprios; a fonte primária é o mesmo painel público VIGIAR. Portanto, a referência não constitui uma fonte externa de ouro, como um monitor de superfície ou uma base administrativa independente, e essa distinção foi incorporada às limitações.

Foram feitas duas extrações independentes (A e B) em sessões novas.

Na extração A, as colunas foram projetadas na ordem (muni, UF, ano, Media_pm25) e a extração B na ordem (ano, muni, Media_pm25, UF), ambas com ordenação por ano descendente e limite de 50 mil linhas. As duas extrações foram comparadas linha a linha e produziram valores idênticos para 13.290 linhas de 5.570 municípios nos anos disponíveis de 2020 a 2022. A igualdade foi verificada com tolerância numérica zero após ordenação por município e ano e alinhamento das colunas.

Esse banco foi gerado por data-raw/reference/gerar_referencia_rj.R a partir das duas extrações e filtrado para os 92 municípios do Rio de Janeiro em 2021 e 2022, resultando em 184 observações de df_anual. O ano de 2020 não foi incluído porque a cobertura bruta era parcial (2.150 municípios no total nacional), enquanto 2021 e 2022 cobriram os 92 municípios.

Cada observação registrou identificador único, indicador, tabela, código e nome do município, ano e mês. Também registraram-se valor apresentado no painel, valor recuperado pelo pacote, data da consulta, filtros, precisão numérica, fonte de referência e evidência documental. Por fim, registraram-se dois conferentes e dois valores de conferência independente.

Foram preservadas as respostas brutas em JavaScript Object Notation (JSON) compactadas e os arquivos Comma-Separated Values (CSV) extraídos em data-raw/reference/evidencias/, com manifesto Secure Hash Algorithm 256 bits (SHA-256). A dupla conferência foi avaliada por vigiar_referencia_conferir(), que compara as duas leituras dentro da tolerância predefinida. Nenhum valor de referência foi inventado ou derivado do próprio pacote.

Mais tarde, o banco de referência foi ampliado por data-raw/reference/coletar_referencia_multitabela.R e data-raw/reference/gerar_referencia_multitabela.R. O processo manteve o cliente HTTP e o parser DSR próprios, duas extrações independentes (A e B) em sessões novas e projeções de colunas em ordens diferentes.

Os bancos ampliados incluem df_anual para o Rio de Janeiro (2010 a 2025; 1.472 observações) e para São Paulo (645 municípios, 2010 a 2025; 10.320 observações). Também incluem pop no Rio de Janeiro (2010 a 2025; 4.416 observações por categoria de exposição), df_dias no Rio de Janeiro (2010 a 2025; 35.328 observações para os indicadores OMS e CONAMA) e tb_muni no Rio de Janeiro (todos os períodos; 7.740 observações). Em tb_muni, 540 registros com estimativa ausente (alerta de população inferior a 10 mil habitantes) foram excluídos sem imputação e contabilizados no banco.

Em todos os casos, a comparação A/B usou tolerância numérica zero; divergências interrompiam a geração do banco. Cada arquivo foi validado por vigiar_referencia_validar(), submetido à dupla conferência por vigiar_referencia_conferir() e registrado em referencias_bancos.csv com SHA-256. O índice e as evidências foram preservados em data-raw/reference/, sem valores derivados do próprio pacote.

### 3.5. Avaliação da concordância

Neste estudo, avaliou-se a concordância em um estudo pareado entre dois procedimentos de obtenção do mesmo dado: a extração realizada pelo pacote vigiar (X) e a referência independente obtida diretamente do painel VIGIAR (Y), para os mesmos pares município-ano. A unidade de análise foi o par município-ano, e a população de referência foi o censo administrativo dos 92 municípios do Rio de Janeiro em 2021 e 2022 (n = 184), sem amostragem probabilística e sem imputação.

A meta principal é a reprodutibilidade da extração em relação ao que é exibido no painel. A validade das estimativas modeladas frente a medições de estações de monitoramento está fora desse objeto.

Em cinco etapas predefinidas, a avaliação foi organizada. A primeira verificou a integridade do pareamento. A segunda calculou métricas de erro absolutas e relativas. A terceira quantificou a concordância por meio de tolerância predefinida, do coeficiente de concordância de Lin e de limites de Bland-Altman. A quarta avaliou a concordância de classificação acima e abaixo de limiares. A quinta incluiu análise de sensibilidade e estimativa de incerteza por bootstrap.

Não foram realizados testes de hipótese formais; o objetivo foi descritivo e o relato seguiu recomendações para estudos de concordância e de limites de concordância [5,26].

Os parâmetros da comparação foram congelados em inst/extdata/protocolo_concordancia.json. O arquivo registra versão, data de congelamento, tabelas, indicadores, chaves, tolerâncias, semente e número de reamostragens do bootstrap, limiares, análise de sensibilidade, regras de exclusão e critérios de status. O arquivo é consultado por vigiar_protocolo_concordancia(), que valida campos obrigatórios e calcula o SHA-256 do protocolo; novas execuções usam esses parâmetros e registram o hash nos arquivos de evidência, evitando decisões post hoc.

Na etapa principal, a validação continua baseada em df_anual (2021 e 2022) para permitir comparação com o recorte histórico. O banco ampliado permite aplicar o mesmo protocolo a df_dias, pop, tb_muni, outros anos e outro estado.

Definiu-se a tolerância absoluta primária para PM2,5 anual a priori em 0,1 µg/m³, correspondente à precisão de exibição do painel (uma casa decimal), e a tolerância foi registrada em inst/extdata/tolerancias_indicadores.csv. Para os demais indicadores, as tolerâncias predefinidas foram 1 dia para dias críticos, 1 pessoa para população, 1 unidade para indicadores de saúde, 0,01 para proporções e 0,1 ponto percentual para percentuais. Cada registro contém a precisão de exibição e a justificativa, consultados por vigiar_tolerancia_indicador().

Esse limite foi aplicado antes da inspeção dos resultados e evita que diferenças de representação numérica de ponto flutuante sejam tratadas como divergências; a igualdade binária exata não foi usada como critério.

O pareamento usou o código IBGE de município e ano, com verificação de chaves duplicadas (que interrompem a análise), chaves incompletas (excluídas e contabilizadas) e pares presentes em apenas um dos conjuntos (reportados). Não houve imputação de valores ausentes; o número de pares comparáveis (n) foi a base de todas as métricas. Para cada par i, o erro foi definido pela Equação 1.

$$ dᵢ = Xᵢ - Yᵢ   (1) $$

Pela Equação 1, Xᵢ é o valor recuperado pelo pacote, Yᵢ é o valor da referência e dᵢ é o erro do par i.

Calculou-se o erro relativo percentual pela Equação 2, quando o valor de referência era diferente de zero.

$$ ERᵢ = 100 × |dᵢ| / |Yᵢ|   (2) $$

Nessa equação, ERᵢ é o erro relativo percentual do par i e |...| representa o valor absoluto.

A Equação 3 calcula o viés médio.

$$ d̄ = (1/n) Σᵢ dᵢ   (3) $$

Sendo n o número de pares comparáveis e Σᵢ representa a soma sobre os pares.

A Equação 4 calcula o erro absoluto médio (MAE).

$$ MAE = (1/n) Σᵢ |dᵢ|   (4) $$

MAE representa o erro absoluto médio.

A Equação 5 calcula a raiz do erro quadrático médio (RMSE).

$$ RMSE = √[(1/n) Σᵢ dᵢ²]   (5) $$

RMSE representa a raiz do erro quadrático médio.

Pela Equação 6, calcula-se o percentual de concordância.

$$ C = 100 × (1/n) Σᵢ I(|dᵢ| ≤ τ)   (6) $$

A expressão de C indica o percentual de pares dentro da tolerância τ e I é uma função indicadora que assume valor 1 quando |dᵢ| ≤ τ e 0 caso contrário.

O coeficiente de concordância de Lin (CCC) foi calculado pela Equação 7 [27].

$$ CCC = 2 × cov(X, Y) / [var(X) + var(Y) + (X̄ - Ȳ)²]   (7) $$

Sob a definição, cov(X,Y) é a covariância entre X e Y, var é a variância e X̄ e Ȳ são as médias dos valores do pacote e da referência.

Foram calculados os limites de concordância de Bland-Altman de 95% pela Equação 8 [5,26].

$$ L = d̄ ± 1,96 × s_d   (8) $$

L representa os limites de concordância e s_d é o desvio-padrão dos erros. Quando n < 2, as métricas que exigem variância foram reportadas como não estimáveis. A correlação de Pearson e a de Spearman foram calculadas apenas como descrição, sem uso como critério de concordância [5], pois medem associação e não concordância.

Indicadores categóricos tiveram concordância exata e kappa de Cohen [28]. A classificação acima ou abaixo dos limiares de 5, 15 e 25 µg/m³ foi avaliada por percentual de acordo, com intervalo de confiança de 95% pelo método de Wilson [30], e kappa [25,28]. Quando todos os pares ficaram do mesmo lado do limiar, o kappa não é estimável e isso foi reportado, mantendo-se o percentual de acordo e seu intervalo de confiança.

Definiu-se o status global como identico quando todos os pares ficaram dentro da tolerância, concordante quando pelo menos 95% ficaram dentro da tolerância e divergente nos demais casos. Essa regra foi definida a priori e não depende de correlação.

Sob análise de sensibilidade, consideraram-se tolerâncias de 0,01, 0,1, 0,5 e 1 µg/m³. As incertezas das métricas de concordância foram estimadas por bootstrap não paramétrico de pares, com reamostragem dos pares município-ano com reposição, 10.000 reamostragens, intervalo de confiança percentual de 95% e semente fixa 20261221 [29]. Foram obtidos IC95% para viés, MAE, RMSE, CCC, percentual dentro da tolerância e, quando aplicável, acordo e kappa por limiar.

Esse procedimento quantifica a variabilidade do conjunto de pares e não corrige a ausência de uma fonte externa de ouro; a semente foi registrada e o estado do gerador de números aleatórios do R foi restaurado ao final da chamada. O histórico de comparações foi registrado em data-raw/reference/historico_comparacoes.csv por vigiar_registrar_historico(), e os resultados, com checksum SHA-256 dos dados, foram preservados em data-raw/reference/evidencias/.

### 3.6. Estabilidade da fonte

Monitorou-se a estabilidade do painel por vigiar_esquema_lock() e vigiar_estabilidade_fonte(), com base em princípios de metadados e reprodutibilidade computacional [3,4]. O esquema do painel foi congelado em JSON, com nomes de tabelas, colunas e tipos. As comparações foram classificadas em alteração estrutural (tabela ou coluna adicionada ou removida, tipo alterado) e alteração de conteúdo (checksum de conteúdo diferente). As demais classes foram indisponibilidade temporária (tempo esgotado), falha de comunicação (erro de acesso ou sessão) e mudança semântica (possível renomeação de campo).

Cada evento recebeu severidade baixa, média ou alta e indicação de comprometimento de extrações anteriores.

Remover tabela ou coluna, mudar o tipo ou renomear um campo foram eventos tratados como comprometedores de extrações anteriores; adições receberam severidade baixa.

Foram realizadas duas comparações: entre o esquema ao vivo e um lock criado no mesmo dia (21/12/2026), e entre o esquema ao vivo e um lock histórico do repositório, datado de 19/07/2026. A primeira verifica a consistência imediata; a segunda documenta a evolução estrutural da fonte ao longo de cinco meses. Os resultados foram salvos em data-raw/reference/evidencias/, com eventos, data, status e indicação de impacto.

Para monitorar a fonte, usa-se vigiar_monitorar_esquema(), que carrega todos os locks JSON de um diretório, compara o esquema atual com cada lock histórico por vigiar_estabilidade_fonte() e consolida eventos, alertas e um resumo por lock. O status geral é estável quando não há eventos contra o lock mais recente, ressalva quando há apenas eventos não comprometedores e alerta_critico quando há evento que compromete extrações anteriores contra o lock mais recente.

Nesse diretório, data-raw/reference/schema_locks/, ficam os locks históricos; o script data-raw/reference/monitorar_esquema.R e o workflow agendado executam a checagem periodicamente, registram os resultados em CSV/JSON e falham quando um alerta crítico é detectado.

### 3.7. Reprodutibilidade

Testes de reprodutibilidade usaram vigiar_avaliar_reprodutibilidade(), com base em recomendações para metodologia reprodutível e gestão de dependências [2,4], que repetiu o processamento três vezes e comparou os checksums Secure Hash Algorithm 256 bits (SHA-256) dos resultados. O checksum foi calculado sobre uma representação JSON canônica dos dados, com 10 dígitos significativos, de modo que a mesma tabela produza o mesmo hash em execuções repetidas.

Foram verificadas também a integridade de snapshots (checksum armazenado contra checksum recomputado), a coerência entre snapshot e dados processados e a preservação de metadados de origem e de tabela.

Mudanças legítimas de conteúdo na fonte foram separadas de instabilidade do mecanismo de aquisição pela classificação de eventos.



A repetibilidade da aquisição online foi testada em múltiplas sessões novas por data-raw/reference/validar_online_ci.R, que baixa df_anual, df_mensal e pop em cada sessão, processa os dados e compara os checksums brutos e processados. Na etapa local foram usadas três sessões; no workflow semanal, o número de repetições é configurável (padrão cinco). O script também monitora o esquema contra os locks históricos, arquiva o lock da execução como artefato e registra versão do pacote, SHA-256 do protocolo, status do monitoramento e resultado da repetibilidade em JSON.

Definiu-se o status como reproduzível, reproduzivel_com_ressalvas ou nao_reproduzivel.

### 3.8. Aplicação em epidemiologia ambiental

Na aplicação descritiva, foram usados dados reais do painel para os 92 municípios do Rio de Janeiro, coletados por vigiar_baixar_rj() em 21/12/2026. Foram usadas as tabelas df_anual (PM2,5 anual, 2010 a 2025, 1.472 registros), df_mensal (dias mensais acima de limiares, 2010 a 2025, 17.664 registros), pop (população por grupo, 2010 a 2025, 4.416 registros) e df_muni (cadastro municipal, 92 registros). Para o estudo de caso inicial de indicadores de saúde, foi usada a tabela tb_muni para Campos dos Goytacazes, com 90 registros em cinco períodos entre 2011 e 2025.

Processaram-se os dados com process_pm25(), process_populacao_exposta(), process_indicadores_saude() e process_municipios(); em seguida, eles foram auditados por vigiar_auditar().

Calcularam-se estatísticas descritivas para os 92 municípios: média, mediana, mínimo, máximo e série anual de PM2,5. Também foram calculados o número de municípios acima da diretriz da OMS a cada ano e a média de dias acima dos limiares da OMS e do CONAMA por município. A população total e por macrorregião de saúde foi descrita para 2025. Para Campos dos Goytacazes, estimaram-se óbitos atribuíveis, taxa por 100 mil habitantes e proporção estimada, com intervalos de confiança (IC), no período mais recente. As figuras foram geradas com dados reais e estão disponíveis em figuras/.

Não foram ajustados modelos de associação nem testes de causalidade.

A comparação com a diretriz da Organização Mundial da Saúde (OMS) [17] e com o padrão do Conselho Nacional do Meio Ambiente (CONAMA) [20] foi descritiva e restrita aos indicadores do painel.

### 3.9. Validação externa contra medições de estações

Planejou-se a validação externa para distinguir a reprodutibilidade da extração do painel da validade das estimativas modeladas de PM2,5. Foram testadas fontes independentes. O serviço Global Hourly da NOAA/NCEI e o pacote worldmet 1.2.0 retornam variáveis meteorológicas e não disponibilizam PM2,5 [32]. A API v3 do OpenAQ exigiu chave de API (HTTP 401) e não foi utilizada [33]. O portal público AQMIS do Instituto Estadual do Ambiente do Rio de Janeiro (INEA) disponibiliza séries horárias de MP2,5 (µg/m³) por estação [31].

Usou-se a fonte INEA por ser pública, independente do VIGIAR e permitir acesso direto aos dados horários.

Foram acessados diretamente os endpoints do AQMIS pelo script data-raw/reference/validacao_externa_inea.R, sem usar funções de aquisição do pacote vigiar. O script identificou as estações automáticas com parâmetro MP2,5 e baixou as séries horárias de 2021 e 2022, preservando as respostas brutas com manifesto SHA-256. Para cada estação e ano, as médias diárias foram calculadas apenas em dias com pelo menos 18 horas válidas, e a média anual foi calculada como a média das médias diárias quando havia pelo menos 180 dias válidos no ano.

Mapearam-se as estações para o município pelo prefixo/nome da estação (Volta Redonda, Itaguaí, Rio de Janeiro, São João da Barra e Cantagalo), e a média municipal das estações foi comparada ao valor de referência independente de df_anual (banco ampliado, extração dupla). Foram calculados viés (estações menos VIGIAR), MAE, RMSE, erro máximo absoluto, CCC, correlação de Pearson e Spearman e limites de Bland-Altman.

Tal comparação não foi tratada como critério de concordância da extração do painel, pois os dois conjuntos diferem em suporte espacial (município versus estação) e natureza (estimativa modelada versus medição de superfície).

### 3.10. FAIR, ética, software e controle de qualidade

Este projeto adota licença MIT, código público, metadados em CITATION.cff e codemeta.json, dicionário de variáveis, manifesto de referências, evidências com SHA-256 e scripts reproduzíveis [1,3,13]. Os dados são públicos e agregados por município, sem identificação individual. O uso de inteligência artificial no desenvolvimento foi declarado em documentos/governanca/AI_USE_DECLARATION.md. O checklist FAIR está em documentos/FAIR.md. As figuras e tabelas da aplicação são reproduzíveis pelos scripts em data-raw/aplicacoes/rj/ e data-raw/aplicacoes/campos/.

As dependências diretas do pacote vigiar estão declaradas em DESCRIPTION: httr2, jsonlite, dplyr, tibble, rlang, cli, checkmate, openssl e tools. Essas bibliotecas cobrem requisições HTTP, JSON, manipulação de dados, estrutura de dados, programação, mensagens, validação de argumentos, SHA-256 e utilidades do R. Como dependências opcionais, testthat e withr apoiam os testes, knitr e rmarkdown apoiam a documentação, lifecycle registra o ciclo de vida da API e arrow permite exportação em Parquet.

Figuras também usam ggplot2 e viridisLite.

Conduziu-se a análise em R 4.6.1, com o pacote vigiar na versão 0.8.0. O relatório consolidado foi gerado por vigiar_validacao_completa(). A qualidade do software foi avaliada por testes automatizados offline, testes online separados, R CMD check, R CMD check --as-cran, lintr e cobertura com ratchet [2,4]. As correções aplicadas nesta etapa incluíram o cadastro de municípios, o filtro municipal no servidor, o parser de nulos do DSR, o mapeamento de colunas de dias e saúde e a auditoria de esquema com nomes padronizados.

## 4. Resultados

### 4.1. Desenvolvimento, validação e estabilidade da fonte

O pacote vigiar foi estruturado em sete camadas, da conexão anônima ao painel Power BI à exportação e aos relatórios de validação. A aquisição passou a aplicar filtro municipal no servidor para Campos dos Goytacazes (código 330100) e filtro de UF para os 92 municípios do Rio de Janeiro. O fluxo inclui decodificação DSR, validação de esquema, processamento, auditoria, banco de referência, concordância, monitoramento de estabilidade e reprodutibilidade. A Tabela 1 resume os resultados da validação online realizada em 21/12/2026.

**Tabela 1.** Validação online do pacote vigiar contra referência obtida por extração independente do painel VIGIAR (df_anual, 92 municípios, 2021 e 2022).

| Componente ou métrica | Resultado |
|---|---|
| Observações pareadas | 184 |
| Municípios representados | 92 (todos os municípios do RJ) |
| Pares apenas no pacote | 1.288 (outros anos do RJ) |
| Pares apenas no painel | 0 |
| Viés médio | 1,33 × 10⁻¹⁵ µg/m³ |
| MAE | 1,77 × 10⁻¹⁴ µg/m³ |
| RMSE | 2,39 × 10⁻¹⁴ µg/m³ |
| Erro máximo absoluto | 4,97 × 10⁻¹⁴ µg/m³ |
| Pares dentro de 0,1 µg/m³ | 184/184 (100%) |
| Pares dentro de 0,01 µg/m³ | 184/184 (100%) |
| Concordância exata binária | 12/184 (6,5%) |
| CCC de Lin | 1,000 |
| Bland-Altman 95% | -4,55 × 10⁻¹⁴ a 4,82 × 10⁻¹⁴ µg/m³ |
| IC95 bootstrap do viés | -2,15 × 10⁻¹⁵ a 4,76 × 10⁻¹⁵ µg/m³ |
| IC95 bootstrap do MAE | 1,54 × 10⁻¹⁴ a 2,00 × 10⁻¹⁴ µg/m³ |
| IC95 bootstrap do RMSE | 2,15 × 10⁻¹⁴ a 2,61 × 10⁻¹⁴ µg/m³ |
| Acordo nos limiares 5, 15 e 25 µg/m³ | 100% (IC95 97,95 a 100) nos três limiares |
| Kappa no limiar de 15 µg/m³ | 1,000 (IC95 1,000 a 1,000) |
| Kappa nos limiares de 5 e 25 µg/m³ | Não estimável (sem variabilidade) |
| Reprodutibilidade do processamento | 3/3 repetições com checksum idêntico |
| Repetibilidade da aquisição online | 3/3 sessões novas com checksums bruto e processado idênticos (1.472 linhas, 92 municípios) |
| Estabilidade da fonte no mesmo dia | Estável (0 evento) |
| Status do relatório consolidado | Aprovado |

Fonte: elaboração própria a partir da validação online do pacote (2026).

Houve igualdade binária exata em 12 dos 184 pares (6,5%), diferença compatível com a representação numérica de ponto flutuante. A diferença máxima absoluta foi 4,97 × 10⁻¹⁴ µg/m³, e todos os 184 pares ficaram dentro das tolerâncias predefinidas de 0,1 e 0,01 µg/m³; não houve divergências. Os intervalos de confiança bootstrap foram estreitos para viés, MAE, RMSE e CCC, como esperado para diferenças numéricas de ponto flutuante; o percentual dentro da tolerância também foi 100% (IC95 100 a 100).

No limiar de 15 µg/m³, 79 observações ficaram acima do limiar em ambos os conjuntos, com acordo de 100% (IC95 97,95 a 100) e kappa igual a 1,000 (IC95 1,000 a 1,000). Nos limiares de 5 e 25 µg/m³, todas as observações ficaram do mesmo lado, com acordo de 100% (IC95 97,95 a 100) e kappa não estimável. O pareamento recuperou 184 pares e deixou 1.288 registros do painel apenas no pacote, correspondentes aos demais anos do Rio de Janeiro fora da janela de validação, sem pares ausentes no painel.

Os componentes aprovados no relatório consolidado incluíram integridade estrutural (1.472 linhas, 7 colunas, 0 duplicadas), completude (0% de ausentes) e consistência geográfica (92/92 municípios do Rio de Janeiro, 1.472 registros com códigos IBGE válidos). A consistência temporal também foi aprovada (2010 a 2025, sem lacunas após a correção do filtro de UF no servidor). Também foram aprovados concordância, reprodutibilidade e estabilidade. O checksum SHA-256 dos dados processados foi registrado nos arquivos de evidência, o que permite verificar a integridade dos dados em reanálises.

As três sessões novas, independentes e sequenciais, recuperaram 1.472 linhas de 92 municípios com checksums brutos e processados idênticos entre si. O checksum SHA-256 processado foi dc936633dbc50f385dc2a5f1ca627250764f2ae7138e35d8bca6f5fa04ebe305 nas três sessões.

O banco de referência ampliado, além do recorte principal de 184 observações de df_anual (RJ, 2021 e 2022), foi gerado com dupla extração A/B e apresentou igualdade binária integral entre as duas extrações em todas as tabelas. Foram obtidas 1.472 observações de df_anual no RJ (2010 a 2025), 10.320 em São Paulo (645 municípios, 2010 a 2025), 4.416 de pop no RJ (2010 a 2025), 35.328 de df_dias no RJ (2010 a 2025; dois indicadores) e 7.740 de tb_muni no RJ. Nesse último caso, 540 registros com estimativa ausente por alerta de população inferior a 10 mil habitantes foram excluídos.

Foram validados todos os bancos; a dupla conferência foi concordante e os SHA-256 foram registrados em data-raw/reference/referencias_bancos.csv.

O protocolo congelado foi lido por vigiar_protocolo_concordancia() com versão 1.0.0 e SHA-256 36a6155186337ca55651ff8da2c72dc37b971d0b1585f231170c5bc2021c1dbd, sem avisos de consistência com o arquivo de tolerâncias. O monitoramento contra os dois locks históricos (19/07/2026 e 21/12/2026) classificou o esquema atual como estável em relação ao lock mais recente (0 evento) e recuperou os 65 eventos e 23 alertas já descritos na Tabela 2 em relação ao lock de julho.

Esse workflow de validação online agendada recuperou, em três sessões novas, 1.472 linhas de df_anual, 17.664 de df_mensal e 4.416 de pop, com checksums brutos e processados idênticos entre sessões para as três tabelas; o resumo foi salvo em data-raw/reference/validacao_online_ci/.

A avaliação de estabilidade da fonte está na Tabela 2.

**Tabela 2.** Eventos de estabilidade do painel VIGIAR entre o lock histórico de 19/07/2026 e a verificação de 21/12/2026.

| Categoria | Tipo de evento | N | Compromete extrações anteriores |
|---|---|---|---|
| Alteração estrutural | Tabela adicionada | 4 | Não |
| Alteração estrutural | Tabela removida | 4 | Sim |
| Alteração estrutural | Coluna adicionada | 38 | Não |
| Alteração estrutural | Coluna removida | 7 | Sim |
| Alteração estrutural | Tipo alterado | 11 | Sim |
| Mudança semântica | Possível renomeação | 1 | Sim |

Fonte: elaboração própria a partir de vigiar_estabilidade_fonte() (2026).

Entre as alterações, 4 tabelas foram adicionadas (tb_fracao_calc, df_indoor_legado, df_indoor_desfecho_legado e legenda_quartis_outdoor) e 4 foram removidas, incluindo df_dias_conama e tabelas de data do Power BI. Em df_dias, a coluna n_dias foi possivelmente renomeada para n_dias_oms. Esse evento foi classificado como mudança semântica e compromete extrações anteriores. A verificação do mesmo dia contra o lock criado em 21/12/2026 não detectou eventos, com 32 tabelas congeladas.

O relatório consolidado online foi salvo em data-raw/reference/validacao_online/; o histórico está em data-raw/reference/historico_comparacoes.csv e as evidências brutas e o manifesto Secure Hash Algorithm 256 bits (SHA-256) estão em data-raw/reference/evidencias/.

### 4.2. Aplicação descritiva nos municípios do Rio de Janeiro

Entre 2010 e 2025, a série anual de PM2,5 dos 92 municípios do Rio de Janeiro teve 1.472 observações. A média estadual variou de 11,74 µg/m³ em 2012 a 17,44 µg/m³ em 2024 e foi 13,16 µg/m³ em 2025. Em todos os anos, os 92 municípios apresentaram média anual acima do limiar de 5 µg/m³ adotado como referência no painel. Em 2025, a mediana municipal foi 11,04 µg/m³, o mínimo foi 6,59 µg/m³ em Arraial do Cabo e o máximo foi 22,03 µg/m³ em Queimados; 92 municípios ficaram acima de 5 µg/m³ e 53 acima de 10 µg/m³ (Figura 1). A distribuição espacial de 2025 está na Figura 2.

![Figura 1. Média anual de PM2,5 nos 92 municípios do Rio de Janeiro, 2010 a 2025. Fonte: painel VIGIAR, Ministério da Saúde (2026).](figuras/fig1_pm25_rj.png)

![Figura 2. Distribuição espacial do PM2,5 anual nos municípios do Rio de Janeiro, 2025. Fonte: painel VIGIAR, Ministério da Saúde (2026).](figuras/fig2_mapa_pm25_rj_2025.png)

Os registros mensais de dias críticos somaram 17.664 observações para os 92 municípios. A média de dias acima do limiar diário da OMS (15 µg/m³) por município foi 104,0 em 2010, 83,5 em 2012 e 152,4 em 2024, com 109,6 em 2025. Para o limiar diário do CONAMA (50 µg/m³), a média foi 33,3 em 2010, 23,7 em 2012, 64,8 em 2024 e 30,8 em 2025 (Figura 3).

![Figura 3. Média de dias acima de limiares por município do Rio de Janeiro, 2010 a 2025. Fonte: painel VIGIAR, Ministério da Saúde (2026).](figuras/fig3_dias_rj.png)

A população total do estado registrada no painel em 2025 foi 17.223.547 pessoas. As macrorregiões com maior população foram Metropolitana II (8.866.472), Metropolitana I (3.820.212) e Norte (1.152.150) (Figura 4).

![Figura 4. População por macrorregião de saúde do Rio de Janeiro, 2025. Fonte: painel VIGIAR, Ministério da Saúde (2026).](figuras/fig4_populacao_rj_2025.png)

Sobre a tabela tb_muni, foram retornados 90 registros para Campos dos Goytacazes, cobrindo 6 desfechos, 3 indicadores e 5 períodos entre 2011 e 2025. A Tabela 3 mostra as estimativas do período mais recente (2023 a 2025).

**Tabela 3.** Estimativas de indicadores de saúde atribuíveis à poluição do ar em Campos dos Goytacazes, 2023 a 2025.

| Desfecho | Óbitos atribuíveis (IC) | Óbitos por 100 mil habitantes (IC) | Proporção estimada (IC) |
|---|---|---|---|
| Infecção das Vias Aéreas Inferiores | 1 (0 a 1) | 0,7 (0,4 a 1,1) | 2,08 (1,18 a 3,31) |
| Doença Pulmonar Obstrutiva Crônica | 5 (4 a 7) | 0,5 (0,4 a 0,7) | 2,87 (1,99 a 3,82) |
| Câncer de Pulmão | 6 (4 a 8) | 0,6 (0,4 a 0,8) | 3,24 (2,25 a 4,33) |
| Doenças do Aparelho Respiratório | 57 (18 a 99) | 6,3 (2,0 a 10,9) | 2,68 (0,84 a 4,61) |
| Doenças do Aparelho Circulatório | 97 (80 a 121) | 10,7 (8,8 a 13,3) | 2,93 (2,43 a 3,67) |
| Mortalidade Geral | 246 (186 a 275) | 27,1 (20,6 a 30,3) | 2,17 (1,65 a 2,43) |

Fonte: painel VIGIAR, Ministério da Saúde (2026).

### 4.3. Validação externa com estações do INEA

Pela extração externa do INEA AQMIS, foram recuperadas 21 observações estação-ano de 12 estações em cinco municípios, após o critério de pelo menos 180 dias válidos por ano. A agregação por município e ano resultou em 10 pares comparáveis com o valor de referência do painel VIGIAR (Tabela 4). Na maioria dos pares, a estimativa municipal do VIGIAR foi superior à média das estações; o viés médio (estações menos VIGIAR) foi -5,46 µg/m³, o MAE foi 6,88 µg/m³ e o RMSE foi 7,48 µg/m³, com erro máximo absoluto de 10,37 µg/m³.

O CCC foi 0,278. As correlações de Pearson e Spearman foram 0,455 e 0,370, e os limites de Bland-Altman de 95% foram -16,03 a 5,12 µg/m³. A fonte NOAA/NCEI/Global Hourly e o pacote worldmet foram testados e não continham PM2,5; a API OpenAQ v3 retornou HTTP 401 sem chave de API. Os registros das fontes avaliadas e as evidências externas com SHA-256 estão em data-raw/reference/evidencias_externas/.

**Tabela 4.** Comparação externa entre médias anuais de PM2,5 do painel VIGIAR e médias anuais agregadas de estações INEA (2021 e 2022).

| Métrica | Resultado |
|---|---|
| Pares município-ano | 10 |
| Municípios representados | 5 |
| Estações INEA | 12 |
| Observações estação-ano | 21 |
| Viés médio (estações menos VIGIAR) | -5,46 µg/m³ |
| MAE | 6,88 µg/m³ |
| RMSE | 7,48 µg/m³ |
| Erro máximo absoluto | 10,37 µg/m³ |
| CCC de Lin | 0,278 |
| Correlação de Pearson (descritiva) | 0,455 |
| Correlação de Spearman (descritiva) | 0,370 |
| Bland-Altman 95% | -16,03 a 5,12 µg/m³ |

Fonte: elaboração própria a partir do INEA AQMIS (2026) e do banco de referência VIGIAR.

## 5. Discussão

Com o pacote vigiar, a aquisição dos dados do VIGIAR tornou-se verificável. A concordância observada para df_anual foi compatível com a precisão numérica do painel. Os 184 pares recuperados reproduziram os valores da referência obtida por extração independente dentro da tolerância predefinida de 0,1 µg/m³ (e também de 0,01 µg/m³), com diferença máxima inferior a 5 × 10⁻¹⁴ µg/m³.

Igualdade binária exata ocorreu em apenas 6,5% dos pares porque diferenças de ponto flutuante não são interpretativamente relevantes; por isso, o critério primário foi baseado em tolerância definida a priori, em linha com recomendações para estudos de concordância [5,26]. O CCC de Lin [27] e os limites de Bland-Altman [5,26] foram consistentes com essa conclusão, e a análise de sensibilidade mostrou 100% de concordância em todas as tolerâncias testadas.

Usar referência com cliente e parser próprios, de dupla extração independente e de bootstrap reduz o risco de circularidade e quantifica a instabilidade numérica [29], embora a fonte primária seja a mesma do pacote e a referência não constitua padrão-ouro externo.

Em relação à literatura de software científico em saúde, os resultados são metodologicamente comparáveis aos de iniciativas brasileiras que automatizam o acesso a sistemas de informação. O microdatasus [21,22], o Rtabnetsp [11] e o PaNasc [12] demonstram ganhos de automação, documentação e rastreabilidade, com validação centrada na obtenção e no processamento dos registros. Estudos de governança e infraestrutura de dados, como PCDaS [16] e a estratégia do CIDACS [15], ampliam a discussão para escalabilidade, metadados e uso secundário.

Metodologicamente, a comparabilidade com esses trabalhos é limitada: eles não disponibilizam, para os mesmos indicadores, métricas de concordância contra o painel original com tolerância predefinida, CCC, limites de Bland-Altman e bootstrap, de modo que a comparação numérica direta não é possível.

Como contribuição, o vigiar acrescenta um protocolo explícito de concordância, derivado das recomendações de Gerke [5], Bland e Altman [26] e Lin [27]. Também inclui registro versionado de evidências e checagem de integridade alinhadas aos princípios FAIR para software de pesquisa [1,2,4] e à literatura sobre metadados em pesquisa computacional reproduzível [3,13].

O painel VIGIAR mostrou-se dinâmico. Entre julho e dezembro de 2026, foram detectados 65 eventos, incluindo tabelas e colunas adicionadas ou removidas, mudanças de tipo e a possível renomeação de n_dias para n_dias_oms em df_dias. Desses, 23 eventos (4 tabelas removidas, 7 colunas removidas, 11 tipos alterados e 1 possível renomeação) foram classificados como potencialmente comprometedores de extrações anteriores.

Não foi identificado outro estudo com o mesmo monitoramento longitudinal para o VIGIAR. O resultado é coerente com a literatura sobre metadados e reprodutibilidade computacional [2,3,4], que destaca a necessidade de congelar esquemas e registrar versões da fonte. A comparação entre o mesmo dia e o lock de 21/12/2026 não detectou eventos. A repetibilidade da aquisição online em três sessões novas, com checksums idênticos, fortalece a evidência de que a variação observada ao longo de cinco meses reflete mudanças da fonte, e não instabilidade do mecanismo de aquisição.

Essa separação entre mudança legítima da fonte e falha de aquisição dialoga com as discussões de governança de dados em saúde [1,13,15,16] e com a necessidade de auditoria contínua em vigilância [9,10,23].

A média estadual de PM2,5 entre os 92 municípios do Rio de Janeiro variou de 11,74 µg/m³ em 2012 a 17,44 µg/m³ em 2024, e todos os municípios ficaram acima do limiar anual de 5 µg/m³ da OMS [17] em todos os anos.

Os valores são descritivos e não são diretamente comparáveis aos de estudos brasileiros que avaliaram associação entre exposição e desfechos de saúde. Oliveira *et al.* [6] construíram indicador de exposição na Amazônia. Ye *et al.* [7] estimaram a carga de mortalidade atribuível a PM2,5 de queimadas. Réquia *et al.* [8] avaliaram modificação de efeito de PM2,5 e O3 em internações por causas cardiorrespiratórias. Silva *et al.* [14] estudaram adenocarcinoma pulmonar em São Paulo.

Tais estudos diferem no desenho (séries temporais, estudos de caso-cruzado ou ecológicos), na fonte e na resolução dos dados de exposição (modelagem, satélite ou estações) e nas métricas de desfecho. Portanto, a comparação indica coerência contextual de níveis elevados de PM2,5 e relevância sanitária, sem equivalência numérica ou validação cruzada. O mesmo se aplica ao uso de sensores de baixo custo [10] e às discussões sobre o programa VIGIAR [9] e os padrões da OMS [17] e do CONAMA [20], que fornecem referências normativas e metodológicas, não valores comparáveis aos do painel.

Indicadores de dias acima de limiares e as estimativas de saúde em Campos dos Goytacazes também são estimativas modeladas do painel, com intervalos de incerteza. Eles não devem ser interpretados como medições diretas de estações nem como efeitos causais individuais, em contraste com desenhos de associação da literatura [7,8,14].

Não foi feita comparação empírica com o AlertAr Saúde nesta etapa, pois ela não seria metodologicamente adequada como teste de concordância. O AlertAr tem natureza temporal mais fina, com componente de monitoramento e previsão, e granularidade e cobertura possivelmente distintas das tabelas anuais e mensais do VIGIAR; suas estimativas podem combinar observação, modelagem e previsão.

A comparação direta entre os dois sistemas exigiria quatro requisitos. Primeiro, harmonização documentada de chaves geográficas (código IBGE), período, fuso horário e agregação (diária para mensal/anual). Segundo, dicionário de correspondência de poluentes, unidades, limiares e definições de indicador. Terceiro, separação explícita entre valores observados, estimados e previstos. Quarto, banco de referência e avaliação de concordância próprios para cada fonte, sem tratar o VIGIAR como padrão-ouro do AlertAr.

Sem esses requisitos, uma comparação poderia misturar constructos distintos e produzir conclusões espúrias.

A integração com o AlertAr é uma extensão futura plausível (como módulo separado de harmonização e análise multi-fonte), condicionada à disponibilidade de exportação estável, documentação e protocolo de validação [5,13].

Na comparação externa, as médias anuais do VIGIAR foram, em média, 5,46 µg/m³ superiores às médias das estações nos 10 pares município-ano analisados, com limites de concordância amplos e CCC de 0,278. Esse resultado não contradiz a concordância de extração de 100% com o painel: o pacote reproduz o que o painel exibe. O valor exibido é uma estimativa modelada municipal, enquanto as estações medem concentrações locais em pontos específicos.

A diferença é compatível com a literatura que discute a distinção entre estimativas modeladas, medições de referência e sensores de baixo custo [10,17,31], e reforça que a validação de extração não deve ser confundida com validação da estimativa ambiental. A comparação é limitada a cinco municípios e 12 estações, com rede não probabilística e suporte espacial distinto; ainda assim, ela fornece uma referência externa independente e mostra que os valores do painel devem ser interpretados com cautela em análises de exposição.

Há limitações importantes. A validação de concordância principal cobriu 184 observações de df_anual nos 92 municípios do Rio de Janeiro em 2021 e 2022; o banco ampliado cobre outras tabelas, anos e São Paulo. A concordância ainda não foi calculada para todas essas combinações. A referência foi obtida por implementação independente do cliente e do parser, porém na mesma fonte pública do painel; por isso, não substitui validação contra uma fonte externa de ouro.

No INEA, a validação externa cobriu 12 estações em cinco municípios e 10 pares município-ano, com rede não probabilística e diferença de suporte espacial; NOAA/NCEI e worldmet não forneceram PM2,5 e o OpenAQ v3 exigiu chave de API. A repetibilidade da aquisição online foi avaliada em três sessões no mesmo dia e em três tabelas; o workflow semanal foi implementado. Ainda não há série temporal longa acumulada. A estabilidade histórica comparou dois locks e pode não capturar mudanças intermediárias.

O bootstrap percentil com métricas discretas e a proximidade de zero podem produzir intervalos degenerados, como observado para CCC e percentual dentro da tolerância; além disso, o kappa não é estimável quando não há variabilidade nos limiares de 5 e 25 µg/m³. Mesmo com esses avanços, o endpoint do Power BI não é uma API contratual e pode mudar sem aviso. As concentrações de PM2,5 são estimativas modeladas. Os dados são agregados por município. A aplicação é ecológica e descritiva, sem inferência causal. Os indicadores de saúde são estimativas com intervalos de incerteza.

Recomenda-se manter o protocolo congelado e o registro de evidências com SHA-256. Recomenda-se também preservar a validação online e o monitoramento de esquema no workflow agendado, ampliar a validação externa para outras redes de estações e outros estados e calcular a concordância dos bancos ampliados (df_dias, pop, tb_muni, outros anos e SP) com o mesmo protocolo. Também se recomenda ampliar os testes offline de bootstrap, kappa e determinismo e publicar a versão 0.8.0 com tarball, checksums e ambiente reprodutível [2,4]. O DOI será solicitado após a submissão do manuscrito e não foi atribuído nesta etapa.

Para a pesquisa e a gestão, as implicações incluem a adoção de tolerâncias explícitas, o arquivamento de evidências, a distinção entre reprodutibilidade do painel e validade das estimativas modeladas e o monitoramento contínuo do esquema em rotinas de vigilância.

## 6. Disponibilidade de código, dados e materiais

Todo o código está disponível em https://github.com/santosry/vigiar, com licença MIT, versão 0.8.0 registrada em DESCRIPTION, CITATION.cff, codemeta.json e inst/CITATION. A documentação inclui README, dicionário de variáveis, vinhetas, e-book, testes automatizados, checklist FAIR (documentos/FAIR.md) e declaração de uso de inteligência artificial (documentos/governanca/AI_USE_DECLARATION.md). O banco de referência, as evidências com hash SHA-256, o histórico de comparações, o protocolo congelado e os scripts de coleta estão em data-raw/reference/ e inst/extdata/protocolo_concordancia.json.

Esses arquivos da validação externa estão em data-raw/reference/evidencias_externas/. Os locks históricos de esquema estão em data-raw/reference/schema_locks/. A aplicação nos 92 municípios do Rio de Janeiro está em data-raw/aplicacoes/rj/. O estudo de caso de indicadores de saúde em Campos dos Goytacazes está em data-raw/aplicacoes/campos/. As figuras estão em figuras/. As notas de release, o tarball com SHA-256 e o ambiente reprodutível estão em documentos/release/ e dist/. O DOI será solicitado após a submissão do manuscrito e não foi atribuído nesta etapa.

## 7. Referências

1. Barker M, Chue Hong NP, Katz DS, Lamprecht AL, Martinez-Ortiz C, Psomopoulos F, *et al.* Introducing the FAIR Principles for research software. Scientific Data. 2022;9(1):622. doi:10.1038/s41597-022-01710-x.
2. Vuorre M, Crump MJC. Sharing and organizing research products as R packages. Behavior Research Methods. 2020;53(2):792-802. doi:10.3758/s13428-020-01436-x.
3. Leipzig J, Nüst D, Hoyt CT, Ram K, Greenberg J. The role of metadata in reproducible computational research. Patterns. 2021;2(9):100322. doi:10.1016/j.patter.2021.100322.
4. Chan CH, Schoch D. rang: Reconstructing reproducible R computational environments. PLoS ONE. 2023;18(6):e0286761. doi:10.1371/journal.pone.0286761.
5. Gerke O. Reporting Standards for a Bland-Altman Agreement Analysis: A Review of Methodological Reviews. Diagnostics. 2020;10(5):334. doi:10.3390/diagnostics10050334.
6. Oliveira IC, Oliveira BFA, Silveira IH, Machado LMG, Villardi JWR, Ignotti E. Air pollution from forest burning as environmental risk for millions of inhabitants of the Brazilian Amazon: an exposure indicator for human health. Cadernos de Saúde Pública. 2023;39(6):e00131422. doi:10.1590/0102-311xen131422.
7. Ye T, Xu R, Yue X, Chen G, Yu P, Coêlho MSZS, Saldiva PHN, Abramson MJ, Guo Y, Li S. Short-term exposure to wildfire-related PM2.5 increases mortality risks and burdens in Brazil. Nature Communications. 2022;13(1):7651. doi:10.1038/s41467-022-35326-x.
8. Réquia WJ Jr, Amini H, Saldiva PHN. Modifying effects of PM2.5 and O3 on heat-related cardiorespiratory hospitalizations in Brazil. Scientific Reports. 2025;15(1):35503. doi:10.1038/s41598-025-19542-1.
9. Pina CSGA, Silva EL, Villardi JWR, Hacon SS, Ignotti E. Recortes teóricos sobre o programa VIGIAR no Brasil e sua inclusão no campo da vigilância em saúde em um século de história. Revista Contemporânea. 2024;4(3):e2783. doi:10.56083/rcv4n3-012.
10. Connerton P, Nogueira T, Kumar P, Ribeiro H. Use of Low-Cost Sensors for Environmental Health Surveillance: Wildfire-Related Particulate Matter Detection in Brasília, Brazil. Atmosphere. 2023;14(12):1796. doi:10.3390/atmos14121796.
11. Morais JHA, Konstantyner TCRO, Fazenda AL, Sala A, Martins CB. Rtabnetsp: pacote R para extração de indicadores de saúde do estado de São Paulo. Epidemiologia e Serviços de Saúde. 2021;30(1):e2020576. doi:10.1590/s1679-4974202100020.
12. Nascimento LAS, Batista FGB, Silva ABR. PaNasc: Uma solução computacional para extração e análise de dados do SINASC. Anais Estendidos do Simpósio Brasileiro de Computação Aplicada à Saúde (SBCAS). 2025:73-78. doi:10.5753/sbcas_estendido.2025.7263.
13. Guillot P, Bøgsted M, Vesteghem C. FAIR sharing of health data: a systematic review of applicable solutions. Health and Technology. 2023;13(6):869-882. doi:10.1007/s12553-023-00789-5.
14. Silva SB, Larssen HG, Colli LM. Biomass burning, PM2.5 peaks, and trends in lung adenocarcinoma diagnoses: an ecological study in São Paulo State, Brazil. BJC Reports. 2026;4(1):34. doi:10.1038/s44276-026-00235-9.
15. Almeida B, Ramos P, Carreiro R, Faria J, Pita R, Barreto M. From CIDACS Experience to a National Data Strategy for Population Health Sciences and Public Health Purposes: A Brazilian Case. International Journal for Population Data Science. 2026;11(5):3580. doi:10.23889/ijpds.v11i5.3580.
16. Pedroso M, Salles RP, Saldanha RF, Kreischer V, Souto G, Paixão B, *et al.* Data Science Platform Applied to Health in Contribution to the Brazilian Unified Health System. CEUR Workshop Proceedings. 2023;3462. Disponível em: https://ceur-ws.org/Vol-3462/DEco2.pdf.
17. World Health Organization. WHO global air quality guidelines: particulate matter (PM2.5 and PM10), ozone, nitrogen dioxide, sulfur dioxide and carbon monoxide. Geneva: World Health Organization; 2021. Disponível em: https://www.who.int/publications/i/item/9789240034228.
18. Brasil. Ministério da Saúde. Secretaria de Vigilância em Saúde e Ambiente. VIGIAR: Vigilância em Saúde Ambiental, painel público. Brasília: Ministério da Saúde; 2026. Disponível em: https://app.powerbi.com/view?r=eyJrIjoiNmRhODQwNzItNThlOS00ZmQ4LWJjZmItZDYxOTNhOTRmYmFhIiwidCI6IjlhNTU0YWQzLWI1MmItNDg2Mi1hMzZmLTg0ZDg5MWU1YzcwNSJ9. Acesso em: 21 dez. 2026.
19. Instituto Brasileiro de Geografia e Estatística. API de localidades: municípios do estado do Rio de Janeiro. Rio de Janeiro: IBGE; 2022. Disponível em: https://servicodados.ibge.gov.br/api/v1/localidades/estados/RJ/municípios. Acesso em: 21 dez. 2026.
20. Conselho Nacional do Meio Ambiente. Resolução CONAMA nº 491, de 19 de novembro de 2018. Dispõe sobre padrões de qualidade do ar. Brasília: CONAMA; 2018. Disponível em: https://conama.mma.gov.br/?option=com_sisconama&task=arquivo.download&id=766. Acesso em: 21 dez. 2026.
21. Saldanha RF, Bastos RR, Barcellos C. Microdatasus: pacote para download e pré-processamento de microdados do Departamento de Informática do SUS (DATASUS). Cadernos de Saúde Pública. 2019;35(9):e00032419. doi:10.1590/0102-311x00032419.
22. Paiva NS, Meijinhos LS, Brochini MM. Microdatasus: uma ferramenta poderosa para a extração, carga e transformação de dados de saúde custodiados pelo Departamento de Informática do SUS. Cadernos de Saúde Pública. 2022;38(8):e00096622. doi:10.1590/0102-311xpt096622.
23. Araújo DS, Carioca AAF, Dantas CMRC, Freire VS. Data quality of health information systems in Brazil: an integrative review. In: Health of Tomorrow: Innovations and Academic Research. Seven Editora; 2024. doi:10.56238/sevened2023.007-061.

24. Lipovetsky S. Canonical Concordance Correlation Analysis. Mathematics. 2022;11(1):99. doi:10.3390/math11010099.
25. Vach W, Gerke O. Gwet's AC1 is not a substitute for Cohen's kappa: A comparison of basic properties. MethodsX. 2023;10:102212. doi:10.1016/j.mex.2023.102212.
26. Bland JM, Altman DG. Statistical methods for assessing agreement between two methods of clinical measurement. Lancet. 1986;1(8476):307-310.
27. Lin LIK. A concordance correlation coefficient to evaluate reproducibility. Biometrics. 1989;45(1):255-268.
28. Cohen J. A coefficient of agreement for nominal scales. Educational and Psychological Measurement. 1960;20(1):37-46. doi:10.1177/001316446002000104.
29. Efron B, Tibshirani RJ. An Introduction to the Bootstrap. New York: Chapman & Hall; 1993.
30. Wilson EB. Probable inference, the law of succession, and statistical inference. Journal of the American Statistical Association. 1927;22(158):209-212. doi:10.1080/01621459.1927.10502953.
31. Instituto Estadual do Ambiente (INEA). Sistema Integrado de Gestão de Qualidade do Ar (SIGQAR): dados tabulares do monitoramento (AQMIS). Rio de Janeiro: INEA; 2026. Disponível em: https://qualidadedoar.inea.rj.gov.br/INEAPublico/AMSTabularData. Acesso em: 21 dez. 2026.
32. National Oceanic and Atmospheric Administration. National Centers for Environmental Information. Global Hourly - Integrated Surface Database. Asheville: NOAA/NCEI; 2026. Disponível em: https://www.ncei.noaa.gov/data/global-hourly/. Acesso em: 21 dez. 2026.
33. OpenAQ. OpenAQ API v3: global air quality data platform. 2026. Disponível em: https://api.openaq.org/v3/. Acesso em: 21 dez. 2026.
