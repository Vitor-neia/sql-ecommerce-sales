-- 03. Ranking das categorias dentro de cada região
-- Conceitos: dois JOINs, CTE, RANK() OVER (PARTITION BY ...),
--            participação dentro da partição

WITH receita_regiao_categoria AS (
    SELECT r.regiao,
           c.categoria,
           SUM(f.receita) AS receita
    FROM fato_pedidos AS f
    JOIN dim_regiao    AS r ON r.regiao_id    = f.regiao_id
    JOIN dim_categoria AS c ON c.categoria_id = f.categoria_id
    GROUP BY r.regiao, c.categoria
)
SELECT regiao,
       categoria,
       ROUND(receita, 2) AS receita,
       RANK() OVER (PARTITION BY regiao ORDER BY receita DESC) AS posicao_na_regiao,
       ROUND(100.0 * receita / SUM(receita) OVER (PARTITION BY regiao), 1) AS participacao_na_regiao_pct
FROM receita_regiao_categoria
ORDER BY regiao, posicao_na_regiao;
