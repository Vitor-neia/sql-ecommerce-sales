"""Executa as consultas de sql/ e salva cada resultado em resultados/.

Uso (na raiz do repositório, depois de criar o banco):
    python scripts/executar_consultas.py
"""

import sqlite3
import sys
from pathlib import Path

import pandas as pd

RAIZ = Path(__file__).resolve().parent.parent
BANCO = RAIZ / "database_sales.db"
PASTA_SQL = RAIZ / "sql"
PASTA_RESULTADOS = RAIZ / "resultados"


def consultas() -> list[Path]:
    # 00_modelo.sql cria as tabelas; as análises começam em 01
    return sorted(p for p in PASTA_SQL.glob("*.sql") if not p.name.startswith("00_"))


def executar(conn: sqlite3.Connection, arquivo: Path) -> pd.DataFrame:
    return pd.read_sql_query(arquivo.read_text(encoding="utf-8"), conn)


def main() -> int:
    if not BANCO.exists():
        print("Banco não encontrado. Rode antes: python scripts/criar_banco.py")
        return 1
    PASTA_RESULTADOS.mkdir(exist_ok=True)
    with sqlite3.connect(BANCO) as conn:
        for arquivo in consultas():
            resultado = executar(conn, arquivo)
            resultado.to_csv(PASTA_RESULTADOS / f"{arquivo.stem}.csv", index=False)
            print(f"\n== {arquivo.name} ({len(resultado)} linhas)")
            print(resultado.to_string(index=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
