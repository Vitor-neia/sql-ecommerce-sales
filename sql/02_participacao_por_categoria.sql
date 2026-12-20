-- 02. Receita e participação de cada categoria no total
-- Conceitos: JOIN com dimensão, SUM() OVER () para o total geral

SELECT c.categoria,
       COUNT(*)                                              AS pedidos,
       ROUND(SUM(f.receita), 2)                              AS receita,
       ROUND(100.0 * SUM(f.receita) / SUM(SUM(f.receita)) OVER (), 1) AS participacao_pct,
       ROUND(AVG(f.receita), 2)                              AS ticket_medio
FROM fato_pedidos AS f
JOIN dim_categoria AS c ON c.categoria_id = f.categoria_id
GROUP BY c.categoria
ORDER BY receita DESC;
