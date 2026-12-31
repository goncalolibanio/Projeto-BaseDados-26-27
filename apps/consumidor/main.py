import tkinter as tk
from tkinter import ttk, messagebox
from apps.consumidor.servicos import *
from apps.login import pedir_login
from matplotlib.figure import Figure
from matplotlib.backends.backend_tkagg import FigureCanvasTkAgg
from matplotlib.ticker import MaxNLocator


def pesquisar():
    tabela.delete(*tabela.get_children())

    try:
        resultados = pesquisar_lotes(entrada.get().strip())

        for lote in resultados:
            tabela.insert("", "end", values=tuple(lote))

        if not resultados:
            messagebox.showinfo("Pesquisa", "Nenhum lote encontrado.")

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def verificar_cadeia(cod_lote):
    try:
        resultado = validar_cadeia(cod_lote, id_user)

        if resultado.resultado == "Valida":
            messagebox.showinfo("BookLedger", "A cadeia é válida.")
        else:
            messagebox.showwarning(
                "BookLedger",
                f"Cadeia comprometida no evento nº {resultado.ponto_falha}."
            )

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def mostrar_certificacoes(cod_lote):
    try:
        certificacoes = consultar_certificacoes(cod_lote)

        nova = tk.Toplevel(janela)
        nova.title(f"Certificações - {cod_lote}")
        nova.geometry("1000x400")

        colunas = (
            "Empresa", "Certificação", "Organismo emissor",
            "Número", "Validade"
        )

        lista = ttk.Treeview(nova, columns=colunas, show="headings")

        for coluna in colunas:
            lista.heading(coluna, text=coluna)
            lista.column(coluna, width=180)

        for registo in certificacoes:
            valores = tuple("-" if v is None else v for v in registo)
            lista.insert("", "end", values=valores)

        lista.pack(fill="both", expand=True, padx=20, pady=20)

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def mostrar_eventos(evento):
    selecionado = tabela.selection()

    if not selecionado:
        return

    cod_lote = tabela.item(selecionado[0], "values")[0]

    try:
        eventos = consultar_eventos(cod_lote)

        nova_janela = tk.Toplevel(janela)
        nova_janela.title(f"Percurso - {cod_lote}")
        nova_janela.geometry("1000x500")

        colunas = ("Tipo", "Data e hora", "Local", "Temperatura", "Responsável")

        lista = ttk.Treeview(nova_janela, columns=colunas, show="headings")

        larguras = (140, 165, 300, 115, 250)

        for coluna, largura in zip(colunas, larguras):
            lista.heading(coluna, text=coluna)
            lista.column(coluna, width=largura, stretch=False)

        for registo in eventos:
            valores = tuple("-" if v is None else v for v in registo)
            lista.insert("", "end", values=valores)

        ttk.Button(
            nova_janela,
            text="Validar cadeia",
            command=lambda: verificar_cadeia(cod_lote)
        ).pack(pady=5) 

        ttk.Button(
            nova_janela,
            text="Consultar certificações",
            command=lambda: mostrar_certificacoes(cod_lote)
        ).pack(pady=5)

        lista.pack(fill="both", expand=True, padx=20, pady=20)

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def validar_global():
    try:
        resultados = validar_todas_cadeias(id_user)

        validas = sum(r.resultado == "Valida" for r in resultados)
        comprometidas = sum(r.resultado == "Comprometida" for r in resultados)

        messagebox.showinfo(
            "Validação global",
            f"Total: {len(resultados)}\n"
            f"Cadeias válidas: {validas}\n"
            f"Cadeias comprometidas: {comprometidas}"
        )

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def mostrar_auditoria():
    try:
        resultados = consultar_auditoria()

        nova = tk.Toplevel(janela)
        nova.title("Auditoria de validações")
        nova.geometry("1200x500")

        colunas = (
            "Pedido", "Data e hora", "Utilizador",
            "Âmbito", "Lote", "Resultado", "Ponto de falha"
        )

        lista = ttk.Treeview(nova, columns=colunas, show="headings")

        for coluna in colunas:
            lista.heading(coluna, text=coluna)
            lista.column(coluna, width=160)

        for registo in resultados:
            valores = tuple("-" if v is None else v for v in registo)
            lista.insert("", "end", values=valores)

        lista.pack(fill="both", expand=True, padx=20, pady=20)

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def mostrar_fraude():
    try:
        resultado = demonstrar_fraude()

        if resultado.resultado == "Comprometida":
            messagebox.showwarning(
                "Demonstração de fraude",
                f"Fraude detetada!\n"
                f"Evento adulterado: {resultado.ponto_falha}\n\n"
                "A alteração foi revertida."
            )
        else:
            messagebox.showerror("Fraude", "A adulteração não foi detetada.")

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def mostrar_grafico_frio():
    try:
        dados = consultar_quebras_frio()

        nova = tk.Toplevel(janela)
        nova.title("Evolução das quebras da cadeia de frio")
        nova.geometry("800x500")

        figura = Figure(figsize=(8, 5), dpi=100)
        eixo = figura.add_subplot(111)

        if dados:
            meses = [registo[0].strftime("%m/%Y") for registo in dados]
            totais = [registo[1] for registo in dados]

            eixo.bar(meses, totais, color="#306998")
            eixo.set_xlabel("Mês")
            eixo.set_ylabel("Número de ocorrências")
            eixo.yaxis.set_major_locator(MaxNLocator(integer=True))
            eixo.grid(axis="y", alpha=0.25)

        else:
            eixo.text(
                0.5, 0.5,
                "Sem quebras da cadeia de frio registadas.",
                ha="center",
                va="center",
                transform=eixo.transAxes
            )
            eixo.set_axis_off()

        eixo.set_title("Evolução mensal das quebras da cadeia de frio")
        figura.tight_layout()

        canvas = FigureCanvasTkAgg(figura, master=nova)
        canvas.draw()
        canvas.get_tk_widget().pack(fill="both", expand=True)

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def mostrar_estatisticas():
    try:
        dados = consultar_estatisticas()

        nova = tk.Toplevel(janela)
        nova.title("Estatísticas globais")
        nova.geometry("600x520")

        indicadores = [
            ("Total de lotes", dados.total_lotes),
            ("Alertas graves", dados.alertas_graves),
            ("Alertas críticos", dados.alertas_criticos),
            ("Validade inferior a 7 dias", dados.validade_proxima),
            ("Cadeias válidas", dados.cadeias_validas),
            ("Cadeias comprometidas", dados.cadeias_comprometidas),
            ("Lotes em transporte há mais de 48h", dados.transportes_atrasados)
        ]

        for i, (nome, valor) in enumerate(indicadores):
            ttk.Label(nova, text=nome).grid(
                row=i, column=0, padx=30, pady=15, sticky="w"
            )

            ttk.Label(nova, text=valor, font=("Arial", 16, "bold")).grid(
                row=i, column=1, padx=30
            )

        ttk.Button(
            nova,
            text="Novos lotes por fornecedor e país",
            command=mostrar_novos_lotes
        ).grid(row=7, column=0, columnspan=2, pady=15)

        ttk.Button(
            nova,
            text="Evolução das quebras da cadeia de frio",
            command=mostrar_grafico_frio
        ).grid(row=8, column=0, columnspan=2, pady=5)

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))



