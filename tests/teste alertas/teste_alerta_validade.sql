USE TP_BASEDADOS;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @id_user INT;
    DECLARE @idevento INT;
    DECLARE @data_hora DATETIME2(0) = SYSDATETIME();
    DECLARE @data_referencia DATE;

    -- Criar gestor de teste
    INSERT INTO UTILIZADOR
        (username, hash_pp, perfil, codigo_interno)
    VALUES
        ('teste_gestor', 'hash_teste', 'Gestor', 'LIS01');

    SET @id_user = SCOPE_IDENTITY();

    -- Registar receção de 100 kg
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

    -- Simular uma data a 6 dias da validade
    SELECT @data_referencia = DATEADD(DAY, -6, data_validade)
    FROM LOTE
    WHERE cod_lote = 'BAC-NOR-2026-001';

    EXEC dbo.SP_VerificarValidade
        @cod_lote = 'BAC-NOR-2026-001',
        @data_referencia = @data_referencia;

    -- Verificar o alerta gerado
    SELECT A.*, H.estado
    FROM ALERTA A
    JOIN HISTORICOALERTA H ON A.id_alerta = H.id_alerta
    WHERE A.cod_lote = 'BAC-NOR-2026-001'
      AND A.motivo = 'Lote com validade inferior a 7 dias ou expirada.';

    ROLLBACK;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK;

    SELECT ERROR_NUMBER() AS codigo,
           ERROR_MESSAGE() AS mensagem;
END CATCH;