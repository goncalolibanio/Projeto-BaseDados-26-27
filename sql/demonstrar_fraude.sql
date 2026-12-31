USE TP_BASEDADOS_TESTE;
GO

CREATE OR ALTER PROCEDURE dbo.SP_DemonstrarFraude
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF DB_NAME() <> 'TP_BASEDADOS_TESTE'
        THROW 50501, 'Base de dados incorreta.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DISABLE TRIGGER dbo.TR_ProtegerEvento ON dbo.EVENTO;

        UPDATE dbo.EVENTO
        SET local = N'Local adulterado - teste'
        WHERE cod_lote = 'BAC-NOR-2026-001'
          AND ordem_no_lote = 1;

        IF @@ROWCOUNT <> 1
            THROW 50502, 'Evento de teste inexistente.', 1;

        DECLARE @resultado VARCHAR(20);
        DECLARE @ponto_falha INT;

        EXEC dbo.SP_VerificarCadeiaLote
            @cod_lote = 'BAC-NOR-2026-001',
            @resultado = @resultado OUTPUT,
            @ponto_falha = @ponto_falha OUTPUT;

        ROLLBACK TRANSACTION;

        SELECT @resultado AS resultado,
               @ponto_falha AS ponto_falha;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO

IF USER_ID('administrador_teste') IS NULL
    CREATE USER administrador_teste FOR LOGIN administrador_teste;
GO

GRANT EXECUTE ON dbo.SP_DemonstrarFraude TO administrador_teste;
GO