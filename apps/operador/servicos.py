from apps.database import conectar_sessao as conectar

from apps.database import conectar_sessao as conectar


def registar_lote(cod_lote, ean, data_prod,
                  data_validade, quantidade, origem):

    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            EXEC dbo.SP_RegistarLote
                @cod_lote = ?,
                @EAN = ?,
                @data_prod = ?,
                @data_validade = ?,
                @quant_inicial = ?,
                @origem_pais = ?
        """, cod_lote, ean, data_prod,
             data_validade, quantidade, origem)

        conexao.commit()

    except Exception:
        conexao.rollback()
        raise

    finally:
        conexao.close()


def registar_evento(cod_lote, tipo, data_hora, local,
                    latitude, longitude, temperatura=None,
                    origem=None, destino=None, motivo=None,
                    observacoes=None, evento_corrigido=None):

    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT id_user, GLN
            FROM dbo.VW_UtilizadorAutenticado
            WHERE perfil = 'Operador'
        """)

        utilizador = cursor.fetchone()

        if not utilizador:
            raise ValueError("Operador não autorizado.")

        cursor.execute("""
            DECLARE @id INT;

            EXEC dbo.SP_RegistarEvento
                @cod_lote = ?,
                @tipo = ?,
                @data_hora = ?,
                @local = ?,
                @latitude = ?,
                @longitude = ?,
                @id_user = ?,
                @GLN = ?,
                @temperatura = ?,
                @origem_transporte = ?,
                @destino_transporte = ?,
                @motivo_correcao = ?,
                @observacoes = ?,
                @id_evento_corrigido = ?,
                @idevento = @id OUTPUT;

            SELECT @id AS idevento;
        """, cod_lote, tipo, data_hora, local,
             latitude, longitude, utilizador.id_user,
             utilizador.GLN, temperatura, origem,
             destino, motivo, observacoes, evento_corrigido)

        resultado = cursor.fetchone()
        conexao.commit()

        return resultado[0]

    except Exception:
        conexao.rollback()
        raise

    finally:
        conexao.close()

def associar_documento(idevento, tipo, referencia,
                       data_emissao, entidade, caminho):

    import hashlib

    hash_documento = hashlib.sha256()

    with open(caminho, "rb") as ficheiro:
        for bloco in iter(lambda: ficheiro.read(65536), b""):
            hash_documento.update(bloco)

    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            EXEC dbo.SP_AssociarDocumento
                @idevento = ?,
                @tipo = ?,
                @ref = ?,
                @data_emissao = ?,
                @entidade_emissora = ?,
                @hash_ficheiro = ?
        """, idevento, tipo, referencia, data_emissao,
             entidade, hash_documento.hexdigest())

        conexao.commit()

    except Exception:
        conexao.rollback()
        raise

    finally:
        conexao.close()