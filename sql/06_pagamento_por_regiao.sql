-- 06. Método de pagamento preferido em cada região
-- Conceitos: JOINs, CTE, ROW_NUMBER para pegar o primeiro de cada grupo,
--            participação dentro da região

WITH uso AS (
    SELECT r.regiao,
           p.metodo,
           COUNT(*)       AS pedidos,
           SUM(f.receita) AS receita
    FROM fato_pedidos AS f
    JOIN dim_regiao    AS r ON r.regiao_id    = f.regiao_id
    JOIN dim_pagamento AS p ON p.pagamento_id = f.pagamento_id
    GROUP BY r.regiao, p.metodo
),
classificado AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY regiao ORDER BY pedidos DESC, metodo) AS ordem,
           ROUND(100.0 * pedidos / SUM(pedidos) OVER (PARTITION BY regiao), 1)   AS participacao_pct
    FROM uso
)
SELECT regiao,
       metodo AS metodo_mais_usado,
       pedidos,
       participacao_pct,
       ROUND(receita, 2) AS receita
FROM classificado
WHERE ordem = 1
ORDER BY regiao;
