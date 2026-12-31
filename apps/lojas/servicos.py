from apps.database import conectar

def consultar_stock(cod_lote, codigo_interno):
    conexao = conectar()

    try:
        cursor = conexao.cursor()
        cursor.execute(
            "SELECT dbo.FN_StockDisponivel(?,?)",
            cod_lote, codigo_interno
        )
        return cursor.fetchone()[0]

    finally:
        conexao.close()