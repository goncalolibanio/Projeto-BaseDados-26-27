from getpass import getpass
from apps.database import conectar
from apps.autenticacao import gerar_hash

password = getpass("Nova palavra-passe: ")
confirmacao = getpass("Confirma a palavra-passe: ")

if not password or password != confirmacao:
    print("Palavras-passe diferentes ou vazias.")
    raise SystemExit

conexao = conectar()

try:
    cursor = conexao.cursor()

    cursor.execute("""
        UPDATE UTILIZADOR
        SET hash_pp = ?
        WHERE username = ?
    """, gerar_hash(password), "administrador_teste")

    conexao.commit()
    print("Palavra-passe configurada com sucesso!")

finally:
    conexao.close()