import os
import pyodbc

SERVIDOR = os.getenv("BD_SERVER", r".\SQLEXPRESS")

def conectar(base_dados="TP_BASEDADOS"):
    return pyodbc.connect(
        r"DRIVER={ODBC Driver 18 for SQL Server};"
        f"SERVER={SERVIDOR};"
        f"DATABASE={base_dados};"
        r"Trusted_Connection=yes;"
        r"TrustServerCertificate=yes;"
    )

def conectar_sql(username, password, base_dados="TP_BASEDADOS"):
    username = "{" + username.replace("}", "}}") + "}"
    password = "{" + password.replace("}", "}}") + "}"

    return pyodbc.connect(
        r"DRIVER={ODBC Driver 18 for SQL Server};"
        f"SERVER={SERVIDOR};"
        f"DATABASE={base_dados};"
        f"UID={username};"
        f"PWD={password};"
        r"TrustServerCertificate=yes;"
    )

_credenciais_sessao = None


def iniciar_sessao_sql(username, password):
    global _credenciais_sessao
    _credenciais_sessao = (username, password)


def terminar_sessao_sql():
    global _credenciais_sessao
    _credenciais_sessao = None


def conectar_sessao(base_dados="TP_BASEDADOS"):
    if _credenciais_sessao is None:
        raise PermissionError("Não existe uma sessão autenticada.")

    username, password = _credenciais_sessao

    return conectar_sql(username, password, base_dados)

if __name__ == "__main__":
    from getpass import getpass

    password = getpass("Palavra-passe: ")

    conexao = conectar_sql("administrador_teste", password)

    cursor = conexao.cursor()

    cursor.execute("""
        SELECT
            ORIGINAL_LOGIN(),
            USER_NAME(),
            IS_SRVROLEMEMBER('sysadmin'),
            IS_ROLEMEMBER('role_administrador')
    """)

    print(cursor.fetchone())

    cursor.execute("""
        SELECT id_user, username, perfil
        FROM dbo.VW_UtilizadorAutenticado
    """)

    print(cursor.fetchall())

    conexao.close()