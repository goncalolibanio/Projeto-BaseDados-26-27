USE TP_BASEDADOS;
GO

CREATE OR ALTER PROCEDURE dbo.SP_RegistarLote
    @cod_lote VARCHAR(30),
    @EAN CHAR(13),
    @data_prod DATE,
    @data_validade DATE,
    @quant_inicial DECIMAL(12,3),
    @origem_pais CHAR(2)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @GLN CHAR(13);

    SELECT @GLN = GLN
    FROM dbo.UTILIZADOR
    WHERE username = ORIGINAL_LOGIN()
      AND perfil = 'Operador';

    IF @GLN IS NULL
        THROW 50501, 'Utilizador sem permissao.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM dbo.PRODUTO WHERE EAN = @EAN
    )
        THROW 50502, 'Produto inexistente.', 1;

    IF EXISTS (
        SELECT 1 FROM dbo.LOTE WHERE cod_lote = @cod_lote
    )
        THROW 50503, 'Codigo de lote ja existente.', 1;

    IF @quant_inicial <= 0
        THROW 50504, 'Quantidade invalida.', 1;

    IF @data_validade < @data_prod
        THROW 50505, 'Data de validade invalida.', 1;

    INSERT INTO dbo.LOTE (
        cod_lote, EAN, data_prod, data_validade,
        quant_inicial, origem_pais, GLN
    )
    VALUES (
        @cod_lote, @EAN, @data_prod, @data_validade,
        @quant_inicial, @origem_pais, @GLN
    );
END;
GO

GRANT EXECUTE ON dbo.SP_RegistarLote TO role_operador;
GO

CREATE OR ALTER PROCEDURE dbo.SP_AssociarDocumento
    @idevento INT,
    @tipo NVARCHAR(80),
    @ref VARCHAR(100),
    @data_emissao DATE,
    @entidade_emissora NVARCHAR(150),
    @hash_ficheiro CHAR(64)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.EVENTO E
        JOIN dbo.UTILIZADOR U ON E.GLN = U.GLN
        WHERE E.idevento = @idevento
          AND U.username = ORIGINAL_LOGIN()
          AND U.perfil = 'Operador'
    )
        THROW 50506, 'Evento inexistente ou sem permissao.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.DOCUMENTO (
            tipo, ref, data_emissao,
            entidade_emissora, hash_ficheiro
        )
        VALUES (
            @tipo, @ref, @data_emissao,
            @entidade_emissora, @hash_ficheiro
        );

        DECLARE @id_documento INT = SCOPE_IDENTITY();

        INSERT INTO dbo.ACOMPANHADO_POR (
            idevento, id_documento
        )
        VALUES (@idevento, @id_documento);

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO

GRANT EXECUTE ON dbo.SP_AssociarDocumento TO role_operador;
GO

CREATE OR ALTER VIEW dbo.VW_OperadorLotes AS
SELECT cod_lote, EAN, GLN, data_prod, data_validade
FROM dbo.LOTE;
GO

CREATE OR ALTER VIEW dbo.VW_OperadorEmpresas AS
SELECT GLN, nome, tipo
FROM dbo.EMPRESA;
GO

CREATE OR ALTER VIEW dbo.VW_OperadorEventos AS
SELECT idevento, cod_lote, ordem_no_lote,
       data_hora, tipo, GLN
FROM dbo.EVENTO;
GO

GRANT SELECT ON dbo.VW_OperadorLotes TO role_operador;
GRANT SELECT ON dbo.VW_OperadorEmpresas TO role_operador;
GRANT SELECT ON dbo.VW_OperadorEventos TO role_operador;
GO

CREATE OR ALTER PROCEDURE dbo.SP_ImportarEvento
    @cod_lote VARCHAR(30),
    @ordem INT,
    @tipo VARCHAR(30),
    @data_hora DATETIME2(0),
    @GLN CHAR(13),
    @local NVARCHAR(250),
    @latitude DECIMAL(9,6),
    @longitude DECIMAL(9,6),
    @temperatura DECIMAL(5,2),
    @origem NVARCHAR(150),
    @destino NVARCHAR(150),
    @ordem_corrigida INT,
    @observacoes NVARCHAR(500),
    @documento_tipo NVARCHAR(80),
    @documento_ref VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @id_user INT;
    DECLARE @idevento INT;
    DECLARE @corrigido INT;
    DECLARE @motivo NVARCHAR(500);
    DECLARE @id_documento INT;

    SELECT @id_user = id_user
    FROM dbo.UTILIZADOR
    WHERE username = ORIGINAL_LOGIN()
      AND perfil = 'Operador'
      AND GLN = @GLN;

    IF @id_user IS NULL
        THROW 50507, 'Operador sem permissao.', 1;

    IF @tipo = 'Venda'
        THROW 50508, 'Venda reservada a gestores.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (
            SELECT 1 FROM dbo.LOTE WITH (UPDLOCK, HOLDLOCK)
            WHERE cod_lote = @cod_lote
        )
            THROW 50509, 'Lote inexistente.', 1;

        IF @ordem <> (
            SELECT ISNULL(MAX(ordem_no_lote), 0) + 1
            FROM dbo.EVENTO
            WHERE cod_lote = @cod_lote
        )
            THROW 50510, 'Ordem invalida.', 1;

        IF @tipo = 'Correcao'
        BEGIN
            SELECT @corrigido = idevento
            FROM dbo.EVENTO
            WHERE cod_lote = @cod_lote
              AND ordem_no_lote = @ordem_corrigida;

            SET @motivo = @observacoes;
        END;

        EXEC dbo.SP_RegistarEvento
            @cod_lote = @cod_lote,
            @tipo = @tipo,
            @data_hora = @data_hora,
            @local = @local,
            @latitude = @latitude,
            @longitude = @longitude,
            @temperatura = @temperatura,
            @id_user = @id_user,
            @GLN = @GLN,
            @origem_transporte = @origem,
            @destino_transporte = @destino,
            @motivo_correcao = @motivo,
            @observacoes = @observacoes,
            @id_evento_corrigido = @corrigido,
            @idevento = @idevento OUTPUT;

        IF @documento_tipo IS NOT NULL
           OR @documento_ref IS NOT NULL
        BEGIN
            IF (
                SELECT COUNT(*)
                FROM dbo.DOCUMENTO
                WHERE tipo = @documento_tipo
                  AND ref = @documento_ref
            ) <> 1
                THROW 50511, 'Documento inexistente ou ambiguo.', 1;

            SELECT @id_documento = id_documento
            FROM dbo.DOCUMENTO
            WHERE tipo = @documento_tipo
              AND ref = @documento_ref;

            INSERT INTO dbo.ACOMPANHADO_POR
            VALUES (@idevento, @id_documento);
        END;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO

GRANT EXECUTE ON dbo.SP_ImportarEvento TO role_operador;
GO