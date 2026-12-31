import tkinter as tk
from tkinter import ttk, messagebox, filedialog, simpledialog
from datetime import datetime, date
from decimal import Decimal
from apps.login import pedir_login
from apps.database import terminar_sessao_sql
from apps.operador.servicos import *
from apps.operador.importacao import *

def formulario_lote():
    nova = tk.Toplevel(janela)
    nova.title("Registar lote")
    nova.geometry("450x450")

    campos = [
        "Código do lote",
        "EAN",
        "Data de produção (AAAA-MM-DD)",
        "Data de validade (AAAA-MM-DD)",
        "Quantidade inicial",
        "País de origem (ISO)"
    ]

    entradas = {}

    for campo in campos:
        ttk.Label(nova, text=campo).pack(pady=3)

        entrada = ttk.Entry(nova, width=35)
        entrada.pack(pady=3)
        entradas[campo] = entrada

    def guardar():
        try:
            valores = [entradas[c].get().strip() for c in campos]

            if not all(valores):
                raise ValueError("Preenche todos os campos.")

            registar_lote(
                valores[0],
                valores[1],
                date.fromisoformat(valores[2]),
                date.fromisoformat(valores[3]),
                Decimal(valores[4]),
                valores[5].upper()
            )

            messagebox.showinfo("Sucesso", "Lote registado.")
            nova.destroy()

        except Exception as erro:
            messagebox.showerror("Erro", str(erro))

    ttk.Button(nova, text="Registar lote",
               command=guardar).pack(pady=15)


def formulario_evento():
    nova = tk.Toplevel(janela)
    nova.title("Registar evento")
    nova.geometry("650x620")

    campos = [
        "Código do lote",
        "Tipo",
        "Data e hora",
        "Local",
        "Latitude",
        "Longitude",
        "Temperatura",
        "Origem do transporte",
        "Destino do transporte",
        "Motivo da correção",
        "ID do evento corrigido",
        "Observações"
    ]

    tipos = [
        "Captura", "Producao", "Transformacao",
        "Transporte", "Recepcao", "Armazenamento",
        "Embalamento", "Expedicao", "Recolha",
        "Correcao"
    ]

    entradas = {}

    for i, campo in enumerate(campos):
        ttk.Label(nova, text=campo).grid(
            row=i, column=0, padx=15, pady=8, sticky="w"
        )

        if campo == "Tipo":
            entrada = ttk.Combobox(
                nova, values=tipos, state="readonly", width=33
            )
            entrada.current(0)
        else:
            entrada = ttk.Entry(nova, width=35)

        entrada.grid(row=i, column=1, padx=15, pady=8)
        entradas[campo] = entrada

    entradas["Data e hora"].insert(
        0, datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    )

    def obter(campo):
        return entradas[campo].get().strip() or None

    def guardar():
        try:
            idevento = registar_evento(
                cod_lote=obter("Código do lote"),
                tipo=obter("Tipo"),
                data_hora=datetime.fromisoformat(obter("Data e hora")),
                local=obter("Local"),
                latitude=Decimal(obter("Latitude")),
                longitude=Decimal(obter("Longitude")),
                temperatura=Decimal(obter("Temperatura"))
                    if obter("Temperatura") else None,
                origem=obter("Origem do transporte"),
                destino=obter("Destino do transporte"),
                motivo=obter("Motivo da correção"),
                observacoes=obter("Observações"),
                evento_corrigido=int(obter("ID do evento corrigido"))
                    if obter("ID do evento corrigido") else None
            )

            messagebox.showinfo(
                "Sucesso", f"Evento registado. ID: {idevento}"
            )
            nova.destroy()

        except Exception as erro:
            messagebox.showerror("Erro", str(erro))

    ttk.Button(
        nova, text="Registar evento", command=guardar
    ).grid(row=len(campos), columnspan=2, pady=15)


def formulario_documento():
    try:
        idevento = simpledialog.askinteger(
            "Documento", "ID do evento:"
        )

        if idevento is None:
            return

        dados = []

        for campo in [
            "Tipo de documento",
            "Referência",
            "Data de emissão (AAAA-MM-DD)",
            "Entidade emissora"
        ]:
            valor = simpledialog.askstring("Documento", campo)

            if not valor or not valor.strip():
                return

            dados.append(valor.strip())

        caminho = filedialog.askopenfilename(
            title="Selecionar documento"
        )

        if not caminho:
            return

        associar_documento(
            idevento, dados[0], dados[1],
            date.fromisoformat(dados[2]),
            dados[3], caminho
        )

        messagebox.showinfo("Sucesso", "Documento associado.")

    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


def importar_csv():
    caminho = filedialog.askopenfilename(
        title="Selecionar ficheiro CSV",
        filetypes=[("Ficheiros CSV", "*.csv")]
    )

    if not caminho:
        return

    try:
        validos, erros = validar_csv(caminho)

        nova = tk.Toplevel(janela)
        nova.title("Validação de CSV")
        nova.geometry("900x500")

        ttk.Label(
            nova,
            text=f"Eventos válidos: {len(validos)} | "
                 f"Linhas com erros: {len(erros)}"
        ).pack(pady=15)

        relatorio = tk.Text(nova, wrap="word")
        relatorio.pack(fill="both", expand=True, padx=20, pady=10)

        for linha, erro in erros:
            relatorio.insert("end", f"Linha {linha}: {erro}\n\n")

        relatorio.configure(state="disabled")

        if not erros and validos:

            def confirmar():
                try:
                    total = importar_eventos(validos)

                    messagebox.showinfo(
                        "Sucesso",
                        f"{total} eventos importados."
                    )

                    nova.destroy()

                except Exception as erro:
                    messagebox.showerror("Erro", str(erro))

            ttk.Button(
                nova,
                text="Confirmar importação",
                command=confirmar
            ).pack(pady=10)
            
    except Exception as erro:
        messagebox.showerror("Erro", str(erro))


janela = tk.Tk()
janela.withdraw()

sessao = pedir_login(janela, ["Operador"])

if sessao is None:
    janela.destroy()
else:
    id_user, perfil = sessao

    janela.title("Sistema de Rastreabilidade - Operador")
    janela.geometry("1000x600")

    ttk.Label(
        janela,
        text="Gestão da Cadeia de Fornecimento",
        font=("Arial", 22)
    ).pack(pady=25)

    ttk.Button(
        janela, text="Registar lote",
        command=formulario_lote
    ).pack(pady=10)

    ttk.Button(
        janela, text="Registar evento ou correção",
        command=formulario_evento
    ).pack(pady=10)

    ttk.Button(
        janela,
        text="Associar documento",
        command=formulario_documento
    ).pack(pady=10)

    ttk.Button(
        janela,
        text="Importar eventos CSV",
        command=importar_csv
    ).pack(pady=10)

    def sair():
        terminar_sessao_sql()
        janela.destroy()

    janela.protocol("WM_DELETE_WINDOW", sair)
    janela.deiconify()
    janela.mainloop()