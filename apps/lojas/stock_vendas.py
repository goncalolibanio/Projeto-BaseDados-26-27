from contextlib import closing
from database import obter_conexao


def consultar_stock(codigo_interno):
    with closing(obter_conexao()) as conexao:
        cursor = conexao.cursor()

        cursor.execute("""
            SELECT cod_lote, EAN, produto, categoria,
                   data_validade, estado, stock
            FROM dbo.VW_ProdutosPorLoja
            WHERE codigo_interno = ?
            ORDER BY produto, data_validade
        """, (codigo_interno,))

        return cursor.fetchall()

def registar_recepcao(cod_lote, codigo_interno, id_user,
                     local, latitude, longitude, quantidade,
                     temperatura=None):

    with closing(obter_conexao()) as conexao:
        with conexao:
            cursor = conexao.cursor()

            cursor.execute("""
                SET NOCOUNT ON;

                DECLARE @idevento INT;
                DECLARE @agora DATETIME2(0) = SYSDATETIME();

                EXEC dbo.SP_RegistarRecepcao
                    @cod_lote = ?,
                    @codigo_interno = ?,
                    @id_user = ?,
                    @data_hora = @agora,
                    @local = ?,
                    @latitude = ?,
                    @longitude = ?,
                    @quant_recebida = ?,
                    @temperatura = ?,
                    @idevento = @idevento OUTPUT;

                SELECT @idevento AS idevento;
            """, (cod_lote, codigo_interno, id_user,
                  local, latitude, longitude, quantidade,
                  temperatura))

            return cursor.fetchone()[0]


def registar_venda(cod_lote, codigo_interno, id_user,
                   local, latitude, longitude,
                   quantidade, preco_un):

    with closing(obter_conexao()) as conexao:
        with conexao:
            cursor = conexao.cursor()

            cursor.execute("""
                SET NOCOUNT ON;

                DECLARE @idevento INT;
                DECLARE @agora DATETIME2(0) = SYSDATETIME();

                EXEC dbo.SP_RegistarVenda
                    @cod_lote = ?,
                    @codigo_interno = ?,
                    @id_user = ?,
                    @data_hora = @agora,
                    @local = ?,
                    @latitude = ?,
                    @longitude = ?,
                    @quantidade = ?,
                    @preco_un = ?,
                    @idevento = @idevento OUTPUT;

                SELECT @idevento AS idevento;
            """, (cod_lote, codigo_interno, id_user,
                  local, latitude, longitude,
                  quantidade, preco_un))

            return cursor.fetchone()[0]

if __name__ == "__main__":
    produtos = consultar_stock("LIS01")

    if produtos:
        for produto in produtos:
            print(produto)
    else:
        print("Nao existem produtos registados nesta loja.")