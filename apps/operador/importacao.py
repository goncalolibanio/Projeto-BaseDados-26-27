import csv
from datetime import datetime
from decimal import Decimal
from apps.database import conectar_sessao as conectar


TIPOS_VALIDOS = {
    "Captura", "Producao", "Transformacao",
    "Transporte", "Recepcao", "Armazenamento",
    "Embalamento", "Expedicao", "Recolha", "Correcao"
}


def validar_csv(caminho):
    erros = []
    eventos_validos = []

    conexao = conectar()

    try:
        cursor = conexao.cursor()

        cursor.execute("SELECT cod_lote FROM dbo.VW_OperadorLotes")
        lotes = {r[0] for r in cursor.fetchall()}

        cursor.execute("SELECT GLN FROM dbo.VW_OperadorEmpresas")
        empresas = {r[0].strip() for r in cursor.fetchall()}

        cursor.execute("""
            SELECT GLN FROM dbo.VW_UtilizadorAutenticado
        """)
        gln_operador = cursor.fetchone()[0].strip()

        cursor.execute("""
            SELECT cod_lote, ordem_no_lote, data_hora
            FROM dbo.VW_OperadorEventos
            ORDER BY cod_lote, ordem_no_lote
        """)

        ultimos = {}

        for lote, ordem, data in cursor.fetchall():
            ultimos[lote] = (ordem, data)

    finally:
        conexao.close()

    with open(caminho, encoding="utf-8-sig", newline="") as f:
        leitor = csv.DictReader(f, delimiter=";")

        obrigatorios = {
            "codigo_lote", "ordem", "tipo_evento",
            "data_hora", "gln_entidade", "localizacao",
            "latitude", "longitude", "temperatura",
            "documento_tipo", "documento_ref",
            "ordem_corrigida", "observacoes"
        }

        if not obrigatorios.issubset(leitor.fieldnames or []):
            raise ValueError("Estrutura CSV inválida.")

        for numero, linha in enumerate(leitor, start=2):

            problemas = []

            lote = linha["codigo_lote"]
            tipo = linha["tipo_evento"]
            gln = linha["gln_entidade"]

            if lote not in lotes:
                problemas.append("Lote inexistente")

            if tipo not in TIPOS_VALIDOS:
                problemas.append("Tipo de evento inválido")

            if gln not in empresas:
                problemas.append("GLN inexistente")
            elif gln != gln_operador:
                problemas.append("Empresa não autorizada")

            ultima_ordem, ultima_data = ultimos.get(lote, (0, None))

            try:
                ordem = int(linha["ordem"])

                if ordem != ultima_ordem + 1:
                    problemas.append("Ordem do evento inválida")

            except (ValueError, TypeError):
                problemas.append("Ordem inválida")

            try:
                data = datetime.fromisoformat(linha["data_hora"])

                if data.tzinfo is not None:
                    raise ValueError()

                if ultima_data and data < ultima_data:
                    problemas.append("Data anterior ao último evento")

            except (ValueError, TypeError):
                problemas.append("Data e hora inválidas")

            try:
                latitude = Decimal(linha["latitude"])
                longitude = Decimal(linha["longitude"])

                if not -90 <= latitude <= 90:
                    problemas.append("Latitude fora dos limites")

                if not -180 <= longitude <= 180:
                    problemas.append("Longitude fora dos limites")

            except Exception:
                problemas.append("Coordenadas inválidas")

            try:
                if linha["temperatura"]:
                    temperatura = Decimal(linha["temperatura"])

                    if not temperatura.is_finite() or abs(temperatura) > Decimal("999.99"):
                        problemas.append("Temperatura inválida")

            except Exception:
                problemas.append("Temperatura inválida")

            if not linha["localizacao"]:
                problemas.append("Localização obrigatória")

            if tipo == "Correcao":
                if not linha["ordem_corrigida"]:
                    problemas.append("Evento a corrigir não indicado")

                if not linha["observacoes"]:
                    problemas.append("Motivo da correção em falta")

            if tipo == "Transporte" and "→" not in (linha["observacoes"] or ""):
                problemas.append("Origem e destino não indicados")

            if problemas:
                erros.append((numero, "; ".join(problemas)))

            else:
                eventos_validos.append(linha)
                ultimos[lote] = (ordem, data)

    return eventos_validos, erros

def importar_eventos(eventos):
    conexao = conectar()

    try:
        cursor = conexao.cursor()

        for numero, linha in enumerate(eventos, start=2):

            origem = None
            destino = None

            if linha["tipo_evento"] == "Transporte":
                origem, destino = (
                    parte.strip()
                    for parte in linha["observacoes"].split("→", 1)
                )

            try:
                cursor.execute("""
                    EXEC dbo.SP_ImportarEvento
                        @cod_lote = ?,
                        @ordem = ?,
                        @tipo = ?,
                        @data_hora = ?,
                        @GLN = ?,
                        @local = ?,
                        @latitude = ?,
                        @longitude = ?,
                        @temperatura = ?,
                        @origem = ?,
                        @destino = ?,
                        @ordem_corrigida = ?,
                        @observacoes = ?,
                        @documento_tipo = ?,
                        @documento_ref = ?
                """,
                    linha["codigo_lote"],
                    int(linha["ordem"]),
                    linha["tipo_evento"],
                    datetime.fromisoformat(linha["data_hora"]),
                    linha["gln_entidade"],
                    linha["localizacao"],
                    Decimal(linha["latitude"]),
                    Decimal(linha["longitude"]),
                    Decimal(linha["temperatura"])
                        if linha["temperatura"] else None,
                    origem,
                    destino,
                    int(linha["ordem_corrigida"])
                        if linha["ordem_corrigida"] else None,
                    linha["observacoes"] or None,
                    linha["documento_tipo"] or None,
                    linha["documento_ref"] or None
                )

            except Exception as erro:
                raise ValueError(f"Linha {numero}: {erro}") from erro

        conexao.commit()
        return len(eventos)

    except Exception:
        conexao.rollback()
        raise

    finally:
        conexao.close()