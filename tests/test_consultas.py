"""Testes das consultas: rodam sobre um banco criado do zero numa pasta temporária."""

import sqlite3
import sys
from pathlib import Path

import pandas as pd
import pytest

RAIZ = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "scripts"))

import criar_banco  # noqa: E402


@pytest.fixture(scope="module")
def conn(tmp_path_factory):
    banco = tmp_path_factory.mktemp("db") / "teste.db"
    criar_banco.criar_banco(criar_banco.ler_csv(criar_banco.CSV), banco)
    conexao = sqlite3.connect(banco)
    yield conexao
    conexao.close()


def rodar(conn, nome):
    return pd.read_sql_query((RAIZ / "sql" / nome).read_text(encoding="utf-8"), conn)


def test_fato_tem_todos_os_pedidos(conn):
    total_csv = len(pd.read_csv(criar_banco.CSV))
    total_fato = conn.execute("SELECT COUNT(*) FROM fato_pedidos").fetchone()[0]
    assert total_fato == total_csv == 5000


def test_receita_bate_com_tabela_original(conn):
    original, fato = conn.execute(
        "SELECT (SELECT SUM(revenue) FROM ecommerce_sales), (SELECT SUM(receita) FROM fato_pedidos)"
    ).fetchone()
    assert fato == pytest.approx(original)


def test_chaves_estrangeiras_validas(conn):
    conn.execute("PRAGMA foreign_keys = ON")
    assert conn.execute("PRAGMA foreign_key_check").fetchall() == []


def test_qualidade_dos_dados(conn):
    r = rodar(conn, "01_qualidade_dos_dados.sql").iloc[0]
    assert r.receitas_divergentes == 0
    assert r.menor_intervalo_dias == r.maior_intervalo_dias == 1  # um pedido por dia


def test_participacao_por_categoria_soma_100(conn):
    r = rodar(conn, "02_participacao_por_categoria.sql")
    assert len(r) == 4
    assert r.participacao_pct.sum() == pytest.approx(100, abs=0.2)
    assert r.receita.is_monotonic_decreasing


def test_ranking_por_regiao(conn):
    r = rodar(conn, "03_ranking_categorias_por_regiao.sql")
    assert len(r) == 16
    for _, grupo in r.groupby("regiao"):
        assert sorted(grupo.posicao_na_regiao) == [1, 2, 3, 4]
        assert grupo.participacao_na_regiao_pct.sum() == pytest.approx(100, abs=0.2)


def test_receita_acumulada(conn):
    r = rodar(conn, "04_receita_anual_acumulada.sql")
    assert r.receita_acumulada.iloc[-1] == pytest.approx(r.receita.sum(), abs=1)
    assert r.receita_acumulada.is_monotonic_increasing
    assert pd.isna(r.variacao_vs_ano_anterior_pct.iloc[0])


def test_concentracao_de_clientes(conn):
    r = rodar(conn, "05_concentracao_de_clientes.sql")
    assert list(r.decil) == list(range(1, 11))
    assert r.clientes.sum() == 989
    assert r.participacao_acumulada_pct.iloc[-1] == pytest.approx(100, abs=0.1)


def test_pagamento_por_regiao(conn):
    r = rodar(conn, "06_pagamento_por_regiao.sql")
    assert len(r) == 4 and r.regiao.is_unique


def test_correlacao_prazo_nota(conn):
    r = rodar(conn, "07_prazo_de_entrega_e_nota.sql")
    df = pd.read_sql_query("SELECT prazo_entrega, nota_cliente FROM fato_pedidos", conn)
    esperado = df.prazo_entrega.corr(df.nota_cliente)
    assert r.correlacao_prazo_nota.iloc[0] == pytest.approx(esperado, abs=0.001)
    assert r.pedidos.sum() == 5000


def test_intervalo_entre_compras(conn):
    r = rodar(conn, "08_intervalo_entre_compras.sql").iloc[0]
    assert r.recompras == 5000 - 989  # todo pedido depois do primeiro de cada cliente
    assert r.menor_intervalo_dias >= 1
