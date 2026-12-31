import hashlib
import secrets
import hmac
import pyodbc
from apps.database import conectar_sql


def gerar_hash(password):
    salt = secrets.token_hex(16)

    hash_pp = hashlib.pbkdf2_hmac(
        "sha256", password.encode(), salt.encode(), 600000
    ).hex()

    return f"{salt}${hash_pp}"


def verificar_password(password, hash_guardado):
    try:
        salt, hash_original = hash_guardado.split("$")

        hash_calculado = hashlib.pbkdf2_hmac(
            "sha256", password.encode(), salt.encode(), 600000
        ).hex()

        return hmac.compare_digest(hash_calculado, hash_original)

    except ValueError:
        return False

def autenticar(username, password):
    username = username.strip()

    try:
        conexao = conectar_sql(username, password)

    except pyodbc.Error as erro:
        if erro.args and erro.args[0] == "28000":
            return None
        raise

    try:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT id_user, hash_pp, perfil,
                   IS_ROLEMEMBER('role_' + LOWER(perfil)) AS role_valido
            FROM dbo.VW_UtilizadorAutenticado
            WHERE username = ?
        """, username)

        utilizador = cursor.fetchone()

        if (
            utilizador
            and utilizador.role_valido == 1
            and verificar_password(password, utilizador.hash_pp)
        ):
            return utilizador.id_user, utilizador.perfil

        return None

    finally:
        conexao.close()