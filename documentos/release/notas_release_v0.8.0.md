# vigiar 0.8.0 — notas de release

**Data:** 21/12/2026  
**DOI:** pendente de submissão do manuscrito (não atribuído nesta etapa).

## Principais mudanças

- Protocolo de concordância congelado (`vigiar_protocolo_concordancia()`), com
  versão, tolerâncias, chaves, bootstrap, semente, regras de exclusão e status.
- Banco de referência independente ampliado, com dupla extração A/B e dupla
  conferência:
  - `df_anual` RJ (2010–2025; 1.472 observações);
  - `df_anual` SP (2010–2025; 10.320 observações);
  - `pop` RJ (2010–2025; 4.416 observações);
  - `df_dias` RJ (2010–2025; 35.328 observações para dois indicadores);
  - `tb_muni` RJ (todos os períodos; 7.740 observações; 540 sem estimativa
    excluídas sem imputação).
- Validação externa contra estações INEA AQMIS (MP2,5 horário), com evidências
  e manifesto SHA-256; NOAA/NCEI e OpenAQ testados e registrados como não
  adequados (NOAA sem PM2,5; OpenAQ sem chave de API).
- Monitoramento de esquema contra locks históricos
  (`vigiar_monitorar_esquema()`) e workflow agendado de validação online
  (`.github/workflows/validacao-online.yaml`).
- Repetibilidade online avaliada em múltiplas sessões e múltiplas tabelas.
- Intervalos bootstrap e de Wilson na avaliação de concordância.

## Evidências

- `data-raw/reference/evidencias/`
- `data-raw/reference/evidencias_externas/`
- `data-raw/reference/schema_locks/`
- `data-raw/reference/referencias_bancos.csv`
- `documentos/release/ambi
