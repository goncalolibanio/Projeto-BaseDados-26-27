USE TP_BASEDADOS;
GO

BEGIN TRY
  BEGIN TRANSACTION;

  DECLARE @id_user INT;
  DECLARE @id_recolha INT;
  DECLARE @id_venda INT;
  DECLARE @data_hora DATETIME2(0) = SYSDATETIME();

  -- Criar gestor de teste
  INSERT INTO UTILIZADOR
    (username, hash_pp, perfil, codigo_interno)
  VALUES
    ('teste_gestor', 'hash_teste', 'Gestor', 'LIS01');

  SET @id_user = SCOPE_IDENTITY();

  -- Registar recolha
  EXEC dbo.SP_RegistarEvento
    @cod_lote = 'ALF-AND-2026-031',
    @tipo = 'Recolha',
    @data_hora = @data_hora,
    @local = 'Lisboa',
    @latitude = 38.722300,
    @longitude = -9.139300,
    @id_user = @id_user,
    @codigo_interno = 'LIS01',
    @idevento = @id_recolha OUTPUT;

  -- Criar evento de venda
  EXEC dbo.SP_RegistarEvento
    @cod_lote = 'ALF-AND-2026-031',
    @tipo = 'Venda',
    @data_hora = @data_hora,
    @local = 'Lisboa',
    @latitude = 38.722300,
    @longitude = -9.139300,
    @id_user = @id_user,
    @codigo_interno = 'LIS01',
    @idevento = @id_venda OUTPUT;

  -- Tentar inserir diretamente uma venda
  INSERT INTO VENDA
    (idevento, quantidade, preco_un, codigo_interno)
  VALUES
    (@id_venda, 10.000, 2.50, 'LIS01');

  SELECT 'FALHOU: venda indevidamente permitida' AS resultado;

  ROLLBACK;

END TRY
BEGIN CATCH
  IF @@TRANCOUNT > 0
    ROLLBACK;

  SELECT ERROR_NUMBER() AS codigo,
         ERROR_MESSAGE() AS mensagem;
END CATCH;