-- 07. O prazo de entrega muda a nota do cliente?
-- Conceitos: CASE para faixas, agregação condicional,
--            correlação de Pearson calculada em SQL (o SQLite não tem CORR)

WITH faixas AS (
    SELECT CASE
               WHEN prazo_entrega <= 3 THEN '1) até 3 dias'
               WHEN prazo_entrega <= 7 THEN '2) 4 a 7 dias'
               ELSE '3) 8 dias ou mais'
           END AS faixa_prazo,
           prazo_entrega,
           nota_cliente
    FROM fato_pedidos
),
resumo AS (
    SELECT faixa_prazo,
           COUNT(*)                                           AS pedidos,
           ROUND(AVG(nota_cliente), 2)                        AS nota_media,
           ROUND(100.0 * AVG(CASE WHEN nota_cliente <= 2 THEN 1.0 ELSE 0 END), 1) AS notas_baixas_pct
    FROM faixas
    GROUP BY faixa_prazo
),
correlacao AS (
    SELECT ROUND(
             (AVG(prazo_entrega * nota_cliente) - AVG(prazo_entrega) * AVG(nota_cliente))
             / ( SQRT(AVG(prazo_entrega * prazo_entrega) - AVG(prazo_entrega) * AVG(prazo_entrega))
               * SQRT(AVG(nota_cliente * nota_cliente) - AVG(nota_cliente) * AVG(nota_cliente)) ),
           3) AS pearson
    FROM fato_pedidos
)
SELECT r.*, c.pearson AS correlacao_prazo_nota
FROM resumo AS r
CROSS JOIN correlacao AS c
ORDER BY r.faixa_prazo;
