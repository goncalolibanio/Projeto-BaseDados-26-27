USE TP_BASEDADOS;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @id_user INT;
    DECLARE @idevento INT;
    DECLARE @data_hora DATETIME2(0) = SYSDATETIME();

    -- Criar gestor de teste
    INSERT INTO UTILIZADOR
        (username, hash_pp, perfil, codigo_interno)
    VALUES
        ('teste_gestor', 'hash_teste', 'Gestor', 'LIS01');

    SET @id_user = SCOPE_IDENTITY();

    -- Registar receção
    EXEC dbo.SP_RegistarRecepcao
        @cod_lote = 'BAC-NOR-2026-001',
        @codigo_interno = 'LIS01',
        @id_user = @id_user,
        @data_hora = @data_hora,
        @local = 'Lisboa',
        @latitude = 38.722300,
        @longitude = -9.139300,
        @quant_recebida = 100.000,
        @idevento = @idevento OUTPUT,
        @temperatura = 10.00;

    -- Gerar alerta de nível 3
    EXEC dbo.SP_GerarAlerta
        @cod_lote = 'BAC-NOR-2026-001',
        @ocorrencia = 'AtrasoGrave',
        @motivo = 'Teste de atraso';

    -- Simular um alerta de nível 4
    EXEC dbo.SP_GerarAlerta
        @cod_lote = 'BAC-NOR-2026-001',
        @ocorrencia = 'QuebraFrioGrave',
        @motivo = 'QuebraFrioGrave - teste de estatisticas';

    -- Testar estatísticas gerais
    SELECT *
    FROM dbo.VW_EstatisticasLoja
    WHERE codigo_interno = 'LIS01';

    -- Testar novos lotes
    SELECT *
    FROM dbo.VW_NovosLotesLoja
    WHERE codigo_interno = 'LIS01';

    -- Testar evolução da cadeia de frio
    SELECT *
    FROM dbo.VW_EvolucaoCadeiaFrioLoja
    WHERE codigo_interno = 'LIS01';

    ROLLBACK;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK;

    SELECT ERROR_NUMBER() AS codigo,
           ERROR_MESSAGE() AS mensagem;
END CATCH;