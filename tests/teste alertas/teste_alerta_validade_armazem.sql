USE TP_BASEDADOS;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @id_user INT;
    DECLARE @idevento INT;
    DECLARE @data_hora DATETIME2(0) = SYSDATETIME();
    DECLARE @data_referencia DATE;

    -- Criar operador de teste
    INSERT INTO UTILIZADOR
        (username, hash_pp, perfil, GLN)
    VALUES
        ('teste_operador', 'hash_teste', 'Operador', '7023113377343');

    SET @id_user = SCOPE_IDENTITY();

    -- Registar armazenamento
    EXEC dbo.SP_RegistarEvento
        @cod_lote = 'BAC-NOR-2026-001',
        @tipo = 'Armazenamento',
        @data_hora = @data_hora,
        @local = 'Armazem de teste',
        @latitude = 62.472200,
        @longitude = 6.149500,
        @id_user = @id_user,
        @idevento = @idevento OUTPUT,
        @temperatura = 10.00,
        @GLN = '7023113377343';

    -- Simular validade próxima
    SELECT @data_referencia = DATEADD(DAY, -6, data_validade)
    FROM LOTE
    WHERE cod_lote = 'BAC-NOR-2026-001';

    EXEC dbo.SP_VerificarValidade
        @cod_lote = 'BAC-NOR-2026-001',
        @data_referencia = @data_referencia;

    -- Verificar alerta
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