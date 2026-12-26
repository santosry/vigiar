# Auditoria do estado do pacote vigiar (antes das modificações desta etapa)

Matriz construída a partir da inspeção de `R/`, `tests/`, `data/`, `data-raw/`,
`vignettes/`, workflows de `.github/workflows/`, `DESCRIPTION`, `NAMESPACE`,
`README.md`, `NEWS.md`, documentação roxygen2 e e-book.

| Funcionalidade | Implementada | Testada | Limitação | Melhoria necessária |
|---|---|---|---|---|
| Conexão anônima ao Power BI | Sim (`vigiar_conectar`, handshake compartilhado com `vigiar_client`) | Sim (mock offline + teste de contrato online separado) | Endpoint não contratual; sem classificação de indisponibilidade vs falha | Classificar eventos de fonte (`vigiar_estabilidade_fonte`) |
| Listagem de tabelas e esquema | Sim (`vigiar_tabelas`, `vigiar_esquema`) | Sim | Depende de sessão ativa | Manter |
| Download de tabelas e filtro RJ | Sim (`vigiar_baixar`, `vigiar_baixar_rj`, cache) | Sim (mocks offline) | Limite ~30K linhas da API; aviso de truncamento | Manter e documentar |
| Parser DSR do Power BI | Sim (`R/parse.R`) | Sim (offline) | Formato reverso sem especificação oficial | Manter e testar regressões |
| Padronização e processamento | Sim (`process_*`) | Sim | Cobertura dependente das colunas da fonte | Manter |
| Validação intrínseca | Sim (`vigiar_validar_*`, `vigiar_checar_dados`) | Sim | Sem relatório consolidado único | `vigiar_validacao_completa()` |
| Auditoria e compliance | Sim (`vigiar_auditar`, `vigiar_compliance_check`) | Sim | Status binário PASS/FAIL; sem distinção de componente não avaliado | Relatório com Aprovado/ressalvas/Reprovado/Não avaliado |
| Diagnóstico de séries | Sim (`vigiar_diagnosticar_serie`, checks) | Sim | Severidade não integrada à concordância | Integrar ao relatório consolidado |
| Schema lock | Sim (`vigiar_esquema_lock`, `vigiar_esquema_verificar`) | Sim | Detectava tabelas/colunas, mas não mudança de tipo | Detecção de tipo adicionada; classificação de estabilidade adicionada |
| Dicionário de variáveis | Sim (`vigiar_dicionario`, auditoria de cobertura) | Sim | — | Manter |
| Snapshots e checksums | Sim (`vigiar_snapshot`, `vigiar_verificar_snapshot`, `vigiar_checksum`) | Sim | Sem avaliação consolidada de repetibilidade | `vigiar_avaliar_reprodutibilidade()` |
| Reprodutibilidade de processamento | Parcial (checksums e snapshots) | Sim | Não repetia processamento para verificar determinismo | Função de repetibilidade adicionada |
| Concordância com o painel original | Parcial (adicionada nesta etapa) | Sim | Sem suporte a categóricos/erro relativo/sensibilidade | Ampliada nesta etapa |
| Banco de referência independente | Não existia | Não | Risco de usar o próprio pacote como padrão-ouro | `R/referencia.R` + `data-raw/reference/` + fixturas documentadas |
| Dupla conferência independente | Não existia | Não | Sem controle de erro de leitura manual | `vigiar_referencia_conferir()` |
| Histórico de comparações | Não existia | Não | Sem trilha de auditoria temporal | `vigiar_registrar_historico()` |
| Monitoramento de estabilidade da fonte | Parcial (`vigiar_status`) | Sim | Sem classificação de eventos nem impacto em extrações anteriores | `vigiar_estabilidade_fonte()` |
| Relatório consolidado de validação | Não existia | Não | Sem visão integrada nem exportação | `vigiar_validacao_completa()` (HTML/CSV/JSON) |
| Aplicação em epidemiologia ambiental | Exemplos no e-book, sem vinheta própria | Parcial | Sem fluxo reprodutível documentado | Vinheta `aplicacao-epidemiologia-ambiental.Rmd` |
| Documentação para publicação | Parcial | — | Sem vinheta metodológica em inglês | `validation-and-agreement.Rmd` + `artigo/metodos_validacao_vigiar.md` |
| Testes automatizados | Sim (testthat, offline e online separados) | Sim | Novos módulos precisam de testes próprios | Testes adicionados para referência, estabilidade, reprodutibilidade e validação |
| CI (R CMD check, lint, cobertura, pkgdown, versão) | Sim | Sim | Pandoc ausente no ambiente local impede build local de vinhetas | Executar check localmente e reportar limitação; CI tem pandoc |
| Integração futura com AlertAr Saúde | Não implementada (correto) | Não | Necessita análise de compatibilidade | Documento `analise_integracao_alertar.md` |
