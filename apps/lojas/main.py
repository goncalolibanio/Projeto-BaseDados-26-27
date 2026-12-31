import tkinter as tk
from tkinter import ttk
from tkinter import simpledialog, messagebox
from apps.lojas.servicos import consultar_stock

def mostrar_stock():
    lote = simpledialog.askstring("Consultar Stock", "Digite o código do lote:")
    loja = simpledialog.askstring("Consultar Stock", "Digite o código interno da loja:")

    if not lote or not loja:
        return

    try:
        stock_disponivel = consultar_stock(lote, loja)
        messagebox.showinfo("Stock Disponível", f"Stock disponível: {stock_disponivel}")

    except Exception as e:
        messagebox.showerror("Erro", f"Ocorreu um erro ao consultar o stock: {str(e)}")


janela = tk.Tk()
janela.title("Sistema de Rastreabilidade - Lojas")
janela.geometry("800x600")

ttk.Label(janela,  text="Gestão de Loja", font=("Arial", 22)).pack(pady=25)

options = [
    "Registar receção",
    "Registar venda",
    "Consultar stock",
    "Gerir alertas",
    "Consultar estatísticas"
]

for option in options:
    comando = mostrar_stock if option == "Consultar stock" else None
    ttk.Button(janela, text=option, width=30, command=comando).pack(pady=8)

janela.mainloop()
