"""Cria o banco SQLite em modelo estrela a partir do CSV de vendas.

Uso (na raiz do repositório):
    python scripts/criar_banco.py

Gera o arquivo database_sales.db com a tabela original (ecommerce_sales)
e o modelo em estrela definido em sql/00_modelo.sql.
"""

import sqlite3
import sys
from pathlib import Path

import pandas as pd

RAIZ = Path(__file__).resolve().parent.parent
CSV = RAIZ / "data" / "ecommerce_sales.csv"
BANCO = RAIZ / "database_sales.db"
MODELO = RAIZ / "sql" / "00_modelo.sql"


def ler_csv(caminho: Path) -> pd.DataFrame:
    df = pd.read_csv(caminho)
    colunas = {
        "order_id", "order_date", "customer_id", "product_category", "region",
        "quantity", "unit_price", "discount", "payment_method",
        "delivery_days", "customer_rating", "revenue",
    }
    faltando = colunas - set(df.columns)
    if faltando:
        raise ValueError(f"Colunas ausentes no CSV: {sorted(faltando)}")
    if df.isna().any().any():
        raise ValueError("O CSV tem valores nulos; revise antes de carregar.")
    # As datas vêm no formato mês/dia/ano
    df["order_date"] = pd.to_datetime(df["order_date"], format="%m/%d/%Y")
    return df


def dimensao(serie: pd.Series, id_col: str, nome_col: str) -> pd.DataFrame:
    valores = sorted(serie.unique())
    return pd.DataFrame({id_col: range(1, len(valores) + 1), nome_col: valores})


def criar_banco(df: pd.DataFrame, banco: Path = BANCO) -> None:
    dim_categoria = dimensao(df["product_category"], "categoria_id", "categoria")
    dim_regiao = dimensao(df["region"], "regiao_id", "regiao")
    dim_pagamento = dimensao(df["payment_method"], "pagamento_id", "metodo")

    datas = pd.Series(df["order_date"].unique()).sort_values()
    dim_data = pd.DataFrame({
        "data": datas.dt.strftime("%Y-%m-%d"),
        "ano": datas.dt.year,
        "mes": datas.dt.month,
        "trimestre": datas.dt.quarter,
    })

    fato = (
        df.merge(dim_categoria, left_on="product_category", right_on="categoria")
          .merge(dim_regiao, left_on="region", right_on="regiao")
          .merge(dim_pagamento, left_on="payment_method", right_on="metodo")
    )
    fato = pd.DataFrame({
        "pedido_id": fato["order_id"],
        "data": fato["order_date"].dt.strftime("%Y-%m-%d"),
        "cliente_id": fato["customer_id"],
        "categoria_id": fato["categoria_id"],
        "regiao_id": fato["regiao_id"],
        "pagamento_id": fato["pagamento_id"],
        "quantidade": fato["quantity"],
        "preco_unitario": fato["unit_price"],
        "desconto": fato["discount"],
        "prazo_entrega": fato["delivery_days"],
        "nota_cliente": fato["customer_rating"],
        "receita": fato["revenue"],
    }).sort_values("pedido_id")

    if len(fato) != len(df):
        raise RuntimeError("A tabela fato não tem o mesmo número de linhas do CSV.")

    with sqlite3.connect(banco) as conn:
        conn.executescript(MODELO.read_text(encoding="utf-8"))
        # Tabela original, mantida para comparação com as consultas antigas
        original = df.copy()
        original["order_date"] = original["order_date"].dt.strftime("%Y-%m-%d")
        original.to_sql("ecommerce_sales", conn, if_exists="replace", index=False)
        for nome, tabela in [
            ("dim_categoria", dim_categoria),
            ("dim_regiao", dim_regiao),
            ("dim_pagamento", dim_pagamento),
            ("dim_data", dim_data),
            ("fato_pedidos", fato),
        ]:
            tabela.to_sql(nome, conn, if_exists="append", index=False)
        conn.execute("PRAGMA foreign_keys = ON")
        problemas = conn.execute("PRAGMA foreign_key_check").fetchall()
        if problemas:
            raise RuntimeError(f"Chaves estrangeiras inválidas: {problemas[:5]}")


def main() -> int:
    df = ler_csv(CSV)
    criar_banco(df)
    print(f"Banco criado em {BANCO.name}: {len(df)} pedidos carregados.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
