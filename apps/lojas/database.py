import os
import pyodbc


def obter_conexao():
    servidor = os.getenv("DB_SERVER", r"localhost\SQLEXPRESS")
    base_dados = os.getenv("DB_NAME", "TP_BASEDADOS")

    return pyodbc.connect(
        "DRIVER={ODBC Driver 18 for SQL Server};"
        f"SERVER={servidor};"
        f"DATABASE={base_dados};"
        "Trusted_Connection=yes;"
        "TrustServerCertificate=yes;",
        timeout=5
    )


if __name__ == "__main__":
    try:
        conexao = obter_conexao()
        print("Ligacao a base de dados estabelecida com sucesso!")
        conexao.close()

    except pyodbc.Error as erro:
        print("Erro na ligacao:", erro)