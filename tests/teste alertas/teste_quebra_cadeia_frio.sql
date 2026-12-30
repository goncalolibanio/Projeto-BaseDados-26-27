USE TP_BASEDADOS;
GO

BEGIN TRY
  BEGIN TRANSACTION;

  DECLARE @id_user INT;
  DECLARE @idevento INT;
  DECLARE @data_hora DATETIME2(0) =
    DATEADD(MINUTE, -60, SYSDATETIME());

  INSERT INTO UTILIZADOR
    (username, hash_pp, perfil, GLN)
  VALUES
    ('teste_operador', 'hash_teste',
     'Operador', '7095262556818');

  SET @id_user = SCOPE_IDENTITY();

  -- Primeira leitura: temperatura normal
  EXEC dbo.SP_RegistarEvento
    @cod_lote = 'SAL-NOR-2026-014',
    @tipo = 'Transporte',
    @data_hora = @data_hora,
    @local = 'Irun',
    @latitude = 43.339000,
    @longitude = -1.789000,
    @id_user = @id_user,
    @idevento = @idevento OUTPUT,
    @temperatura = 1.40,
    @GLN = '7095262556818',
    @origem_transporte = 'Noruega',
    @destino_transporte = 'Portugal';

  SET @data_hora = DATEADD(MINUTE, 5, @data_hora);

  -- Segunda leitura: temperatura anormal
  EXEC dbo.SP_RegistarEvento
    @cod_lote = 'SAL-NOR-2026-014',
    @tipo = 'Transporte',
    @data_hora = @data_hora,
    @local = 'Irun',
    @latitude = 43.339000,
    @longitude = -1.789000,
    @id_user = @id_user,
    @idevento = @idevento OUTPUT,
    @temperatura = 6.40,
    @GLN = '7095262556818',
    @origem_transporte = 'Noruega',
    @destino_transporte = 'Portugal';

  SET @data_hora = DATEADD(MINUTE, 50, @data_hora);

  -- Terceira leitura: 50 minutos depois
  EXEC dbo.SP_RegistarEvento
    @cod_lote = 'SAL-NOR-2026-014',
    @tipo = 'Transporte',
    @data_hora = @data_hora,
    @local = 'Irun',
    @latitude = 43.339000,
    @longitude = -1.789000,
    @id_user = @id_user,
    @idevento = @idevento OUTPUT,
    @temperatura = 5.90,
    @GLN = '7095262556818',
    @origem_transporte = 'Noruega',
    @destino_transporte = 'Portugal';

  -- Consultar alertas gerados automaticamente
  SELECT A.*, H.estado
  FROM ALERTA A
  JOIN HISTORICOALERTA H ON A.id_alerta = H.id_alerta
  WHERE A.cod_lote = 'SAL-NOR-2026-014'
  ORDER BY A.id_alerta DESC;

  ROLLBACK;

END TRY
BEGIN CATCH
  IF @@TRANCOUNT > 0
    ROLLBACK;

  SELECT ERROR_NUMBER() AS codigo,
         ERROR_MESSAGE() AS mensagem;
END CATCH;