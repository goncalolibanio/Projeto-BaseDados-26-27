USE TP_BASEDADOS;
GO

CREATE OR ALTER PROCEDURE dbo.SP_RegistarEvento
  @cod_lote VARCHAR(30),
  @tipo VARCHAR(30),
  @data_hora DATETIME2(0),
  @local NVARCHAR(250),
  @latitude DECIMAL(9,6),
  @longitude DECIMAL(9,6),
  @id_user INT,
  @idevento INT OUTPUT,
  @temperatura DECIMAL(5,2) = NULL,
  @GLN CHAR(13) = NULL,
  @codigo_interno VARCHAR(10) = NULL,
  @origem_transporte NVARCHAR(150) = NULL,
  @destino_transporte NVARCHAR(150) = NULL,
  @motivo_correcao NVARCHAR(500) = NULL,
  @observacoes NVARCHAR(500) = NULL,
  @id_evento_corrigido INT = NULL
AS
BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT ON;

    -- Verificar se o lote existe
  IF NOT EXISTS (
    SELECT 1 FROM LOTE
    WHERE cod_lote = @cod_lote
  )
    THROW 50101, 'Lote inexistente.', 1;

  -- Verificar se o utilizador existe
  IF NOT EXISTS (
    SELECT 1 FROM UTILIZADOR
    WHERE id_user = @id_user
  )
    THROW 50102, 'Utilizador inexistente.', 1;

  -- Garantir um único responsável pelo evento
  IF (@GLN IS NULL AND @codigo_interno IS NULL)
    OR (@GLN IS NOT NULL AND @codigo_interno IS NOT NULL)
    THROW 50103, 'Responsavel pelo evento invalido.', 1;

  -- Verificar se o utilizador atua em nome da entidade correta
  IF NOT EXISTS (
    SELECT 1
    FROM UTILIZADOR
    WHERE id_user = @id_user
      AND (
          username = ORIGINAL_LOGIN()
          OR IS_SRVROLEMEMBER('sysadmin') = 1
      )
      AND (
          (perfil = 'Operador' AND GLN = @GLN)
          OR
          (perfil = 'Gestor' AND codigo_interno = @codigo_interno)
      )
)
    THROW 50104, 'Utilizador sem permissao para registar este evento.', 1;

  -- Verificar se a correção pertence ao mesmo lote
  IF @tipo = 'Correcao'
  BEGIN
    IF NULLIF(LTRIM(RTRIM(@motivo_correcao)), '') IS NULL
      THROW 50105, 'Motivo da correcao obrigatorio.', 1;

    IF NOT EXISTS (
      SELECT 1
      FROM EVENTO
      WHERE idevento = @id_evento_corrigido
          AND cod_lote = @cod_lote
          AND (
              GLN = @GLN
              OR codigo_interno = @codigo_interno
          )
      )
      THROW 50106, 'Evento corrigido inexistente, de outro lote ou de outra entidade.', 1;
  END;

  IF @tipo = 'Venda' AND @GLN IS NOT NULL
    THROW 50111, 'Venda reservada a gestores de loja.', 1;

  -- Verificar origem e destino do transporte
  IF @tipo = 'Transporte'
    AND (
      NULLIF(LTRIM(RTRIM(@origem_transporte)), '') IS NULL
      OR NULLIF(LTRIM(RTRIM(@destino_transporte)), '') IS NULL
    )
    THROW 50107, 'Origem e destino obrigatorios no transporte.', 1;

    -- Declarar variaveis do BookLedger
  DECLARE @ordem_no_lote INT = 0;
  DECLARE @hash_ant CHAR(64) = REPLICATE('0', 64);
  DECLARE @hash_atual CHAR(64);
  DECLARE @valor_alea BIGINT;
  DECLARE @gln_responsavel CHAR(13);
  DECLARE @data_anterior DATETIME2(0);

  SET @idevento = NULL;

  BEGIN TRY
    BEGIN TRANSACTION;

    -- Bloquear o lote durante a transacao
    IF NOT EXISTS (
      SELECT 1
      FROM LOTE WITH (UPDLOCK, HOLDLOCK)
      WHERE cod_lote = @cod_lote
    )
      THROW 50108, 'Lote inexistente.', 1;

    -- Obter o ultimo evento e respetivo hash
    SELECT TOP 1
      @ordem_no_lote = E.ordem_no_lote,
      @hash_ant = B.hash_atual,
      @data_anterior = E.data_hora
    FROM EVENTO E
    LEFT JOIN BLOCO B
      ON E.idevento = B.idevento
      AND E.cod_lote = B.cod_lote
    WHERE E.cod_lote = @cod_lote
    ORDER BY E.ordem_no_lote DESC;

    IF @hash_ant IS NULL
      THROW 50109, 'O evento anterior nao possui um bloco valido.', 1;

    -- Garantir a ordem cronologica
    IF @data_anterior IS NOT NULL AND @data_hora < @data_anterior
      THROW 50110, 'Data anterior ao ultimo evento do lote.', 1;

    SET @ordem_no_lote = @ordem_no_lote + 1;

    -- Obter o GLN do responsavel
    SET @gln_responsavel = @GLN;

    IF @codigo_interno IS NOT NULL
    BEGIN
      SELECT @gln_responsavel = GLN
      FROM LOJA
      WHERE codigo_interno = @codigo_interno;
    END;

    -- Inserir o evento
    INSERT INTO EVENTO
    (
      tipo, data_hora, local, latitude, longitude,
      temperatura, origem_transporte, destino_transporte,
      motivo_correcao, observacoes, ordem_no_lote,
      cod_lote, GLN, codigo_interno, id_user,
      id_evento_corrigido
    )
    VALUES
    (
      @tipo, @data_hora, @local, @latitude, @longitude,
      @temperatura, @origem_transporte, @destino_transporte,
      @motivo_correcao, @observacoes, @ordem_no_lote,
      @cod_lote, @GLN, @codigo_interno, @id_user,
      @id_evento_corrigido
    );

    -- Obter o identificador do evento criado
    SET @idevento = CONVERT(INT, SCOPE_IDENTITY());

    -- Gerar o valor aleatorio
    SET @valor_alea = CONVERT(BIGINT, CRYPT_GEN_RANDOM(8));

    -- Calcular o hash atual
    SET @hash_atual = dbo.FN_CalcularHash(
      @cod_lote,
      @idevento,
      @tipo,
      @gln_responsavel,
      @local,
      @data_hora,
      @temperatura,
      @hash_ant,
      @valor_alea
    );

    -- Inserir o bloco
    INSERT INTO BLOCO
    (
      hash_ant, hash_atual, valor_alea,
      cod_lote, idevento
    )
    VALUES
    (
      @hash_ant, @hash_atual, @valor_alea,
      @cod_lote, @idevento
    );

    COMMIT TRANSACTION;

  END TRY
  BEGIN CATCH

    IF XACT_STATE() <> 0
      ROLLBACK TRANSACTION;

    SET @idevento = NULL;

    THROW;

  END CATCH;
END;
GO