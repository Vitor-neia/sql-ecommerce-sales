-- 04. Receita por ano, acumulado e variação em relação ao ano anterior
-- Conceitos: JOIN com dim_data, SUM() OVER (ORDER BY ...) para acumulado,
--            LAG para comparar com o ano anterior
-- Observação: a base vai de 2022 a 2035 (datas sintéticas); 2035 está incompleto.

WITH receita_anual AS (
    SELECT d.ano,
           COUNT(*)       AS pedidos,
           SUM(f.receita) AS receita
    FROM fato_pedidos AS f
    JOIN dim_data AS d ON d.data = f.data
    GROUP BY d.ano
)
SELECT ano,
       pedidos,
       ROUND(receita, 2) AS receita,
       ROUND(SUM(receita) OVER (ORDER BY ano ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW), 2)
           AS receita_acumulada,
       ROUND(100.0 * (receita - LAG(receita) OVER (ORDER BY ano)) / LAG(receita) OVER (ORDER BY ano), 1)
           AS variacao_vs_ano_anterior_pct
FROM receita_anual
ORDER BY ano;
