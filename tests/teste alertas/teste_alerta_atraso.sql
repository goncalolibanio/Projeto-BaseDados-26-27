USE TP_BASEDADOS;
GO

BEGIN TRY
  BEGIN TRANSACTION;

  DECLARE @id_user INT;
  DECLARE @idevento INT;
  DECLARE @data_hora DATETIME2(0) =
    DATEADD(HOUR, -26, SYSDATETIME());

  INSERT INTO UTILIZADOR
    (username, hash_pp, perfil, GLN)
  VALUES
    ('teste_operador', 'hash_teste',
     'Operador', '7010587286318');

  SET @id_user = SCOPE_IDENTITY();

  -- Primeiro evento
  EXEC dbo.SP_RegistarEvento
    @cod_lote = 'SAL-NOR-2026-014',
    @tipo = 'Armazenamento',
    @data_hora = @data_hora,
    @local = 'Hitra',
    @latitude = 63.550000,
    @longitude = 8.800000,
    @id_user = @id_user,
    @idevento = @idevento OUTPUT,
    @temperatura = 1.00,
    @GLN = '7010587286318';

  -- Avançar 25 horas
  SET @data_hora = DATEADD(HOUR, 25, @data_hora);

  -- Segundo evento
  EXEC dbo.SP_RegistarEvento
    @cod_lote = 'SAL-NOR-2026-014',
    @tipo = 'Armazenamento',
    @data_hora = @data_hora,
    @local = 'Hitra',
    @latitude = 63.550000,
    @longitude = 8.800000,
    @id_user = @id_user,
    @idevento = @idevento OUTPUT,
    @temperatura = 1.00,
    @GLN = '7010587286318';

  -- Verificar alerta
  SELECT *
  FROM ALERTA
  WHERE cod_lote = 'SAL-NOR-2026-014'
    AND motivo = 'Atraso superior a 24 horas no evento '
      + CONVERT(VARCHAR(20), @idevento);

  ROLLBACK;

END TRY
BEGIN CATCH
  IF @@TRANCOUNT > 0
    ROLLBACK;

  SELECT ERROR_NUMBER() AS codigo,
         ERROR_MESSAGE() AS mensagem;
END CATCH;