def mostrar_novos_lotes():
    try:
        resultados = consultar_novos_lotes()

        nova = tk.Toplevel(janela)
        nova.title("Novos lotes no último mês")
        nova.geometry("800x400")

        colunas = ("Fornecedor", "País de origem", "Total")

        lista = ttk.Treeview(nova, columns=colunas, show="headings")

        for coluna in colunas:
            lista.heading(coluna, text=coluna)
            lista.column(coluna, width=240)

        for registo in resultados:
            lista.insert("", "end", values=tuple(registo))

        lista.pack(fill="both", expand=True, padx=20, pady=20)

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def formulario_alterar_perfil(janela_gestao, lista):
    selecionado = lista.selection()

    if not selecionado:
        messagebox.showwarning("Aviso", "Selecione um utilizador.")
        return

    valores = lista.item(selecionado[0], "values")
    id_alvo = int(valores[0])

    if id_alvo == id_user:
        messagebox.showwarning("Aviso", "Não pode alterar o próprio perfil.")
        return

    nova = tk.Toplevel(janela_gestao)
    nova.title("Alterar perfil")
    nova.geometry("400x300")

    ttk.Label(nova, text=valores[1]).pack(pady=10)

    ttk.Label(nova, text="Perfil").pack()
    perfil_novo = ttk.Combobox(
        nova,
        values=["Administrador", "Consumidor", "Operador", "Gestor"],
        state="readonly"
    )
    perfil_novo.set(valores[2])
    perfil_novo.pack()

    ttk.Label(nova, text="GLN").pack(pady=5)
    gln = ttk.Entry(nova)
    gln.insert(0, "" if valores[3] == "-" else valores[3])
    gln.pack()

    ttk.Label(nova, text="Loja").pack(pady=5)
    loja = ttk.Entry(nova)
    loja.insert(0, "" if valores[4] == "-" else valores[4])
    loja.pack()

    def guardar():
        try:
            alterar_perfil(
                id_alvo,
                perfil_novo.get(),
                gln.get().strip() or None,
                loja.get().strip() or None
            )

            messagebox.showinfo("Sucesso", "Perfil alterado.")
            nova.destroy()
            janela_gestao.destroy()
            mostrar_utilizadores()

        except Exception as erro:
            messagebox.showerror("Erro", str(erro))

    ttk.Button(nova, text="Guardar", command=guardar).pack(pady=15)


