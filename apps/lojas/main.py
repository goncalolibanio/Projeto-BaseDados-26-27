import tkinter as tk
from tkinter import ttk, messagebox
from stock_vendas import consultar_stock
from alertas import consultar_alertas
from matplotlib.backends.backend_tkagg import FigureCanvasTkAgg
from estatisticas import (
    consultar_estatisticas,
    consultar_novos_lotes,
    criar_grafico_frio
)
from decimal import Decimal
from stock_vendas import registar_recepcao, registar_venda
from alertas import resolver_alerta, configurar_notificacoes
from alertas import verificar_alertas_pendentes


def atualizar_stock():
    try:
        produtos = consultar_stock("LIS01")

        for item in tabela.get_children():
            tabela.delete(item)

        for produto in produtos:
            tabela.insert("", "end", values=tuple(produto))

        estado.config(text=f"Lotes encontrados: {len(produtos)}")

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


janela = tk.Tk()
janela.title("Gestão de Lojas")
janela.geometry("1100x650")

ttk.Label(
    janela,
    text="Gestão de Lojas — LIS01 (Modo de teste)",
    font=("Segoe UI", 20, "bold")
).pack(pady=20)

abas = ttk.Notebook(janela)
abas.pack(fill="both", expand=True, padx=20, pady=10)

aba_stock = ttk.Frame(abas)
abas.add(aba_stock, text="Stock")

colunas = (
    "Lote", "EAN", "Produto", "Categoria",
    "Validade", "Estado", "Stock"
)

tabela = ttk.Treeview(
    aba_stock,
    columns=colunas,
    show="headings"
)

for coluna in colunas:
    tabela.heading(coluna, text=coluna)
    tabela.column(coluna, width=130, anchor="center")

tabela.pack(fill="both", expand=True, padx=10, pady=10)

ttk.Button(
    aba_stock,
    text="Atualizar stock",
    command=atualizar_stock
).pack(pady=10)

estado = ttk.Label(aba_stock, text="")
estado.pack(pady=5)

def atualizar_alertas():
    try:
        prioridade = filtro_prioridade.get()
        gravidade = filtro_gravidade.get()

        dados = consultar_alertas(
            "LIS01",
            None if prioridade == "Todas" else prioridade,
            None if gravidade == "Todas" else int(gravidade)
        )

        for item in tabela_alertas.get_children():
            tabela_alertas.delete(item)

        for alerta in dados:
            tabela_alertas.insert("", "end", values=tuple(alerta))

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


aba_alertas = ttk.Frame(abas)
abas.add(aba_alertas, text="Alertas")

filtros = ttk.Frame(aba_alertas)
filtros.pack(pady=10)

ttk.Label(filtros, text="Prioridade:").pack(side="left", padx=5)

filtro_prioridade = ttk.Combobox(
    filtros,
    values=["Todas", "Alta", "Media", "Baixa"],
    state="readonly"
)
filtro_prioridade.set("Todas")
filtro_prioridade.pack(side="left", padx=5)

ttk.Label(filtros, text="Gravidade:").pack(side="left", padx=5)

filtro_gravidade = ttk.Combobox(
    filtros,
    values=["Todas", "1", "2", "3", "4"],
    state="readonly"
)
filtro_gravidade.set("Todas")
filtro_gravidade.pack(side="left", padx=5)

ttk.Button(
    filtros,
    text="Filtrar",
    command=atualizar_alertas
).pack(side="left", padx=10)

colunas_alertas = (
    "ID", "Data", "Lote", "Produto",
    "Prioridade", "Gravidade", "Motivo", "Estado"
)

tabela_alertas = ttk.Treeview(
    aba_alertas,
    columns=colunas_alertas,
    show="headings"
)

for coluna in colunas_alertas:
    tabela_alertas.heading(coluna, text=coluna)
    tabela_alertas.column(coluna, width=110)

tabela_alertas.pack(fill="both", expand=True, padx=10, pady=10)

def atualizar_estatisticas():
    try:
        dados = consultar_estatisticas("LIS01")

        if dados:
            texto_estatisticas.config(text=(
                f"Total de lotes: {dados.total_lotes}\n"
                f"Lotes com stock: {dados.lotes_com_stock}\n"
                f"Validade próxima: {dados.lotes_validade_proxima}\n"
                f"Alertas ativos: {dados.alertas_ativos}\n"
                f"Alertas nível 3: {dados.alertas_nivel_3}\n"
                f"Alertas nível 4: {dados.alertas_nivel_4}"
            ))

        for item in tabela_fornecedores.get_children():
            tabela_fornecedores.delete(item)

        for fornecedor in consultar_novos_lotes("LIS01"):
            tabela_fornecedores.insert(
                "", "end", values=tuple(fornecedor)
            )

        for widget in painel_grafico.winfo_children():
            widget.destroy()

        figura = criar_grafico_frio("LIS01")
        canvas = FigureCanvasTkAgg(figura, master=painel_grafico)
        canvas.draw()
        canvas.get_tk_widget().pack(fill="both", expand=True)

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


aba_estatisticas = ttk.Frame(abas)
abas.add(aba_estatisticas, text="Estatísticas")

painel_esquerdo = ttk.Frame(aba_estatisticas)
painel_esquerdo.pack(side="left", fill="both", padx=15, pady=15)

texto_estatisticas = ttk.Label(
    painel_esquerdo,
    font=("Segoe UI", 12),
    justify="left"
)
texto_estatisticas.pack(pady=10)

