USE TP_BASEDADOS;
GO

BEGIN TRY
  BEGIN TRANSACTION;

  DECLARE @id_user INT;
  DECLARE @id_rececao INT;
  DECLARE @id_venda INT;
  DECLARE @data_hora DATETIME2(0) = SYSDATETIME();

  INSERT INTO UTILIZADOR
    (username, hash_pp, perfil, codigo_interno)
  VALUES
    ('teste_gestor', 'hash_teste', 'Gestor', 'LIS01');

  SET @id_user = SCOPE_IDENTITY();

  -- Receber 100 kg
  EXEC dbo.SP_RegistarRecepcao
    @cod_lote = 'BAC-NOR-2026-001',
    @codigo_interno = 'LIS01',
    @id_user = @id_user,
    @data_hora = @data_hora,
    @local = 'Lisboa',
    @latitude = 38.722300,
    @longitude = -9.139300,
    @quant_recebida = 100.000,
    @idevento = @id_rececao OUTPUT;

  -- Simular o estado recolhido
  INSERT INTO HISTORICOLOTE (estado, cod_lote)
  VALUES ('Recolhido', 'BAC-NOR-2026-001');

  -- Tentar vender 30 kg
  EXEC dbo.SP_RegistarVenda
    @cod_lote = 'BAC-NOR-2026-001',
    @codigo_interno = 'LIS01',
    @id_user = @id_user,
    @data_hora = @data_hora,
    @local = 'Lisboa',
    @latitude = 38.722300,
    @longitude = -9.139300,
    @quantidade = 30.000,
    @preco_un = 12.50,
    @idevento = @id_venda OUTPUT;

  SELECT 'FALHOU: venda indevidamente permitida' AS resultado;

  ROLLBACK;

END TRY
BEGIN CATCH
  IF @@TRANCOUNT > 0
    ROLLBACK;

  SELECT ERROR_NUMBER() AS codigo,
         ERROR_MESSAGE() AS mensagem;
END CATCH;