-- 01. Qualidade dos dados: o que a base tem e por que ela é sintética
-- Conceitos: CTE, LAG, subconsultas escalares, CASE

WITH intervalos AS (
    SELECT data,
           julianday(data) - julianday(LAG(data) OVER (ORDER BY data)) AS dias_desde_anterior
    FROM fato_pedidos
)
SELECT
    (SELECT COUNT(*) FROM fato_pedidos)                         AS total_pedidos,
    (SELECT COUNT(DISTINCT cliente_id) FROM fato_pedidos)       AS total_clientes,
    (SELECT MIN(data) FROM fato_pedidos)                        AS primeira_data,
    (SELECT MAX(data) FROM fato_pedidos)                        AS ultima_data,
    -- Pedidos com mais de um registro no mesmo dia
    (SELECT COUNT(*) FROM (SELECT data FROM fato_pedidos
                           GROUP BY data HAVING COUNT(*) > 1))  AS dias_com_mais_de_um_pedido,
    -- Intervalo entre pedidos consecutivos: sempre 1 dia indica dados gerados
    (SELECT MIN(dias_desde_anterior) FROM intervalos)           AS menor_intervalo_dias,
    (SELECT MAX(dias_desde_anterior) FROM intervalos)           AS maior_intervalo_dias,
    -- A receita confere com quantidade x preço x (1 - desconto)? (tolerância de 1 centavo)
    (SELECT SUM(CASE WHEN ABS(receita - quantidade * preco_unitario * (1 - desconto)) > 0.01
                     THEN 1 ELSE 0 END)
     FROM fato_pedidos)                                         AS receitas_divergentes,
    -- Clientes que aparecem em mais de uma região
    (SELECT COUNT(*) FROM (SELECT cliente_id FROM fato_pedidos
                           GROUP BY cliente_id
                           HAVING COUNT(DISTINCT regiao_id) > 1)) AS clientes_em_varias_regioes;
