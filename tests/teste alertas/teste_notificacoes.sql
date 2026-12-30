USE TP_BASEDADOS;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @id_user INT;

    INSERT INTO UTILIZADOR
        (username, hash_pp, perfil, codigo_interno)
    VALUES
        ('teste_gestor', 'hash_teste', 'Gestor', 'LIS01');

    SET @id_user = SCOPE_IDENTITY();

    -- Ativar notificações
    EXEC dbo.SP_ConfigurarNotificacoes
        @id_user = @id_user,
        @ativo = 1;

    SELECT username, notifica_alertas_alta
    FROM UTILIZADOR
    WHERE id_user = @id_user;

    -- Desativar notificações
    EXEC dbo.SP_ConfigurarNotificacoes
        @id_user = @id_user,
        @ativo = 0;

    SELECT username, notifica_alertas_alta
    FROM UTILIZADOR
    WHERE id_user = @id_user;

    ROLLBACK;

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK;

    SELECT ERROR_NUMBER() AS codigo,
           ERROR_MESSAGE() AS mensagem;
END CATCH;