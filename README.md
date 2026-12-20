# Vendas de E-commerce em SQL: modelo em estrela e funções de janela

> Projeto de prática de SQL sobre uma base **sintética** de 5.000 pedidos. O objetivo é mostrar modelagem e consultas analíticas (JOINs, CTEs e funções de janela) de forma reproduzível, não tirar conclusões sobre uma operação real.

## Sobre os dados

A base vem do Kaggle e é **sintética (fictícia)**. A consulta [`01_qualidade_dos_dados.sql`](sql/01_qualidade_dos_dados.sql) mostra os sinais:

| Verificação | Resultado |
|---|---|
| Pedidos | 5.000, de 989 clientes |
| Período | 01/01/2022 a 09/09/2035 (inclui datas futuras) |
| Pedidos por dia | Exatamente 1 por dia, sem nenhum intervalo |
| Clientes em mais de uma região | 914 de 989 |
| Receita = quantidade × preço × (1 − desconto) | Confere em todos os pedidos |

A base não informa a moeda dos valores. Por isso os resultados aparecem sem símbolo monetário.

## Modelo em estrela

A tabela original (uma linha por pedido) foi dividida em uma tabela fato e quatro dimensões. O script [`criar_banco.py`](scripts/criar_banco.py) cria o banco SQLite a partir do CSV e confere as chaves estrangeiras.

```mermaid
erDiagram
    fato_pedidos }o--|| dim_categoria : categoria_id
    fato_pedidos }o--|| dim_regiao : regiao_id
    fato_pedidos }o--|| dim_pagamento : pagamento_id
    fato_pedidos }o--|| dim_data : data
    fato_pedidos {
        int pedido_id PK
        text data FK
        int cliente_id
        int categoria_id FK
        int regiao_id FK
        int pagamento_id FK
        int quantidade
        real preco_unitario
        real desconto
        int prazo_entrega
        real nota_cliente
        real receita
    }
    dim_categoria { int categoria_id PK
        text categoria }
    dim_regiao { int regiao_id PK
        text regiao }
    dim_pagamento { int pagamento_id PK
        text metodo }
    dim_data { text data PK
        int ano
        int mes
        int trimestre }
```

O cliente ficou como chave na fato, sem dimensão própria: a base não traz nenhum atributo fixo do cliente (o mesmo cliente aparece em regiões diferentes).

## Consultas

| Arquivo | Pergunta | Conceitos de SQL |
|---|---|---|
| [`01_qualidade_dos_dados.sql`](sql/01_qualidade_dos_dados.sql) | A base é consistente? Ela é real? | CTE, `LAG`, subconsultas, `CASE` |
| [`02_participacao_por_categoria.sql`](sql/02_participacao_por_categoria.sql) | Quanto cada categoria representa da receita? | `JOIN`, `SUM() OVER ()` |
| [`03_ranking_categorias_por_regiao.sql`](sql/03_ranking_categorias_por_regiao.sql) | Qual a posição de cada categoria em cada região? | 2 `JOIN`s, CTE, `RANK() OVER (PARTITION BY)` |
| [`04_receita_anual_acumulada.sql`](sql/04_receita_anual_acumulada.sql) | Como a receita evolui ano a ano? | `JOIN` com `dim_data`, soma acumulada, `LAG` |
| [`05_concentracao_de_clientes.sql`](sql/05_concentracao_de_clientes.sql) | A receita depende de poucos clientes? | CTEs encadeadas, `ROW_NUMBER`, `NTILE`, soma acumulada |
| [`06_pagamento_por_regiao.sql`](sql/06_pagamento_por_regiao.sql) | Qual o método de pagamento preferido em cada região? | `ROW_NUMBER` para o primeiro de cada grupo |
| [`07_prazo_de_entrega_e_nota.sql`](sql/07_prazo_de_entrega_e_nota.sql) | O prazo de entrega muda a nota do cliente? | Faixas com `CASE`, correlação de Pearson em SQL |
| [`08_intervalo_entre_compras.sql`](sql/08_intervalo_entre_compras.sql) | Quanto tempo o cliente leva para comprar de novo? | `LAG` com `PARTITION BY` |

Os resultados de cada consulta ficam em [`resultados/`](resultados/), em CSV.

## O que as consultas mostram (na base sintética)

- **Categorias:** Electronics tem 35,8% da receita e Clothing 30,0%. Juntas, somam cerca de dois terços. Electronics lidera nas 4 regiões.
- **Clientes:** os 10% de clientes que mais gastam somam 21,3% da receita, e metade dos clientes soma 72,9%. A receita é pouco concentrada.
- **Pagamento:** cartão é o método mais usado em todas as regiões, entre 43,5% e 47,1% dos pedidos.
- **Prazo × nota:** a correlação é de -0,018 e a nota média fica entre 2,94 e 3,03 em todas as faixas de prazo. Na base, o prazo não explica a nota. Numa base gerada aleatoriamente, isso é esperado.
- **Recompra:** como a base tem só um pedido por dia em 14 anos, o intervalo médio entre compras do mesmo cliente é de 737 dias. Esse número mostra o limite da base, não um comportamento de cliente.

## Dashboard (Power BI)

O dashboard foi feito sobre a tabela original, antes da reformulação em modelo estrela.

**Visão Geral / Vendas**
![Visão Geral](img/visao_geral.png)

**Clientes**
![Clientes](img/clientes.png)

**Logística**
![Logística](img/logistica.png)

## Como reproduzir

```bash
git clone https://github.com/Vitor-neia/sql-ecommerce-sales.git
cd sql-ecommerce-sales
pip install -r requirements.txt
python scripts/criar_banco.py        # cria database_sales.db
python scripts/executar_consultas.py # roda as consultas e salva em resultados/
python -m pytest -q tests            # 11 testes
```

Os testes conferem, entre outras coisas, que a fato tem os 5.000 pedidos, que a receita bate com a tabela original, que as participações somam 100% e que a correlação calculada em SQL é igual à do pandas. Eles rodam no GitHub Actions a cada push.

## Estrutura do repositório

```
├── data/          # CSV original
├── sql/           # 00_modelo.sql (tabelas) e consultas 01 a 08
├── scripts/       # criar_banco.py e executar_consultas.py
├── resultados/    # saída das consultas em CSV
├── tests/         # testes com pytest
├── img/           # prints do dashboard
└── README.md
```

## Tecnologias

SQL (SQLite) · Python (pandas, pytest) · Power BI · GitHub Actions
