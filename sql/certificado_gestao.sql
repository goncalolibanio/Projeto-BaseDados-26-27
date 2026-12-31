USE TP_BASEDADOS;
GO

DECLARE @password SYSNAME = 'SUBSTITUIR_PASSWORD';
DECLARE @sql NVARCHAR(MAX);
DECLARE @cert VARBINARY(MAX);

IF @password = 'SUBSTITUIR_PASSWORD'
    THROW 50420, 'Substitui a palavra-passe.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    SET @sql =
        N'CREATE CERTIFICATE cert_gestao_v2
        ENCRYPTION BY PASSWORD = '
        + QUOTENAME(@password, '''')
        + N' WITH SUBJECT = ''Gestao de utilizadores'';';

    EXEC sp_executesql @sql;

    CREATE USER usr_cert_gestao_v2
    FROM CERTIFICATE cert_gestao_v2;

    GRANT ALTER ANY USER TO usr_cert_gestao_v2;
    GRANT ALTER ON ROLE::role_consumidor TO usr_cert_gestao_v2;
    GRANT ALTER ON ROLE::role_administrador TO usr_cert_gestao_v2;
    GRANT ALTER ON ROLE::role_gestor TO usr_cert_gestao_v2;
    GRANT ALTER ON ROLE::role_operador TO usr_cert_gestao_v2;

    SET @cert = CERTENCODED(CERT_ID('cert_gestao_v2'));

    SET @sql =
        N'CREATE CERTIFICATE cert_gestao_v2 FROM BINARY = '
        + CONVERT(VARCHAR(MAX), @cert, 1);

    EXEC master.sys.sp_executesql @sql;

    EXEC master.sys.sp_executesql N'
        CREATE LOGIN login_cert_gestao_v2
        FROM CERTIFICATE cert_gestao_v2;

        GRANT ALTER ANY LOGIN TO login_cert_gestao_v2;
        GRANT CREATE LOGIN TO login_cert_gestao_v2;
    ';

    SET @sql = N'ADD SIGNATURE TO dbo.SP_GerirCredenciais
        BY CERTIFICATE cert_gestao_v2
        WITH PASSWORD = ' + QUOTENAME(@password, '''');

    EXEC sp_executesql @sql;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO