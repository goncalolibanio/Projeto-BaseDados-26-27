USE TP_BASEDADOS;
GO

-- Calcular stock disponível de um lote numa loja
CREATE OR ALTER FUNCTION dbo.FN_StockDisponivel
(
  @cod_lote VARCHAR(30),
  @codigo_interno VARCHAR(10)
)
RETURNS DECIMAL(12,3)
AS
BEGIN
  DECLARE @recebido DECIMAL(12,3);
  DECLARE @vendido DECIMAL(12,3);

  SELECT @recebido = ISNULL(SUM(R.quant_recebida), 0)
  FROM RECEPCAOEMLOJA R
  JOIN EVENTO E ON R.idevento = E.idevento
  WHERE E.cod_lote = @cod_lote
    AND R.codigo_interno = @codigo_interno;

  SELECT @vendido = ISNULL(SUM(V.quantidade), 0)
  FROM VENDA V
  JOIN EVENTO E ON V.idevento = E.idevento
  WHERE E.cod_lote = @cod_lote
    AND V.codigo_interno = @codigo_interno;

  RETURN @recebido - @vendido;
END;
GO


-- Registar a receção de um lote numa loja
CREATE OR ALTER PROCEDURE dbo.SP_RegistarRecepcao
  @cod_lote VARCHAR(30),
  @codigo_interno VARCHAR(10),
  @id_user INT,
  @data_hora DATETIME2(0),
  @local NVARCHAR(250),
  @latitude DECIMAL(9,6),
  @longitude DECIMAL(9,6),
  @quant_recebida DECIMAL(12,3),
  @idevento INT OUTPUT,
  @temperatura DECIMAL(5,2) = NULL,
  @observacoes NVARCHAR(500) = NULL
AS
BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT ON;

  DECLARE @quant_inicial DECIMAL(12,3);
  DECLARE @total_recebido DECIMAL(19,3);

  BEGIN TRY
    BEGIN TRANSACTION;

    -- Validar quantidade
    IF @quant_recebida IS NULL OR @quant_recebida <= 0
      THROW 50401, 'Quantidade recebida invalida.', 1;

    -- Obter quantidade inicial do lote
    SELECT @quant_inicial = quant_inicial
    FROM LOTE WITH (UPDLOCK, HOLDLOCK)
    WHERE cod_lote = @cod_lote;

    IF @quant_inicial IS NULL
      THROW 50402, 'Lote inexistente.', 1;

    -- Calcular quantidade já recebida pelas lojas
    SELECT @total_recebido = ISNULL(SUM(R.quant_recebida), 0)
    FROM RECEPCAOEMLOJA R
    JOIN EVENTO E ON R.idevento = E.idevento
    WHERE E.cod_lote = @cod_lote;

    IF @total_recebido + @quant_recebida > @quant_inicial
      THROW 50403, 'Quantidade superior a quantidade inicial do lote.', 1;

    -- Criar evento e respetivo bloco
    EXEC dbo.SP_RegistarEvento
      @cod_lote = @cod_lote,
      @tipo = 'Recepcao',
      @data_hora = @data_hora,
      @local = @local,
      @latitude = @latitude,
      @longitude = @longitude,
      @id_user = @id_user,
      @idevento = @idevento OUTPUT,
      @temperatura = @temperatura,
      @codigo_interno = @codigo_interno,
      @observacoes = @observacoes;

    -- Registar receção
    INSERT INTO RECEPCAOEMLOJA
      (idevento, quant_recebida, codigo_interno)
    VALUES
      (@idevento, @quant_recebida, @codigo_interno);

    COMMIT;

  END TRY
  BEGIN CATCH

    IF @@TRANCOUNT > 0
      ROLLBACK;

    SET @idevento = NULL;
    THROW;

  END CATCH;
END;
GO

-- Registar venda de um lote numa loja
CREATE OR ALTER PROCEDURE dbo.SP_RegistarVenda
  @cod_lote VARCHAR(30),
  @codigo_interno VARCHAR(10),
  @id_user INT,
  @data_hora DATETIME2(0),
  @local NVARCHAR(250),
  @latitude DECIMAL(9,6),
  @longitude DECIMAL(9,6),
  @quantidade DECIMAL(12,3),
  @preco_un DECIMAL(10,2),
  @idevento INT OUTPUT
AS
BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT ON;

  DECLARE @stock DECIMAL(12,3);
  DECLARE @estado VARCHAR(20);

  BEGIN TRY
    BEGIN TRANSACTION;

    -- Validar quantidade e preço
    IF @quantidade IS NULL OR @quantidade <= 0
      THROW 50404, 'Quantidade invalida.', 1;

    IF @preco_un IS NULL OR @preco_un <= 0
      THROW 50405, 'Preco invalido.', 1;

    -- Verificar e bloquear o lote
    IF NOT EXISTS (
      SELECT 1
      FROM LOTE WITH (UPDLOCK, HOLDLOCK)
      WHERE cod_lote = @cod_lote
    )
      THROW 50406, 'Lote inexistente.', 1;

    -- Consultar o último estado do lote
    SELECT TOP 1 @estado = estado
    FROM HISTORICOLOTE
    WHERE cod_lote = @cod_lote
    ORDER BY data_hora DESC, id_mudanca DESC;

    IF @estado = 'Recolhido' OR EXISTS (
      SELECT 1 FROM EVENTO
      WHERE cod_lote = @cod_lote AND tipo = 'Recolha'
    )
      THROW 50407, 'Nao e permitido vender um lote recolhido.', 1;

    -- Verificar stock disponível
    SET @stock = dbo.FN_StockDisponivel(
      @cod_lote, @codigo_interno
    );

    IF @quantidade > @stock
      THROW 50408, 'Stock insuficiente.', 1;

    -- Criar evento e bloco
    EXEC dbo.SP_RegistarEvento
      @cod_lote = @cod_lote,
      @tipo = 'Venda',
      @data_hora = @data_hora,
      @local = @local,
      @latitude = @latitude,
      @longitude = @longitude,
      @id_user = @id_user,
      @idevento = @idevento OUTPUT,
      @codigo_interno = @codigo_interno;

    -- Registar venda
    INSERT INTO VENDA
      (idevento, quantidade, preco_un, codigo_interno)
    VALUES
      (@idevento, @quantidade, @preco_un, @codigo_interno);

    COMMIT;

  END TRY
  BEGIN CATCH

    IF @@TRANCOUNT > 0
      ROLLBACK;

    SET @idevento = NULL;
    THROW;

  END CATCH;
END;
GO

CREATE OR ALTER TRIGGER dbo.TR_ImpedirVendaRecolhido
ON VENDA
AFTER INSERT, UPDATE
AS
BEGIN
  SET NOCOUNT ON;

  IF EXISTS (
    SELECT 1
    FROM inserted I
    JOIN EVENTO E ON I.idevento = E.idevento
    JOIN HISTORICOLOTE H ON E.cod_lote = H.cod_lote
    WHERE H.estado = 'Recolhido'
  )
    THROW 50409, 'Nao e permitido vender um lote recolhido.', 1;
END;
GO