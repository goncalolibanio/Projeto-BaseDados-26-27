USE TP_BASEDADOS;
GO

BEGIN TRY
  BEGIN TRANSACTION;

  DECLARE @id_user INT;
  DECLARE @idevento INT;
  DECLARE @data_hora DATETIME2(0) = SYSDATETIME();

  -- Criar gestor de teste
  INSERT INTO UTILIZADOR
    (username, hash_pp, perfil, codigo_interno)
  VALUES
    ('teste_gestor', 'hash_teste', 'Gestor', 'LIS01');

  SET @id_user = SCOPE_IDENTITY();

  -- Registar evento de recolha
  EXEC dbo.SP_RegistarEvento
    @cod_lote = 'BAC-NOR-2026-001',
    @tipo = 'Recolha',
    @data_hora = @data_hora,
    @local = 'Lisboa',
    @latitude = 38.722300,
    @longitude = -9.139300,
    @id_user = @id_user,
    @codigo_interno = 'LIS01',
    @idevento = @idevento OUTPUT;

  -- Verificar a mudança automática de estado
  SELECT *
  FROM HISTORICOLOTE
  WHERE cod_lote = 'BAC-NOR-2026-001'
  ORDER BY id_mudanca;

  ROLLBACK;

END TRY
BEGIN CATCH
  IF @@TRANCOUNT > 0
    ROLLBACK;

  SELECT ERROR_NUMBER() AS codigo,
         ERROR_MESSAGE() AS mensagem;
END CATCH;