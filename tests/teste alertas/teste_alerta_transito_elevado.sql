USE TP_BASEDADOS;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @id_operador INT;
    DECLARE @id_gestor INT;
    DECLARE @idevento INT;
    DECLARE @agora DATETIME2(0) = SYSDATETIME();
    DECLARE @inicio DATETIME2(0);
    DECLARE @fim DATETIME2(0);
    DECLARE @cod_lote VARCHAR(30);
    DECLARE @i INT = 1;

    -- Criar dois lotes de teste do mesmo produto
    INSERT INTO LOTE
        (cod_lote, data_prod, data_validade,
         quant_inicial, origem_pais, EAN, GLN)
    SELECT
        'TESTE-TRANSITO-1', data_prod, data_validade,
        quant_inicial, origem_pais, EAN, GLN
    FROM LOTE
    WHERE cod_lote = 'BAC-NOR-2026-001';

    INSERT INTO LOTE
        (cod_lote, data_prod, data_validade,
         quant_inicial, origem_pais, EAN, GLN)
    SELECT
        'TESTE-TRANSITO-2', data_prod, data_validade,
        quant_inicial, origem_pais, EAN, GLN
    FROM LOTE
    WHERE cod_lote = 'BAC-NOR-2026-001';

    -- Criar operador de transporte
    INSERT INTO UTILIZADOR
        (username, hash_pp, perfil, GLN)
    VALUES
        ('teste_operador', 'hash_teste',
         'Operador', '5601967985024');

    SET @id_operador = SCOPE_IDENTITY();

    -- Criar gestor de loja
    INSERT INTO UTILIZADOR
        (username, hash_pp, perfil, codigo_interno)
    VALUES
        ('teste_gestor', 'hash_teste', 'Gestor', 'LIS01');

    SET @id_gestor = SCOPE_IDENTITY();

    WHILE @i <= 2
    BEGIN
        SET @cod_lote = 'TESTE-TRANSITO-'
            + CAST(@i AS VARCHAR(10));

        IF @i = 1
        BEGIN
            SET @inicio = DATEADD(HOUR, -10, @agora);
            SET @fim = DATEADD(HOUR, -9, @agora);
        END
        ELSE
        BEGIN
            SET @inicio = DATEADD(HOUR, -6, @agora);
            SET @fim = DATEADD(HOUR, -3, @agora);
        END;

        -- Registar transporte
        EXEC dbo.SP_RegistarEvento
            @cod_lote = @cod_lote,
            @tipo = 'Transporte',
            @data_hora = @inicio,
            @local = 'Pombal',
            @latitude = 39.916000,
            @longitude = -8.628000,
            @id_user = @id_operador,
            @idevento = @idevento OUTPUT,
            @temperatura = 10.00,
            @GLN = '5601967985024',
            @origem_transporte = 'Pombal',
            @destino_transporte = 'Lisboa';

        -- Registar receção
        EXEC dbo.SP_RegistarRecepcao
            @cod_lote = @cod_lote,
            @codigo_interno = 'LIS01',
            @id_user = @id_gestor,
            @data_hora = @fim,
            @local = 'Lisboa',
            @latitude = 38.722300,
            @longitude = -9.139300,
            @quant_recebida = 100.000,
            @idevento = @idevento OUTPUT,
            @temperatura = 10.00;

        SET @i = @i + 1;
    END;

    -- Verificar alerta automático
    SELECT A.*, H.estado
    FROM ALERTA A
    JOIN HISTORICOALERTA H ON A.id_alerta = H.id_alerta
    WHERE A.cod_lote = 'TESTE-TRANSITO-2';

    ROLLBACK;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK;

    SELECT ERROR_NUMBER() AS codigo,
           ERROR_MESSAGE() AS mensagem;
END CATCH;