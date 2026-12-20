-- 08. Recorrência: intervalo entre compras do mesmo cliente
-- Conceitos: LAG com PARTITION BY, CTE, filtro de clientes com 2+ pedidos

WITH compras AS (
    SELECT cliente_id,
           data,
           receita,
           LAG(data) OVER (PARTITION BY cliente_id ORDER BY data) AS compra_anterior
    FROM fato_pedidos
),
intervalos AS (
    SELECT cliente_id,
           julianday(data) - julianday(compra_anterior) AS dias_entre_compras
    FROM compras
    WHERE compra_anterior IS NOT NULL
)
SELECT COUNT(DISTINCT cliente_id)                AS clientes_com_recompra,
       COUNT(*)                                  AS recompras,
       ROUND(AVG(dias_entre_compras), 0)         AS intervalo_medio_dias,
       MIN(dias_entre_compras)                   AS menor_intervalo_dias,
       MAX(dias_entre_compras)                   AS maior_intervalo_dias
FROM intervalos;
