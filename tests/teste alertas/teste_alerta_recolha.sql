USE TP_BASEDADOS;
GO

BEGIN TRY
  BEGIN TRANSACTION;

  DECLARE @id_user INT;
  DECLARE @id_rececao INT;
  DECLARE @id_recolha INT;
  DECLARE @data_hora DATETIME2(0) = SYSDATETIME();

  INSERT INTO UTILIZADOR
    (username, hash_pp, perfil, codigo_interno)
  VALUES
    ('teste_gestor', 'hash_teste', 'Gestor', 'LIS01');

  SET @id_user = SCOPE_IDENTITY();

  -- Receber 100 unidades de alface
  EXEC dbo.SP_RegistarRecepcao
    @cod_lote = 'ALF-AND-2026-031',
    @codigo_interno = 'LIS01',
    @id_user = @id_user,
    @data_hora = @data_hora,
    @local = 'Lisboa',
    @latitude = 38.722300,
    @longitude = -9.139300,
    @quant_recebida = 100.000,
    @idevento = @id_rececao OUTPUT;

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

  -- Verificar alerta
  SELECT A.*, H.estado
  FROM ALERTA A
  JOIN HISTORICOALERTA H ON A.id_alerta = H.id_alerta
  WHERE A.cod_lote = 'ALF-AND-2026-031'
    AND A.motivo = 'Lote recolhido com stock em loja.';

  ROLLBACK;

END TRY
BEGIN CATCH
  IF @@TRANCOUNT > 0
    ROLLBACK;

  SELECT ERROR_NUMBER() AS codigo,
         ERROR_MESSAGE() AS mensagem;
END CATCH;