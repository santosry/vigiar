# Fixtures de validação

Este diretório pode conter exportações simuladas ou sintéticas usadas
exclusivamente em testes unitários offline. Elas **não** substituem o banco
de referência real em `data-raw/reference/`: valores de referência reais devem
ser coletados independentemente no painel VIGIAR, com evidência documental.

Atualmente os testes de concordância/referência constroem dados sintéticos em
memória; nenhuma fixture é tratada como padrão-ouro do painel.
