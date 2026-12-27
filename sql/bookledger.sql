USE TP_BASEDADOS;
GO

CREATE OR ALTER FUNCTION dbo.FN_CalcularHash
(
  @cod_lote VARCHAR(30),
  @idevento INT,
  @tipo VARCHAR(30),
  @gln CHAR(13),
  @local NVARCHAR(250),
  @data_hora DATETIME2(0),
  @temperatura DECIMAL(5,2),
  @hash_ant CHAR(64),
  @valor_alea BIGINT
)
RETURNS CHAR(64)
AS
BEGIN
  DECLARE @dados NVARCHAR(MAX);

  SET @dados = CONCAT(
    @cod_lote, '|',
    @idevento, '|',
    @tipo, '|',
    @gln, '|',
    @local, '|',
    CONVERT(CHAR(19), @data_hora, 126), '|',
    COALESCE(CONVERT(VARCHAR(10), @temperatura), 'NULL'), '|',
    @hash_ant, '|',
    @valor_alea
  );

  RETURN CONVERT(CHAR(64), HASHBYTES('SHA2_256', @dados), 2);
END;
GO

CREATE OR ALTER TRIGGER dbo.TR_ProtegerBloco
ON BLOCO
AFTER UPDATE, DELETE
AS
BEGIN
  SET NOCOUNT ON;

  IF EXISTS (SELECT 1 FROM deleted)
    THROW 50201, 'Nao e permitido alterar ou eliminar blocos.', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.TR_ProtegerEvento
ON EVENTO
AFTER UPDATE, DELETE
AS
BEGIN
  SET NOCOUNT ON;

  IF EXISTS (SELECT 1 FROM deleted)
    THROW 50202, 'Nao e permitido alterar ou eliminar eventos.', 1;
END;
GO