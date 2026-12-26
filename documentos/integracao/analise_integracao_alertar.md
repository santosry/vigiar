# Análise de expansão futura: integração com o AlertAr Saúde

Documento de avaliação conceitual (sem implementação nesta etapa, conforme o
Eixo 9). O objetivo é registrar compatibilidades, diferenças metodológicas e
requisitos antes de qualquer integração.

## 1. Compatibilidade temporal

- **VIGIAR/vigiar:** dados agregados por município e por ano/mês, com
  disponibilidade dependente da atualização do painel.
- **AlertAr Saúde:** sistema de monitoramento e previsão da qualidade do ar;
  a granularidade temporal (previsão, tempo real ou diária) tende a ser mais
  fina que a do VIGIAR.
- **Requisito:** alinhamento explícito de datas, fuso horário, janela de
  agregação (diária → mensal/anual) e distinção entre observado, estimado e
  previsto. Não agregar previsões como se fossem observações.

## 2. Compatibilidade geográfica

- **VIGIAR/vigiar:** código IBGE de município e macrorregiões de saúde do RJ.
- **AlertAr Saúde:** cobertura municipal brasileira; verificar se usa o mesmo
  código IBGE de 7 dígitos e se há municípios com geometria/estação distinta.
- **Requisito:** chave comum `cod_municipio` (IBGE), tabela de correspondência
  explícita e documentação de eventuais diferenças de limite territorial ou
  cobertura.

## 3. Compatibilidade de indicadores

- **VIGIAR:** PM2,5 modelado por município/ano ou mês, dias acima de limiares,
  população exposta, indicadores de saúde, exposição indoor.
- **AlertAr Saúde:** qualidade do ar e previsão; verificar poluentes
  disponíveis, unidades, limiares e definições de indicador.
- **Requisito:** dicionário de correspondência de indicadores, unidades e
  limiares; não assumir equivalência sem validação documentada.

## 4. Diferenças metodológicas

- **Origem do dado:** VIGIAR usa estimativas modeladas/agregadas; AlertAr pode
  combinar monitoramento, modelagem e previsão. São metodologias distintas.
- **Natureza temporal:** valores observados versus previsões não são
  intercambiáveis.
- **Agregação:** diferentes escalas espaciais e temporais exigem
  harmonização documentada.
- **Validação:** cada fonte deve ter seu próprio banco de referência e
  avaliação de concordância; não usar uma fonte como padrão-ouro da outra sem
  justificativa.

## 5. Possibilidades de integração

1. **Camada de harmonização separada:** funções futuras de leitura/normalização
   do AlertAr em módulo próprio, sem alterar as funções públicas existentes do
   `vigiar`.
2. **Chave comum por município e período:** após harmonização, permitir análises
   conjuntas explicitamente rotuladas como multi-fonte.
3. **Séries históricas de poluentes:** construir séries documentando a fonte de
   cada observação e o método de agregação.
4. **Validação independente:** manter o banco de referência do VIGIAR separado
   do banco do AlertAr.

## 6. Riscos e cuidados

- Não misturar fontes com metodologias distintas sem documentação.
- Não introduzir dependências externas ou chamadas de rede nesta etapa.
- Não declarar concordância entre fontes apenas por correlação; usar as mesmas
  métricas de concordância e tolerâncias pré-especificadas.
- Registrar versão, data de consulta e evidência de cada fonte.

## 7. Encaminhamento sugerido

Discutir com o Observatório de Clima e Saúde/Fiocruz a disponibilidade de
exportações oficiais do AlertAr Saúde, o dicionário de variáveis e a
compatibilidade temporal/geográfica antes de qualquer implementação.

## 8. Decisão para esta etapa

A comparação empírica com o AlertAr Saúde não deve ser realizada agora. Os
motivos são: (i) os dois sistemas têm constructos e granularidades distintas
(estimativas anuais/mensais modeladas no VIGIAR versus monitoramento e previsão
em escala mais fina no AlertAr); (ii) não há, nesta etapa, exportação estável e
documentada com dicionário de variáveis e chaves compatíveis; (iii) tratar o
VIGIAR como padrão-ouro do AlertAr ou vice-versa seria metodologicamente
incorreto; e (iv) a comparação exigiria protocolo próprio, tolerâncias
predefinidas, banco de referência separado por fonte e harmonização explícita
de tempo, espaço e indicadores.

Pré-requisitos para uma comparação futura:

1. documento de correspondência de indicadores, unidades e limiares;
2. acesso a exportação oficial ou endpoint documentado do AlertAr;
3. definição de janela temporal comum e regra de agregação (observado,
   estimado e previsto separados);
4. chave municipal IBGE validada em ambas as fontes;
5. banco de referência e avaliação de concordância independentes por fonte,
   usando as mesmas métricas e tolerâncias do `vigiar_concordancia()`;
6. análise multi-fonte rotulada como tal, sem inferência causal.
