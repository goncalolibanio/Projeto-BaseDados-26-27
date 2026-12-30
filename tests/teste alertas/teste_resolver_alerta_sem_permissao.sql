USE TP_BASEDADOS;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @id_user INT;
    DECLARE @id_alerta INT;

    -- Criar gestor sem receção do lote na sua loja
    INSERT INTO UTILIZADOR
        (username, hash_pp, perfil, codigo_interno)
    VALUES
        ('teste_gestor', 'hash_teste', 'Gestor', 'LIS01');

    SET @id_user = SCOPE_IDENTITY();

    EXEC dbo.SP_GerarAlerta
        @cod_lote = 'BAC-NOR-2026-001',
        @ocorrencia = 'ValidadeProxima',
        @motivo = 'Teste de resolucao sem permissao';

    SELECT @id_alerta = id_alerta
    FROM ALERTA
    WHERE cod_lote = 'BAC-NOR-2026-001'
      AND motivo = 'Teste de resolucao sem permissao';

    EXEC dbo.SP_ResolverAlerta
        @id_alerta = @id_alerta,
        @id_user = @id_user;

    SELECT 'FALHOU: resolucao indevidamente permitida' AS resultado;

    ROLLBACK;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK;

    SELECT ERROR_NUMBER() AS codigo,
           ERROR_MESSAGE() AS mensagem;
END CATCH;