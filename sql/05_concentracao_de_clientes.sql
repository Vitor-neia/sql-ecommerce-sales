-- 05. Concentração da receita por cliente (curva de Pareto)
-- Conceitos: CTE em duas etapas, ROW_NUMBER, soma acumulada, NTILE

WITH por_cliente AS (
    SELECT cliente_id,
           COUNT(*)     AS pedidos,
           SUM(receita) AS receita
    FROM fato_pedidos
    GROUP BY cliente_id
),
ordenado AS (
    SELECT cliente_id,
           pedidos,
           receita,
           ROW_NUMBER() OVER (ORDER BY receita DESC, cliente_id) AS posicao,
           NTILE(10)    OVER (ORDER BY receita DESC, cliente_id) AS decil,
           SUM(receita) OVER (ORDER BY receita DESC, cliente_id
                              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS receita_acumulada,
           SUM(receita) OVER () AS receita_total
    FROM por_cliente
)
SELECT decil,
       COUNT(*)                                   AS clientes,
       ROUND(SUM(receita), 2)                     AS receita,
       ROUND(100.0 * SUM(receita) / MAX(receita_total), 1)  AS participacao_pct,
       ROUND(100.0 * MAX(receita_acumulada) / MAX(receita_total), 1) AS participacao_acumulada_pct
FROM ordenado
GROUP BY decil
ORDER BY decil;
