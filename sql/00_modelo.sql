-- Modelo em estrela da base de e-commerce (SQLite)
-- A tabela original (ecommerce_sales, uma linha por pedido) é dividida em
-- uma tabela fato e quatro dimensões. O script scripts/criar_banco.py cria
-- estas tabelas e as preenche a partir do CSV.

PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS fato_pedidos;
DROP TABLE IF EXISTS dim_categoria;
DROP TABLE IF EXISTS dim_regiao;
DROP TABLE IF EXISTS dim_pagamento;
DROP TABLE IF EXISTS dim_data;

CREATE TABLE dim_categoria (
    categoria_id INTEGER PRIMARY KEY,
    categoria    TEXT NOT NULL UNIQUE
);

CREATE TABLE dim_regiao (
    regiao_id INTEGER PRIMARY KEY,
    regiao    TEXT NOT NULL UNIQUE
);

CREATE TABLE dim_pagamento (
    pagamento_id INTEGER PRIMARY KEY,
    metodo       TEXT NOT NULL UNIQUE
);

-- Uma linha por data que aparece nos pedidos
CREATE TABLE dim_data (
    data      TEXT PRIMARY KEY,  -- formato AAAA-MM-DD
    ano       INTEGER NOT NULL,
    mes       INTEGER NOT NULL,
    trimestre INTEGER NOT NULL
);

-- Uma linha por pedido. O cliente fica como chave na fato porque a base
-- não traz nenhum atributo fixo do cliente (o mesmo cliente aparece em
-- regiões diferentes).
CREATE TABLE fato_pedidos (
    pedido_id      INTEGER PRIMARY KEY,
    data           TEXT    NOT NULL REFERENCES dim_data (data),
    cliente_id     INTEGER NOT NULL,
    categoria_id   INTEGER NOT NULL REFERENCES dim_categoria (categoria_id),
    regiao_id      INTEGER NOT NULL REFERENCES dim_regiao (regiao_id),
    pagamento_id   INTEGER NOT NULL REFERENCES dim_pagamento (pagamento_id),
    quantidade     INTEGER NOT NULL CHECK (quantidade > 0),
    preco_unitario REAL    NOT NULL CHECK (preco_unitario > 0),
    desconto       REAL    NOT NULL CHECK (desconto BETWEEN 0 AND 1),
    prazo_entrega  INTEGER NOT NULL,  -- dias
    nota_cliente   REAL    NOT NULL CHECK (nota_cliente BETWEEN 1 AND 5),
    receita        REAL    NOT NULL
);

CREATE INDEX idx_fato_data      ON fato_pedidos (data);
CREATE INDEX idx_fato_cliente   ON fato_pedidos (cliente_id);
CREATE INDEX idx_fato_categoria ON fato_pedidos (categoria_id);
CREATE INDEX idx_fato_regiao    ON fato_pedidos (regiao_id);
