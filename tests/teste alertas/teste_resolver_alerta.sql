USE TP_BASEDADOS;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @id_user INT;
    DECLARE @id_alerta INT;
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

    -- Gerar alerta de teste
    EXEC dbo.SP_GerarAlerta
        @cod_lote = 'BAC-NOR-2026-001',
        @ocorrencia = 'ValidadeProxima',
        @motivo = 'Teste de resolucao de alerta';

    SELECT @id_alerta = id_alerta
    FROM ALERTA
    WHERE cod_lote = 'BAC-NOR-2026-001'
      AND motivo = 'Teste de resolucao de alerta';

    -- Resolver alerta
    EXEC dbo.SP_ResolverAlerta
        @id_alerta = @id_alerta,
        @id_user = @id_user;

    -- Verificar histórico
    SELECT *
    FROM HISTORICOALERTA
    WHERE id_alerta = @id_alerta
    ORDER BY id_mudanca;

    ROLLBACK;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK;

    SELECT ERROR_NUMBER() AS codigo,
           ERROR_MESSAGE() AS mensagem;
END CATCH;