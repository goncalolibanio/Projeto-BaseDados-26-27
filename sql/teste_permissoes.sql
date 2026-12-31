USE TP_BASEDADOS;
GO

EXECUTE AS USER = 'teste_consumidor';

SELECT
    USER_NAME() AS utilizador,

    HAS_PERMS_BY_NAME(
        'dbo.SP_ValidarLote', 'OBJECT', 'EXECUTE'
    ) AS validar_lote,

    HAS_PERMS_BY_NAME(
        'dbo.SP_ValidarTodasCadeias', 'OBJECT', 'EXECUTE'
    ) AS validar_global,

    HAS_PERMS_BY_NAME(
        'dbo.SP_RegistarEvento', 'OBJECT', 'EXECUTE'
    ) AS registar_evento,

    HAS_PERMS_BY_NAME(
        'dbo.EVENTO', 'OBJECT', 'UPDATE'
    ) AS alterar_evento;

REVERT;
GO

EXECUTE AS USER = 'teste_operador';

SELECT
    USER_NAME() AS utilizador,
    HAS_PERMS_BY_NAME(
        'dbo.SP_RegistarEvento', 'OBJECT', 'EXECUTE'
    ) AS registar_evento,

    HAS_PERMS_BY_NAME(
        'dbo.EVENTO', 'OBJECT', 'UPDATE'
    ) AS alterar_evento,

    HAS_PERMS_BY_NAME(
        'dbo.EVENTO', 'OBJECT', 'DELETE'
    ) AS eliminar_evento,

    HAS_PERMS_BY_NAME(
        'dbo.SP_ValidarTodasCadeias', 'OBJECT', 'EXECUTE'
    ) AS validar_global;

REVERT;
GO

EXECUTE AS USER = 'teste_administrador';

SELECT
    USER_NAME() AS utilizador,

    HAS_PERMS_BY_NAME(
        'dbo.SP_ValidarLote', 'OBJECT', 'EXECUTE'
    ) AS validar_lote,

    HAS_PERMS_BY_NAME(
        'dbo.SP_ValidarTodasCadeias', 'OBJECT', 'EXECUTE'
    ) AS validar_global,

    HAS_PERMS_BY_NAME(
        'dbo.VW_EstadoCadeias', 'OBJECT', 'SELECT'
    ) AS consultar_cadeias,

    HAS_PERMS_BY_NAME(
        'dbo.EVENTO', 'OBJECT', 'UPDATE'
    ) AS alterar_evento,

    HAS_PERMS_BY_NAME(
        'dbo.EVENTO', 'OBJECT', 'DELETE'
    ) AS eliminar_evento;

REVERT;
GO