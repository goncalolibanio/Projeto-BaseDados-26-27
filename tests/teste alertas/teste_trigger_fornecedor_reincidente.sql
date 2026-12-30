USE TP_BASEDADOS;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @i INT = 1;
    DECLARE @motivo NVARCHAR(500);

    WHILE @i <= 6
    BEGIN
        SET @motivo = 'Alerta automatico de teste '
            + CAST(@i AS VARCHAR(10));

        EXEC dbo.SP_GerarAlerta
            @cod_lote = 'BAC-NOR-2026-001',
            @ocorrencia = 'AtrasoGrave',
            @motivo = @motivo;

        SET @i = @i + 1;
    END;

    -- Verificar alerta criado automaticamente
    SELECT A.*, H.estado
    FROM ALERTA A
    JOIN HISTORICOALERTA H ON A.id_alerta = H.id_alerta
    WHERE A.motivo LIKE 'Fornecedor reincidente: 7023113377343%';

    ROLLBACK;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK;

    SELECT ERROR_NUMBER() AS codigo,
           ERROR_MESSAGE() AS mensagem;
END CATCH;