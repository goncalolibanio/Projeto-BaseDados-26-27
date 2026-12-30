USE TP_BASEDADOS;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @i INT = 1;
    DECLARE @motivo NVARCHAR(500);

    -- Gerar 5 alertas para o mesmo fornecedor
    WHILE @i <= 5
    BEGIN
        SET @motivo = 'Alerta de teste ' + CAST(@i AS VARCHAR(10));

        EXEC dbo.SP_GerarAlerta
            @cod_lote = 'BAC-NOR-2026-001',
            @ocorrencia = 'AtrasoGrave',
            @motivo = @motivo;

        SET @i = @i + 1;
    END;

    EXEC dbo.SP_VerificarReincidencia
        @cod_lote = 'BAC-NOR-2026-001';

    -- Com 5 alertas, não deve existir reincidência
    SELECT COUNT(*) AS reincidencia_5
    FROM ALERTA
    WHERE motivo LIKE 'Fornecedor reincidente: 7023113377343%';

    -- Gerar o sexto alerta
    EXEC dbo.SP_GerarAlerta
        @cod_lote = 'BAC-NOR-2026-001',
        @ocorrencia = 'AtrasoGrave',
        @motivo = 'Alerta de teste 6';

    EXEC dbo.SP_VerificarReincidencia
        @cod_lote = 'BAC-NOR-2026-001';

    -- Repetir para verificar que não cria duplicados
    EXEC dbo.SP_VerificarReincidencia
        @cod_lote = 'BAC-NOR-2026-001';

    -- Consultar resultado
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