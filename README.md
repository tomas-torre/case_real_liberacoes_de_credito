# Case de Liberações de Crédito Real - SQL

## Introdução
Este projeto apresenta um **case real** que foi desenvolvido para tratar a base de liberações de crédito, com o objetivo de **ajustar os valores das taxas de juros à realidade antes de iniciar análises**.  
O trabalho combina **conceitos de SQL**, como **CTEs, joins e funções de manipulação de strings**, com **otimização de consultas** para bancos PostgreSQL.  

Além disso, foram aplicados **conceitos e fórmulas de matemática financeira**, incluindo o **uso de taxa de equivalência** para transformar e corrigir taxas de juros conforme a periodicidade da operação (anual → mensal, ou manutenção da taxa mensal).  
O resultado garante que os cálculos de juros estejam coerentes com o comportamento real das operações, permitindo análises precisas e confiáveis.

- **Obs:** A primeira versão do código foi construída num banco de dados MySQL em que não era possível realizar CTEs (12/2024), mas agora otimizei para um banco Postgres que pode (09/2025).
---

## Versões do Código

### Versão 2 - Com CTE (Otimizadas) - 29/09/2025
- Utiliza **CTEs** (`base`, `risco`, `final`) para organizar e modularizar o código.
- Ajusta a **taxa de juros** de acordo com a **periodicidade** (anual ou mensal).
- Calcula a **taxa de juros final** considerando:
  - Pré-fixado (`Pré`)
  - Pós-fixado (`Pós`) com indexadores **CDI** ou **TR**
  - Fallback para valores nulos
- Integra com a tabela de histórico de CDI/TR (`cdi_historico`) para cálculo de juros pós-fixados.

### Estrutura das CTEs
1. **base**: Ajuste da taxa de juros pela periodicidade.
2. **risco**: Normalização e separação da faixa de risco.
3. **final**: Combina as tabelas anteriores e calcula a taxa final de juros.

---

### Versão 1 - Sem CTE (Não otimizada) - 20/12/2024
- Código feito antes da atualização do banco que permitia CTE.
- Realiza os mesmos cálculos de taxa de juros, mas de forma aninhada e com múltiplos `CASE`.
- Faz a normalização da faixa de risco e separação de componentes.
- Calcula a taxa de juros considerando pré e pós-fixado, com ajustes de periodicidade.

---

## Observações
- A **Versão 2** é recomendada por ser mais legível, modular e otimizada.
- Os cálculos de juros consideram tanto operações **pré-fixadas** quanto **pós-fixadas** com indexadores externos.
- A integração com o histórico CDI/TR garante que as taxas pós-fixadas reflitam os valores reais de mercado.

---

## Autor
- Desenvolvido por: Tomás Torre
- Última atualização: 29/09/2025
