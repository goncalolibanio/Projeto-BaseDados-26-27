from apps.database import conectar_sessao as conectar
from apps.autenticacao import gerar_hash


def pesquisar_lotes(pesquisa):
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT cod_lote, nome, origem_pais,
                data_prod, data_validade
            FROM dbo.VW_RastreabilidadeLotes
            WHERE cod_lote = ? OR EAN = ?
        """, pesquisa, pesquisa)

        return cursor.fetchall()

    finally:
        conexao.close()


def consultar_eventos(cod_lote):
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT tipo, data_hora, local, temperatura, responsavel
            FROM dbo.VW_RastreabilidadeEventos
            WHERE cod_lote = ?
            ORDER BY data_hora, ordem_no_lote
        """, cod_lote)

        return cursor.fetchall()

    finally:
        conexao.close()


def consultar_certificacoes(cod_lote):
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT nome, designacao, organismo_emissor, numero, data_val
            FROM dbo.VW_RastreabilidadeCertificacoes
            WHERE cod_lote = ?
            ORDER BY nome, designacao
        """, cod_lote)

        return cursor.fetchall()

    finally:
        conexao.close()


def validar_cadeia(cod_lote, id_user):
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            EXEC dbo.SP_ValidarLote
                @cod_lote = ?,
                @id_user = ?
        """, cod_lote, id_user)

        resultado = cursor.fetchone()
        conexao.commit()

        return resultado

    except Exception:
        conexao.rollback()
        raise

    finally:
        conexao.close()

def validar_todas_cadeias(id_user):
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            EXEC dbo.SP_ValidarTodasCadeias @id_user = ?
        """, id_user)

        resultados = cursor.fetchall()
        conexao.commit()

        return resultados

    except Exception:
        conexao.rollback()
        raise

    finally:
        conexao.close()


def consultar_auditoria():
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT id_pedido, data_hora, username,
                ambito, cod_lote, resultado, ponto_falha
            FROM dbo.VW_AuditoriaValidacoes
            ORDER BY id_pedido DESC, cod_lote
        """)

        return cursor.fetchall()

    finally:
        conexao.close()


def demonstrar_fraude():
    conexao = conectar("TP_BASEDADOS_TESTE")

    try:
        conexao.autocommit = True
        cursor = conexao.cursor()

        cursor.execute("EXEC dbo.SP_DemonstrarFraude")

        return cursor.fetchone()

    finally:
        conexao.close()


def consultar_estatisticas():
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT total_lotes, alertas_graves, alertas_criticos,
                validade_proxima, cadeias_validas,
                cadeias_comprometidas, transportes_atrasados
            FROM dbo.VW_EstatisticasGlobais
        """)

        return cursor.fetchone()

    finally:
        conexao.close()


def consultar_novos_lotes():
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT nome, origem_pais, total
            FROM dbo.VW_NovosLotes
            ORDER BY total DESC
        """)

        return cursor.fetchall()

    finally:
        conexao.close()


def consultar_utilizadores():
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT id_user, username, perfil, GLN, codigo_interno
            FROM dbo.VW_GestaoUtilizadores
            ORDER BY username
        """)

        return cursor.fetchall()

    finally:
        conexao.close()


def criar_utilizador(username, password, perfil, gln=None, loja=None):
    if not username.strip():
        raise ValueError("Preenche o username.")

    if not 12 <= len(password) <= 128:
        raise ValueError("A palavra-passe deve ter entre 12 e 128 caracteres.")

    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            EXEC dbo.SP_GerirCredenciais
                @password = ?,
                @hash_pp = ?,
                @username = ?,
                @perfil = ?,
                @gln = ?,
                @loja = ?
        """, password, gerar_hash(password),
             username.strip(), perfil, gln, loja)

        conexao.commit()

    except Exception:
        conexao.rollback()
        raise

    finally:
        conexao.close()


def redefinir_password(id_utilizador, password):
    if not 12 <= len(password) <= 128:
        raise ValueError("A palavra-passe deve ter entre 12 e 128 caracteres.")

    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            EXEC dbo.SP_GerirCredenciais
                @password = ?,
                @hash_pp = ?,
                @id_utilizador = ?
        """, password, gerar_hash(password), id_utilizador)

        conexao.commit()

    except Exception:
        conexao.rollback()
        raise

    finally:
        conexao.close()


def alterar_perfil(id_utilizador, perfil, gln=None, loja=None):
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            EXEC dbo.SP_AlterarPerfil
                @id_utilizador = ?,
                @perfil = ?,
                @gln = ?,
                @loja = ?
        """, id_utilizador, perfil, gln, loja)

        conexao.commit()

    except Exception:
        conexao.rollback()
        raise

    finally:
        conexao.close()


def consultar_quebras_frio():
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT mes, total
            FROM dbo.VW_EvolucaoQuebrasFrio
            ORDER BY mes
        """)

        return cursor.fetchall()

    finally:
        conexao.close()