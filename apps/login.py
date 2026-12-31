import tkinter as tk
from tkinter import ttk, messagebox
from apps.autenticacao import autenticar
from apps.database import iniciar_sessao_sql, terminar_sessao_sql

def pedir_login(janela, perfis_permitidos):
    sessao = None
    terminar_sessao_sql()

    def entrar():
        nonlocal sessao

        try:
            resultado = autenticar(username.get(), password.get())

            if resultado and resultado[1] in perfis_permitidos:
                iniciar_sessao_sql(username.get().strip(), password.get())
                sessao = resultado
                login.destroy()
            else:
                messagebox.showerror("Erro", "Credenciais ou perfil inválidos.")

        except Exception as erro:
            messagebox.showerror("Erro", str(erro))

    login = tk.Toplevel(janela)
    login.title("Autenticação")
    login.geometry("350x250")
    login.resizable(False, False)

    ttk.Label(login, text="Iniciar sessão",
              font=("Arial", 18)).pack(pady=15)

    ttk.Label(login, text="Utilizador").pack()
    username = ttk.Entry(login)
    username.pack(pady=5)

    ttk.Label(login, text="Palavra-passe").pack()
    password = ttk.Entry(login, show="*")
    password.pack(pady=5)

    ttk.Button(login, text="Entrar", command=entrar).pack(pady=15)

    janela.wait_window(login)

    return sessao