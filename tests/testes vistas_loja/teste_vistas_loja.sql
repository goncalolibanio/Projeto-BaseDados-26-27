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

    -- Gerar alerta
    EXEC dbo.SP_GerarAlerta
        @cod_lote = 'BAC-NOR-2026-001',
        @ocorrencia = 'ValidadeProxima',
        @motivo = 'Teste das vistas';

    SELECT @id_alerta = id_alerta
    FROM ALERTA
    WHERE cod_lote = 'BAC-NOR-2026-001'
      AND motivo = 'Teste das vistas';

    -- Testar vista de produtos por loja
    SELECT *
    FROM dbo.VW_ProdutosPorLoja
    WHERE codigo_interno = 'LIS01'
      AND cod_lote = 'BAC-NOR-2026-001';

    -- Testar vista de alertas ativos
    SELECT *
    FROM dbo.VW_AlertasAtivos
    WHERE id_alerta = @id_alerta;

    -- Testar vista de alertas por loja
    SELECT *
    FROM dbo.VW_AlertasPorLoja
    WHERE codigo_interno = 'LIS01'
      AND id_alerta = @id_alerta;

    -- Resolver alerta
    EXEC dbo.SP_ResolverAlerta
        @id_alerta = @id_alerta,
        @id_user = @id_user;

    -- Confirmar que deixou de aparecer
    SELECT *
    FROM dbo.VW_AlertasAtivos
    WHERE id_alerta = @id_alerta;

    SELECT *
    FROM dbo.VW_AlertasPorLoja
    WHERE id_alerta = @id_alerta;

    ROLLBACK;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK;

    SELECT ERROR_NUMBER() AS codigo,
           ERROR_MESSAGE() AS mensagem;
END CATCH;