USE TP_BASEDADOS;
GO

CREATE OR ALTER PROCEDURE dbo.SP_AlterarPerfil
    @id_utilizador INT,
    @perfil VARCHAR(20),
    @gln VARCHAR(30) = NULL,
    @loja VARCHAR(30) = NULL
WITH EXECUTE AS OWNER
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @username SYSNAME;
    DECLARE @perfil_antigo VARCHAR(20);
    DECLARE @role_antigo SYSNAME;
    DECLARE @role_novo SYSNAME;
    DECLARE @sql NVARCHAR(MAX);

    IF @perfil IS NULL OR @perfil NOT IN
        ('Administrador', 'Consumidor', 'Operador', 'Gestor')
        THROW 50401, 'Perfil invalido.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM UTILIZADOR
        WHERE username = ORIGINAL_LOGIN()
          AND perfil = 'Administrador'
    )
        THROW 50402, 'Permissao negada.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @username = username,
               @perfil_antigo = perfil
        FROM UTILIZADOR WITH (UPDLOCK, HOLDLOCK)
        WHERE id_user = @id_utilizador;

        IF @username IS NULL
            THROW 50403, 'Utilizador inexistente.', 1;

        IF @username = ORIGINAL_LOGIN()
            THROW 50404, 'Nao pode alterar o proprio perfil.', 1;

        UPDATE UTILIZADOR
        SET perfil = @perfil,
            GLN = @gln,
            codigo_interno = @loja
        WHERE id_user = @id_utilizador;

        -- Sincronizar os roles SQL
        IF DATABASE_PRINCIPAL_ID(@username) IS NOT NULL
           AND @perfil_antigo <> @perfil
        BEGIN
            SET @role_antigo = 'role_' + LOWER(@perfil_antigo);
            SET @role_novo = 'role_' + LOWER(@perfil);

            SET @sql = N'ALTER ROLE ' + QUOTENAME(@role_antigo)
                     + N' DROP MEMBER ' + QUOTENAME(@username);

            EXEC sp_executesql @sql;

            SET @sql = N'ALTER ROLE ' + QUOTENAME(@role_novo)
                     + N' ADD MEMBER ' + QUOTENAME(@username);

            EXEC sp_executesql @sql;
        END;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO


IF OBJECT_ID('dbo.LogonsGeridos', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.LogonsGeridos (
        username SYSNAME PRIMARY KEY,
        login_sid VARBINARY(85) NOT NULL UNIQUE
    );
END;
GO

-- Registar as contas de teste ja configuradas
INSERT INTO dbo.LogonsGeridos (username, login_sid)
SELECT name, sid
FROM sys.sql_logins
WHERE name IN ('consumidor_teste2', 'administrador_teste')
  AND IS_SRVROLEMEMBER('sysadmin', name) = 0
  AND name NOT IN (
      SELECT username FROM dbo.LogonsGeridos
  );
GO

CREATE OR ALTER PROCEDURE dbo.SP_GerirCredenciais
    @password NVARCHAR(128),
    @hash_pp VARCHAR(200),
    @id_utilizador INT = NULL,
    @username SYSNAME = NULL,
    @perfil VARCHAR(20) = NULL,
    @gln VARCHAR(30) = NULL,
    @loja VARCHAR(30) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @sql NVARCHAR(MAX);
    DECLARE @role SYSNAME;
    DECLARE @sid VARBINARY(85);

    IF NOT EXISTS (
        SELECT 1 FROM UTILIZADOR
        WHERE username = ORIGINAL_LOGIN()
          AND perfil = 'Administrador'
    )
        THROW 50410, 'Permissao negada.', 1;

    IF @password IS NULL OR LEN(@password) < 12
        THROW 50411, 'Palavra-passe demasiado curta.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @id_utilizador IS NULL
        BEGIN
            IF @username IS NULL OR LEN(@username) = 0
                THROW 50412, 'Username invalido.', 1;

            IF @perfil IS NULL OR @perfil NOT IN
                ('Administrador', 'Consumidor', 'Operador', 'Gestor')
                THROW 50413, 'Perfil invalido.', 1;

            IF SUSER_ID(@username) IS NOT NULL
                THROW 50414, 'Logon ja existente.', 1;

            INSERT INTO UTILIZADOR
                (username, hash_pp, perfil, GLN, codigo_interno)
            VALUES
                (@username, @hash_pp, @perfil, @gln, @loja);
        END
        ELSE
        BEGIN
            SET @username = NULL;

            SELECT @username = username, @perfil = perfil
            FROM UTILIZADOR WITH (UPDLOCK, HOLDLOCK)
            WHERE id_user = @id_utilizador;

            IF @username IS NULL
                THROW 50415, 'Utilizador inexistente.', 1;

            IF @username = ORIGINAL_LOGIN()
                THROW 50416, 'Nao pode redefinir a propria senha.', 1;
        END;

        SET @role = 'role_' + LOWER(@perfil);
        SET @sid = SUSER_SID(@username);

        IF @sid IS NULL
        BEGIN
            SET @sql = N'CREATE LOGIN ' + QUOTENAME(@username)
                + N' WITH PASSWORD = N' + QUOTENAME(@password, '''')
                + N', DEFAULT_DATABASE = [TP_BASEDADOS]'
                + N', CHECK_POLICY = ON, CHECK_EXPIRATION = OFF;';

            EXEC sp_executesql @sql;

            SET @sql = N'CREATE USER ' + QUOTENAME(@username)
                + N' FOR LOGIN ' + QUOTENAME(@username);

            EXEC sp_executesql @sql;

            SET @sql = N'ALTER ROLE ' + QUOTENAME(@role)
                + N' ADD MEMBER ' + QUOTENAME(@username);

            EXEC sp_executesql @sql;

            INSERT INTO dbo.LogonsGeridos
            VALUES (@username, SUSER_SID(@username));
        END
        ELSE
        BEGIN
            IF NOT EXISTS (
                SELECT 1 FROM dbo.LogonsGeridos
                WHERE username = @username
                  AND login_sid = @sid
            )
                THROW 50417, 'Logon nao gerido pela aplicacao.', 1;

            IF IS_SRVROLEMEMBER('sysadmin', @username) = 1
                THROW 50418, 'Logon protegido.', 1;

            SET @sql = N'ALTER LOGIN ' + QUOTENAME(@username)
                + N' WITH PASSWORD = N'
                + QUOTENAME(@password, '''');

            EXEC sp_executesql @sql;
        END;

        UPDATE UTILIZADOR
        SET hash_pp = @hash_pp
        WHERE username = @username;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO

GRANT EXECUTE ON dbo.SP_GerirCredenciais
TO role_administrador;
GO