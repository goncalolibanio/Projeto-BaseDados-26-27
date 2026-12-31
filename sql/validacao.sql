USE TP_BASEDADOS;
GO

CREATE OR ALTER PROCEDURE dbo.SP_VerificarCadeiaLote
  @cod_lote VARCHAR(30),
  @resultado VARCHAR(20) OUTPUT,
  @ponto_falha INT OUTPUT
AS
BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT ON;

  SET @ponto_falha = NULL;

  BEGIN TRY
    BEGIN TRANSACTION;

    -- Garantir que o lote existe e bloquear novas insercoes
    IF NOT EXISTS (
      SELECT 1
      FROM LOTE WITH (UPDLOCK, HOLDLOCK)
      WHERE cod_lote = @cod_lote
    )
      THROW 50301, 'Lote inexistente.', 1;

    -- Recalcular os hashes e verificar o encadeamento
    ;WITH Cadeia AS
    (
      SELECT
        E.ordem_no_lote,
        B.idbloco,
        B.cod_lote AS lote_bloco,
        B.hash_ant,
        B.hash_atual,

        ROW_NUMBER() OVER (
          ORDER BY E.ordem_no_lote
        ) AS ordem_esperada,

        LAG(B.hash_atual, 1, REPLICATE('0', 64)) OVER (
          ORDER BY E.ordem_no_lote
        ) AS hash_anterior_esperado,

        dbo.FN_CalcularHash(
          E.cod_lote,
          E.idevento,
          E.tipo,
          COALESCE(E.GLN, L.GLN),
          E.local,
          E.data_hora,
          E.temperatura,
          B.hash_ant,
          B.valor_alea
        ) AS hash_recalculado

      FROM EVENTO E
      LEFT JOIN BLOCO B ON E.idevento = B.idevento
      LEFT JOIN LOJA L ON E.codigo_interno = L.codigo_interno
      WHERE E.cod_lote = @cod_lote
    )

    -- Identificar a primeira irregularidade
    SELECT @ponto_falha = MIN(ordem_no_lote)
    FROM Cadeia
    WHERE idbloco IS NULL
       OR lote_bloco <> @cod_lote
       OR ordem_no_lote <> ordem_esperada
       OR hash_anterior_esperado IS NULL
       OR hash_ant <> hash_anterior_esperado
       OR hash_atual <> hash_recalculado;

    -- Detetar blocos associados a eventos de outro lote
    IF @ponto_falha IS NULL
    BEGIN
      SELECT @ponto_falha = MIN(E.ordem_no_lote)
      FROM BLOCO B
      INNER JOIN EVENTO E ON B.idevento = E.idevento
      WHERE B.cod_lote = @cod_lote
        AND E.cod_lote <> @cod_lote;
    END;

    SET @resultado = CASE
      WHEN @ponto_falha IS NULL THEN 'Valida'
      ELSE 'Comprometida'
    END;

    COMMIT TRANSACTION;

  END TRY
  BEGIN CATCH

    IF XACT_STATE() <> 0
      ROLLBACK TRANSACTION;

    THROW;

  END CATCH;
END;
GO


CREATE OR ALTER PROCEDURE dbo.SP_ValidarLote
  @cod_lote VARCHAR(30),
  @id_user INT