def formulario_redefinir_password(lista):
    selecionado = lista.selection()

    if not selecionado:
        messagebox.showwarning("Aviso", "Selecione um utilizador.")
        return

    valores = lista.item(selecionado[0], "values")

    nova = tk.Toplevel(janela)
    nova.title("Redefinir palavra-passe")
    nova.geometry("400x250")

    ttk.Label(nova, text=valores[1]).pack(pady=10)

    ttk.Label(nova, text="Nova palavra-passe").pack()
    password = ttk.Entry(nova, show="*")
    password.pack(pady=5)

    ttk.Label(nova, text="Confirmar palavra-passe").pack()
    confirmacao = ttk.Entry(nova, show="*")
    confirmacao.pack(pady=5)

    def guardar():
        if password.get() != confirmacao.get():
            messagebox.showwarning("Aviso", "As palavras-passe não coincidem.")
            return

        try:
            redefinir_password(int(valores[0]), password.get())
            messagebox.showinfo("Sucesso", "Palavra-passe redefinida.")
            nova.destroy()

        except Exception as erro:
            messagebox.showerror("Erro", str(erro))

    ttk.Button(nova, text="Guardar", command=guardar).pack(pady=15)


def mostrar_utilizadores():
    try:
        utilizadores = consultar_utilizadores()

        nova = tk.Toplevel(janela)
        nova.title("Gestão de utilizadores")
        nova.geometry("1000x500")

        colunas = ("ID", "Username", "Perfil", "GLN", "Loja")

        lista = ttk.Treeview(nova, columns=colunas, show="headings")

        for coluna in colunas:
            lista.heading(coluna, text=coluna)
            lista.column(coluna, width=180)

        for registo in utilizadores:
            valores = tuple("-" if v is None else v for v in registo)
            lista.insert("", "end", values=valores)

        ttk.Button(
            nova,
            text="Alterar perfil",
            command=lambda: formulario_alterar_perfil(nova, lista)
        ).pack(pady=5)

        ttk.Button(
            nova,
            text="Novo utilizador",
            command=lambda: formulario_utilizador(nova)
        ).pack(pady=10)

        ttk.Button(
            nova,
            text="Redefinir palavra-passe",
            command=lambda: formulario_redefinir_password(lista)
        ).pack(pady=5)

        lista.pack(fill="both", expand=True, padx=20, pady=20)

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def formulario_utilizador(janela_gestao):
    nova = tk.Toplevel(janela_gestao)
    nova.title("Criar utilizador")
    nova.geometry("400x400")

    campos = {}

    for nome in ("Username", "Palavra-passe", "Perfil", "GLN", "Loja"):
        ttk.Label(nova, text=nome).pack(pady=5)

        if nome == "Perfil":
            entrada = ttk.Combobox(
                nova,
                values=["Administrador", "Consumidor", "Operador", "Gestor"],
                state="readonly"
            )
        else:
            entrada = ttk.Entry(
                nova, show="*" if nome == "Palavra-passe" else ""
            )

        entrada.pack()
        campos[nome] = entrada

    def guardar():
        try:
            criar_utilizador(
                campos["Username"].get(),
                campos["Palavra-passe"].get(),
                campos["Perfil"].get(),
                campos["GLN"].get().strip() or None,
                campos["Loja"].get().strip() or None
            )

            messagebox.showinfo("Sucesso", "Utilizador criado.")
            nova.destroy()
            janela_gestao.destroy()
            mostrar_utilizadores()

        except Exception as erro:
            messagebox.showerror("Erro", str(erro))

    ttk.Button(nova, text="Criar utilizador", command=guardar).pack(pady=15)


janela = tk.Tk()
janela.title("Sistema de Rastreabilidade - Consumidor")
janela.geometry("1000x500")

ttk.Label(janela, text="Rastreabilidade de Produtos",
          font=("Arial", 22)).pack(pady=20)

ttk.Label(janela, text="Introduza o código do lote ou EAN:").pack()

entrada = ttk.Entry(janela, width=40)
entrada.pack(pady=10)

ttk.Button(janela, text="Pesquisar", command=pesquisar).pack(pady=10)

colunas = ("Lote", "Produto", "Origem", "Produção", "Validade")

tabela = ttk.Treeview(janela, columns=colunas, show="headings")

for coluna in colunas:
    tabela.heading(coluna, text=coluna)
    tabela.column(coluna, width=180)

tabela.pack(fill="both", expand=True, padx=20, pady=20)

tabela.bind("<Double-1>", mostrar_eventos)

janela.withdraw()

sessao = pedir_login(janela, ["Consumidor", "Administrador"])

if sessao:
    id_user, perfil = sessao

    if perfil == "Administrador":
        ttk.Button(
            janela,
            text="Validar todas as cadeias",
            command=validar_global
        ).pack(pady=5, before=tabela)

        ttk.Button(
            janela,
            text="Consultar auditoria",
            command=mostrar_auditoria
        ).pack(pady=5, before=tabela)

        ttk.Button(
            janela,
            text="Demonstrar fraude",
            command=mostrar_fraude
        ).pack(pady=5, before=tabela)

        ttk.Button(
            janela,
            text="Estatísticas globais",
            command=mostrar_estatisticas
        ).pack(pady=5, before=tabela)

        ttk.Button(
            janela,
            text="Gerir utilizadores",
            command=mostrar_utilizadores
        ).pack(pady=5, before=tabela)

    janela.deiconify()
    janela.mainloop()
else:
    janela.destroy()