ttk.Label(
    painel_esquerdo,
    text="Novos lotes no último mês"
).pack(pady=10)

tabela_fornecedores = ttk.Treeview(
    painel_esquerdo,
    columns=("Fornecedor", "País", "Lotes"),
    show="headings",
    height=8
)

for coluna in ("Fornecedor", "País", "Lotes"):
    tabela_fornecedores.heading(coluna, text=coluna)
    tabela_fornecedores.column(coluna, width=110)

tabela_fornecedores.pack()

ttk.Button(
    painel_esquerdo,
    text="Atualizar estatísticas",
    command=atualizar_estatisticas
).pack(pady=15)

painel_grafico = ttk.Frame(aba_estatisticas)
painel_grafico.pack(side="right", fill="both", expand=True)

utilizador_atual = None


def criar_formulario(tipo):
    aba = ttk.Frame(abas)
    abas.add(aba, text=tipo)

    campos = [
        "Código do lote",
        "Local",
        "Latitude",
        "Longitude",
        "Quantidade"
    ]

    campo_extra = (
        "Temperatura" if tipo == "Receção" else "Preço unitário"
    )

    campos.append(campo_extra)

    entradas = {}

    for indice, campo in enumerate(campos):
        ttk.Label(aba, text=campo).grid(
            row=indice, column=0, padx=20, pady=10, sticky="w"
        )

        entrada = ttk.Entry(aba, width=35)
        entrada.grid(row=indice, column=1, padx=20, pady=10)

        entradas[campo] = entrada

    def registar():
        if utilizador_atual is None:
            messagebox.showwarning(
                "Autenticação", "É necessário iniciar sessão."
            )
            return

        try:
            argumentos = (
                entradas["Código do lote"].get().strip(),
                utilizador_atual["codigo_interno"],
                utilizador_atual["id_user"],
                entradas["Local"].get().strip(),
                Decimal(entradas["Latitude"].get().replace(",", ".")),
                Decimal(entradas["Longitude"].get().replace(",", ".")),
                Decimal(entradas["Quantidade"].get().replace(",", "."))
            )

            extra = entradas[campo_extra].get().strip()

            if tipo == "Receção":
                temperatura = (
                    Decimal(extra.replace(",", ".")) if extra else None
                )
                registar_recepcao(*argumentos, temperatura)
            else:
                registar_venda(
                    *argumentos, Decimal(extra.replace(",", "."))
                )

            messagebox.showinfo("Sucesso", f"{tipo} registada.")
            atualizar_stock()
            atualizar_alertas()
            atualizar_estatisticas()

        except Exception as erro:
            messagebox.showerror("Erro", str(erro))

    ttk.Button(
        aba,
        text=f"Registar {tipo.lower()}",
        command=registar,
        state="disabled" if utilizador_atual is None else "normal"
    ).grid(row=len(campos), column=1, pady=20)


def resolver_alerta_selecionado():
    if utilizador_atual is None:
        return

    selecionado = tabela_alertas.selection()

    if not selecionado:
        messagebox.showwarning("Aviso", "Seleciona um alerta.")
        return

    id_alerta = int(tabela_alertas.item(selecionado[0], "values")[0])

    if messagebox.askyesno("Confirmar", "Pretendes resolver este alerta?"):
        try:
            resolver_alerta(
                id_alerta, utilizador_atual["id_user"]
            )
            atualizar_alertas()
            atualizar_estatisticas()

        except Exception as erro:
            messagebox.showerror("Erro", str(erro))


def alterar_notificacoes():
    if utilizador_atual is None:
        return

    try:
        configurar_notificacoes(
            utilizador_atual["id_user"],
            notificacoes.get()
        )
    except Exception as erro:
        notificacoes.set(not notificacoes.get())
        messagebox.showerror("Erro", str(erro))


painel_acoes = ttk.Frame(aba_alertas)
painel_acoes.pack(pady=10)

ttk.Button(
    painel_acoes,
    text="Resolver alerta",
    command=resolver_alerta_selecionado,
    state="disabled" if utilizador_atual is None else "normal"
).pack(side="left", padx=10)

notificacoes = tk.BooleanVar(value=False)

ttk.Checkbutton(
    painel_acoes,
    text="Notificações de prioridade alta",
    variable=notificacoes,
    command=alterar_notificacoes,
    state="disabled" if utilizador_atual is None else "normal"
).pack(side="left", padx=10)

alertas_vistos = None


def verificar_notificacoes():
    global alertas_vistos

    try:
        if utilizador_atual is None:
            return

        verificar_alertas_pendentes()

        dados = consultar_alertas(
            utilizador_atual["codigo_interno"],
            prioridade="Alta"
        )

        ids_atuais = {alerta.id_alerta for alerta in dados}

        if alertas_vistos is not None:
            novos = ids_atuais - alertas_vistos

            if novos and notificacoes.get():
                messagebox.showwarning(
                    "Novos alertas",
                    f"Existem {len(novos)} novos alertas de prioridade alta."
                )

        alertas_vistos = ids_atuais

        atualizar_alertas()
        atualizar_estatisticas()

    except Exception as erro:
        print("Erro ao verificar alertas:", erro)

    finally:
        janela.after(60000, verificar_notificacoes)


janela.after(1000, verificar_notificacoes)


criar_formulario("Receção")

criar_formulario("Venda")

atualizar_estatisticas()

atualizar_alertas()

atualizar_stock()

janela.mainloop()