AS
BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT ON;

  DECLARE @id_pedido INT;
  DECLARE @resultado VARCHAR(20);
  DECLARE @ponto_falha INT;

  -- Verificar permissoes e identidade do utilizador
  IF NOT EXISTS (
    SELECT 1
    FROM UTILIZADOR
    WHERE id_user = @id_user
      AND perfil IN ('Administrador', 'Consumidor')
      AND (
        username = ORIGINAL_LOGIN()
        OR IS_SRVROLEMEMBER('sysadmin') = 1
      )
  )
    THROW 50302, 'Utilizador sem permissao para validar cadeias.', 1;

  BEGIN TRY
    BEGIN TRANSACTION;

    -- Registar pedido de validacao
    INSERT INTO PEDIDOVALIDACAO (ambito, id_user)
    VALUES ('Individual', @id_user);

    SET @id_pedido = CONVERT(INT, SCOPE_IDENTITY());

    -- Validar a cadeia
    EXEC dbo.SP_VerificarCadeiaLote
      @cod_lote = @cod_lote,
      @resultado = @resultado OUTPUT,
      @ponto_falha = @ponto_falha OUTPUT;

    -- Guardar resultado na auditoria
    INSERT INTO RESULTADOVALIDACAO
    (
      resultado, ponto_falha, id_pedido, cod_lote
    )
    VALUES
    (
      @resultado, @ponto_falha, @id_pedido, @cod_lote
    );

    COMMIT TRANSACTION;

    SELECT @id_pedido AS id_pedido,
           @cod_lote AS cod_lote,
           @resultado AS resultado,
           @ponto_falha AS ponto_falha;

  END TRY
  BEGIN CATCH

    IF XACT_STATE() <> 0
      ROLLBACK TRANSACTION;

    THROW;

  END CATCH;
END;
GO


CREATE OR ALTER PROCEDURE dbo.SP_ValidarTodasCadeias
  @id_user INT
AS
BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT ON;

  DECLARE @id_pedido INT;
  DECLARE @cod_lote VARCHAR(30);
  DECLARE @resultado VARCHAR(20);
  DECLARE @ponto_falha INT;

  -- Verificar permissoes e identidade do administrador
  IF NOT EXISTS (
    SELECT 1
    FROM UTILIZADOR
    WHERE id_user = @id_user
      AND perfil = 'Administrador'
      AND (
        username = ORIGINAL_LOGIN()
        OR IS_SRVROLEMEMBER('sysadmin') = 1
      )
  )
    THROW 50303, 'Validacao global reservada a administradores.', 1;

  BEGIN TRY
    BEGIN TRANSACTION;

    -- Registar pedido global
    INSERT INTO PEDIDOVALIDACAO (ambito, id_user)
    VALUES ('Global', @id_user);

    SET @id_pedido = CONVERT(INT, SCOPE_IDENTITY());

    -- Criar cursor para percorrer os lotes
    DECLARE cursor_lotes CURSOR LOCAL STATIC READ_ONLY FOR
      SELECT cod_lote
      FROM LOTE
      ORDER BY cod_lote;

    OPEN cursor_lotes;

    FETCH NEXT FROM cursor_lotes INTO @cod_lote;

    WHILE @@FETCH_STATUS = 0
    BEGIN

      -- Validar a cadeia atual
      EXEC dbo.SP_VerificarCadeiaLote
        @cod_lote = @cod_lote,
        @resultado = @resultado OUTPUT,
        @ponto_falha = @ponto_falha OUTPUT;

      -- Registar resultado individual
      INSERT INTO RESULTADOVALIDACAO
      (
        resultado, ponto_falha, id_pedido, cod_lote
      )
      VALUES
      (
        @resultado, @ponto_falha, @id_pedido, @cod_lote
      );

      FETCH NEXT FROM cursor_lotes INTO @cod_lote;

    END;

    CLOSE cursor_lotes;
    DEALLOCATE cursor_lotes;

    COMMIT TRANSACTION;

    -- Apresentar os resultados
    SELECT *
    FROM RESULTADOVALIDACAO
    WHERE id_pedido = @id_pedido
    ORDER BY cod_lote;

  END TRY
  BEGIN CATCH

    IF CURSOR_STATUS('local', 'cursor_lotes') >= 0
      CLOSE cursor_lotes;

    IF CURSOR_STATUS('local', 'cursor_lotes') >= -1
      DEALLOCATE cursor_lotes;

    IF XACT_STATE() <> 0
      ROLLBACK TRANSACTION;

    THROW;

  END CATCH;
END;
GO