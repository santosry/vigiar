# Fontes de dados e scripts de preparo

- `reference/`: coleta independente de referência do painel VIGIAR (bancos
  ampliados), evidências, dicionário, modelo, tolerâncias, protocolo, locks
  históricos de esquema, validação online e validação externa com o INEA.
- `aplicacoes/campos/`: aplicação descritiva em Campos dos Goytacazes com
  dados reais do painel, figuras e tabelas.
- `aplicacoes/rj/`: aplicação descritiva nos 92 municípios do Rio de Janeiro
  com dados reais do painel, figuras e tabelas.
- `dictionary.R`: geração do dicionário de variáveis.
- `generate_samples.R` e `pm25_rj_sample.R`: dado sintético de exemplo.

Nenhum valor de referência é derivado do próprio pacote. As evidências brutas
da coleta ficam em `reference/evidencias/` e as evidências externas em
`reference/evidencias_externas/`, com manifestos SHA-256.
