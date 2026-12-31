from contextlib import closing
from database import obter_conexao


def consultar_alertas(codigo_interno, prioridade=None, gravidade=None):
    query = """
        SELECT id_alerta, data_hora, cod_lote, produto,
               prioridade, gravidade, motivo, estado
        FROM dbo.VW_AlertasPorLoja
        WHERE codigo_interno = ?
    """

    parametros = [codigo_interno]

    if prioridade is not None:
        query += " AND prioridade = ?"
        parametros.append(prioridade)

    if gravidade is not None:
        query += " AND gravidade = ?"
        parametros.append(gravidade)

    query += " ORDER BY gravidade DESC, data_hora DESC"

    with closing(obter_conexao()) as conexao:
        cursor = conexao.cursor()
        cursor.execute(query, parametros)
        return cursor.fetchall()


def resolver_alerta(id_alerta, id_user):
    with closing(obter_conexao()) as conexao:
        with conexao:
            cursor = conexao.cursor()

            cursor.execute("""
                EXEC dbo.SP_ResolverAlerta
                    @id_alerta = ?,
                    @id_user = ?
            """, (id_alerta, id_user))


def configurar_notificacoes(id_user, ativo):
    with closing(obter_conexao()) as conexao:
        with conexao:
            cursor = conexao.cursor()

            cursor.execute("""
                EXEC dbo.SP_ConfigurarNotificacoes
                    @id_user = ?,
                    @ativo = ?
            """, (id_user, ativo))

def verificar_alertas_pendentes():
    with closing(obter_conexao()) as conexao:
        with conexao:
            cursor = conexao.cursor()
            cursor.execute("EXEC dbo.SP_VerificarAlertasPendentes")