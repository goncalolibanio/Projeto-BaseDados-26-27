from contextlib import closing
from matplotlib.figure import Figure
from database import obter_conexao


def consultar_estatisticas(codigo_interno):
    with closing(obter_conexao()) as conexao:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT *
            FROM dbo.VW_EstatisticasLoja
            WHERE codigo_interno = ?
        """, (codigo_interno,))

        return cursor.fetchone()


def consultar_novos_lotes(codigo_interno):
    with closing(obter_conexao()) as conexao:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT fornecedor, origem_pais, quantidade_lotes
            FROM dbo.VW_NovosLotesLoja
            WHERE codigo_interno = ?
        """, (codigo_interno,))

        return cursor.fetchall()


def consultar_evolucao_frio(codigo_interno):
    with closing(obter_conexao()) as conexao:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT ano, mes, quantidade_quebras
            FROM dbo.VW_EvolucaoCadeiaFrioLoja
            WHERE codigo_interno = ?
            ORDER BY ano, mes
        """, (codigo_interno,))

        return cursor.fetchall()


def criar_grafico_frio(codigo_interno):
    dados = consultar_evolucao_frio(codigo_interno)

    figura = Figure(figsize=(7, 4))
    ax = figura.add_subplot(111)

    if dados:
        meses = [f"{d.mes:02d}/{d.ano}" for d in dados]
        quantidades = [d.quantidade_quebras for d in dados]

        ax.plot(meses, quantidades, marker="o", color="steelblue")
    else:
        ax.text(0.5, 0.5, "Sem dados disponíveis",
                ha="center", va="center", transform=ax.transAxes)

    ax.set_title("Evolução das quebras da cadeia de frio")
    ax.set_xlabel("Mês")
    ax.set_ylabel("Número de quebras")
    ax.grid(alpha=0.3)

    figura.tight_layout()

    return figura