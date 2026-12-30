USE TP_BASEDADOS;
GO

CREATE OR ALTER TRIGGER dbo.TR_AlertaAtivo
ON ALERTA
AFTER INSERT
AS
BEGIN
  SET NOCOUNT ON;

  INSERT INTO HISTORICOALERTA (estado, id_alerta)
  SELECT 'Ativo', id_alerta
  FROM inserted;
END;
GO

CREATE OR ALTER FUNCTION dbo.FN_ClassificarAlerta
(
  @ocorrencia VARCHAR(30)
)
RETURNS INT
AS
BEGIN
  RETURN CASE
    WHEN @ocorrencia IN (
      'QuebraFrioGrave', 'Recolha', 'CadeiaComprometida'
    ) THEN 4

    WHEN @ocorrencia IN (
      'QuebraFrioModerada', 'AtrasoGrave'
    ) THEN 3

    WHEN @ocorrencia IN (
      'AtrasoModerado', 'ValidadeProxima',
      'FornecedorReincidente', 'TransitoElevado'
    ) THEN 2

    WHEN @ocorrencia = 'Conforme' THEN 1

    ELSE NULL
  END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SP_GerarAlerta
  @cod_lote VARCHAR(30),
  @ocorrencia VARCHAR(30),
  @motivo NVARCHAR(500)
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @gravidade INT;
  DECLARE @prioridade VARCHAR(10);

  SET @gravidade = dbo.FN_ClassificarAlerta(@ocorrencia);

  IF @gravidade IS NULL
    THROW 50501, 'Ocorrencia invalida.', 1;

  IF NOT EXISTS (
    SELECT 1 FROM LOTE
    WHERE cod_lote = @cod_lote
  )
    THROW 50502, 'Lote inexistente.', 1;

  -- Sem ocorrências não é necessário criar alerta
  IF @gravidade = 1
    RETURN;

  -- Determinar prioridade
  SET @prioridade = CASE
    WHEN @ocorrencia IN (
      'QuebraFrioGrave', 'QuebraFrioModerada',
      'Recolha', 'CadeiaComprometida'
    ) THEN 'Alta'

    WHEN @ocorrencia IN (
      'AtrasoGrave', 'AtrasoModerado', 'ValidadeProxima'
    ) THEN 'Media'

    ELSE 'Baixa'
  END;

  -- Evitar alertas ativos repetidos com o mesmo motivo
  INSERT INTO ALERTA
    (prioridade, gravidade, motivo, cod_lote)
  SELECT @prioridade, @gravidade, @motivo, @cod_lote
  WHERE NOT EXISTS (
    SELECT 1
    FROM ALERTA A WITH (UPDLOCK, HOLDLOCK)
    WHERE A.cod_lote = @cod_lote
      AND A.motivo = @motivo
      AND (
        SELECT TOP 1 H.estado
        FROM HISTORICOALERTA H
        WHERE H.id_alerta = A.id_alerta
        ORDER BY H.data_hora DESC, H.id_mudanca DESC
      ) = 'Ativo'
  );
END;
GO

CREATE OR ALTER PROCEDURE dbo.SP_VerificarCadeiaFrio
  @idevento INT
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @cod_lote VARCHAR(30);
  DECLARE @temperatura DECIMAL(5,2);
  DECLARE @t_min DECIMAL(5,2);
  DECLARE @t_max DECIMAL(5,2);
  DECLARE @data_hora DATETIME2(0);
  DECLARE @ordem INT;
  DECLARE @ultima_normal INT;
  DECLARE @inicio DATETIME2(0);
  DECLARE @desvio DECIMAL(6,2);
  DECLARE @ocorrencia VARCHAR(30);
  DECLARE @motivo NVARCHAR(500);

  -- Obter temperatura e limites do produto
  SELECT
    @cod_lote = E.cod_lote,
    @temperatura = E.temperatura,
    @data_hora = E.data_hora,
    @ordem = E.ordem_no_lote,
    @t_min = P.t_min,
    @t_max = P.t_max
  FROM EVENTO E
  JOIN LOTE L ON E.cod_lote = L.cod_lote
  JOIN PRODUTO P ON L.EAN = P.EAN
  WHERE E.idevento = @idevento;

  IF @temperatura IS NULL
    RETURN;

  IF @temperatura BETWEEN @t_min AND @t_max
    RETURN;

  -- Encontrar a última leitura normal
  SELECT @ultima_normal = ISNULL(MAX(ordem_no_lote), 0)
  FROM EVENTO
  WHERE cod_lote = @cod_lote
    AND ordem_no_lote < @ordem
    AND temperatura BETWEEN @t_min AND @t_max;

  -- Encontrar o início da quebra e o maior desvio
  SELECT
    @inicio = MIN(data_hora),
    @desvio = MAX(
      CASE
        WHEN temperatura > @t_max THEN temperatura - @t_max
        ELSE @t_min - temperatura
      END
    )
  FROM EVENTO
  WHERE cod_lote = @cod_lote
    AND ordem_no_lote > @ultima_normal
    AND ordem_no_lote <= @ordem
    AND (temperatura < @t_min OR temperatura > @t_max);

  -- Gerar alerta após mais de 30 minutos
  IF @data_hora > DATEADD(MINUTE, 30, @inicio)
  BEGIN
    SET @ocorrencia = CASE
      WHEN @desvio >= 3 THEN 'QuebraFrioGrave'
      ELSE 'QuebraFrioModerada'
    END;

    SET @motivo = @ocorrencia + ' desde '
      + CONVERT(VARCHAR(19), @inicio, 120);

    EXEC dbo.SP_GerarAlerta
      @cod_lote = @cod_lote,
      @ocorrencia = @ocorrencia,
      @motivo = @motivo;
  END;
END;
GO

CREATE OR ALTER TRIGGER dbo.TR_VerificarCadeiaFrio
ON EVENTO
AFTER INSERT
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @idevento INT;

  DECLARE eventos CURSOR LOCAL FAST_FORWARD FOR
    SELECT idevento
    FROM inserted
    WHERE temperatura IS NOT NULL
    ORDER BY cod_lote, ordem_no_lote;

  OPEN eventos;

  FETCH NEXT FROM eventos INTO @idevento;

  WHILE @@FETCH_STATUS = 0
  BEGIN
    EXEC dbo.SP_VerificarCadeiaFrio
      @idevento = @idevento;

    FETCH NEXT FROM eventos INTO @idevento;
  END;

  CLOSE eventos;
  DEALLOCATE eventos;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SP_VerificarAtraso
  @idevento INT
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @cod_lote VARCHAR(30);
  DECLARE @data_hora DATETIME2(0);
  DECLARE @data_anterior DATETIME2(0);
  DECLARE @ordem INT;
  DECLARE @perecivel BIT;
  DECLARE @motivo NVARCHAR(500);

  SELECT
    @cod_lote = E.cod_lote,
    @data_hora = E.data_hora,
    @ordem = E.ordem_no_lote,
    @perecivel = P.perecivel
  FROM EVENTO E
  JOIN LOTE L ON E.cod_lote = L.cod_lote
  JOIN PRODUTO P ON L.EAN = P.EAN
  WHERE E.idevento = @idevento;

  IF @perecivel = 0
    RETURN;

  -- Obter o evento anterior
  SELECT TOP 1 @data_anterior = data_hora
  FROM EVENTO
  WHERE cod_lote = @cod_lote
    AND ordem_no_lote < @ordem
  ORDER BY ordem_no_lote DESC;

  -- Verificar atraso superior a 24 horas
  IF @data_hora > DATEADD(HOUR, 24, @data_anterior)
  BEGIN
    SET @motivo = 'Atraso superior a 24 horas no evento '
      + CONVERT(VARCHAR(20), @idevento);

    EXEC dbo.SP_GerarAlerta
      @cod_lote = @cod_lote,
      @ocorrencia = 'AtrasoGrave',
      @motivo = @motivo;
  END;
END;
GO

CREATE OR ALTER TRIGGER dbo.TR_VerificarAtraso
ON EVENTO
AFTER INSERT
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @idevento INT;

  DECLARE eventos CURSOR LOCAL FAST_FORWARD FOR
    SELECT idevento
    FROM inserted
    ORDER BY cod_lote, ordem_no_lote;

  OPEN eventos;

  FETCH NEXT FROM eventos INTO @idevento;

  WHILE @@FETCH_STATUS = 0
  BEGIN
    EXEC dbo.SP_VerificarAtraso
      @idevento = @idevento;

    FETCH NEXT FROM eventos INTO @idevento;
  END;

  CLOSE eventos;
  DEALLOCATE eventos;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SP_VerificarRecolha
  @cod_lote VARCHAR(30)
AS
BEGIN
  SET NOCOUNT ON;

  -- Verificar se o lote foi recolhido
  IF EXISTS (
    SELECT 1
    FROM EVENTO
    WHERE cod_lote = @cod_lote
      AND tipo = 'Recolha'
  )
  AND EXISTS (
    SELECT 1
    FROM LOJA
    WHERE dbo.FN_StockDisponivel(
      @cod_lote, codigo_interno
    ) > 0
  )
  BEGIN
    EXEC dbo.SP_GerarAlerta
      @cod_lote = @cod_lote,
      @ocorrencia = 'Recolha',
      @motivo = 'Lote recolhido com stock em loja.';
  END;
END;
GO

CREATE OR ALTER TRIGGER dbo.TR_AlertaRecolha
ON EVENTO
AFTER INSERT
AS
BEGIN
  SET NOCOUNT ON;

  DECLARE @cod_lote VARCHAR(30);

  DECLARE lotes CURSOR LOCAL FAST_FORWARD FOR
    SELECT DISTINCT cod_lote
    FROM inserted
    WHERE tipo = 'Recolha';

  OPEN lotes;

  FETCH NEXT FROM lotes INTO @cod_lote;

  WHILE @@FETCH_STATUS = 0
  BEGIN
    EXEC dbo.SP_VerificarRecolha
      @cod_lote = @cod_lote;

    FETCH NEXT FROM lotes INTO @cod_lote;
  END;

  CLOSE lotes;
  DEALLOCATE lotes;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SP_VerificarValidade
    @cod_lote VARCHAR(30),
    @data_referencia DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @data_referencia IS NULL
        SET @data_referencia = CAST(GETDATE() AS DATE);

    IF EXISTS (
        SELECT 1
        FROM LOTE L
        WHERE L.cod_lote = @cod_lote
          AND L.data_validade < DATEADD(DAY, 7, @data_referencia)
          AND (
              EXISTS (
                  SELECT 1
                  FROM LOJA LJ
                  WHERE dbo.FN_StockDisponivel(
                      L.cod_lote, LJ.codigo_interno
                  ) > 0
              )
              OR (
                  SELECT TOP 1 E.tipo
                  FROM EVENTO E
                  WHERE E.cod_lote = L.cod_lote
                    AND E.tipo <> 'Correcao'
                  ORDER BY E.ordem_no_lote DESC
              ) = 'Armazenamento'
          )
          AND (
              SELECT TOP 1 H.estado
              FROM HISTORICOLOTE H
              WHERE H.cod_lote = L.cod_lote
              ORDER BY H.data_hora DESC, H.id_mudanca DESC
          ) = 'Disponivel'
    )
    BEGIN
        EXEC dbo.SP_GerarAlerta
            @cod_lote = @cod_lote,
            @ocorrencia = 'ValidadeProxima',
            @motivo = 'Lote com validade inferior a 7 dias ou expirada.';
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SP_VerificarAlertasPendentes
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @cod_lote VARCHAR(30);

    DECLARE lotes CURSOR LOCAL FAST_FORWARD FOR
        SELECT cod_lote
        FROM LOTE;

    OPEN lotes;

    FETCH NEXT FROM lotes INTO @cod_lote;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC dbo.SP_VerificarValidade
            @cod_lote = @cod_lote;

        EXEC dbo.SP_VerificarRecolha
            @cod_lote = @cod_lote;

        FETCH NEXT FROM lotes INTO @cod_lote;
    END;

    CLOSE lotes;
    DEALLOCATE lotes;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SP_VerificarReincidencia
    @cod_lote VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @gln CHAR(13);
    DECLARE @quantidade INT;
    DECLARE @lote_alerta VARCHAR(30);
    DECLARE @motivo NVARCHAR(500);
    DECLARE @inicio_mes DATE;

    SET @inicio_mes = DATEFROMPARTS(
        YEAR(GETDATE()), MONTH(GETDATE()), 1
    );

    SELECT @gln = GLN
    FROM LOTE
    WHERE cod_lote = @cod_lote;

    -- Contar alertas do fornecedor no mês atual
    SELECT
        @quantidade = COUNT(*),
        @lote_alerta = MIN(A.cod_lote)
    FROM ALERTA A
    JOIN LOTE L ON A.cod_lote = L.cod_lote
    WHERE L.GLN = @gln
      AND A.data_hora >= @inicio_mes
      AND A.data_hora < DATEADD(MONTH, 1, @inicio_mes)
      AND A.motivo NOT LIKE 'Fornecedor reincidente%';

    IF @quantidade > 5
    BEGIN
        SET @motivo = 'Fornecedor reincidente: '
            + @gln + ' - '
            + CONVERT(CHAR(7), @inicio_mes, 120);

        -- Evitar alertas de reincidência repetidos
        IF NOT EXISTS (
            SELECT 1
            FROM ALERTA
            WHERE motivo = @motivo
        )
        BEGIN
            EXEC dbo.SP_GerarAlerta
                @cod_lote = @lote_alerta,
                @ocorrencia = 'FornecedorReincidente',
                @motivo = @motivo;
        END;
    END;
END;
GO

CREATE OR ALTER TRIGGER dbo.TR_FornecedorReincidente
ON ALERTA
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @cod_lote VARCHAR(30);

    DECLARE lotes CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT cod_lote
        FROM inserted
        WHERE motivo NOT LIKE 'Fornecedor reincidente%';

    OPEN lotes;

    FETCH NEXT FROM lotes INTO @cod_lote;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC dbo.SP_VerificarReincidencia
            @cod_lote = @cod_lote;

        FETCH NEXT FROM lotes INTO @cod_lote;
    END;

    CLOSE lotes;
    DEALLOCATE lotes;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SP_VerificarTransito
    @idevento INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @cod_lote VARCHAR(30);
    DECLARE @ean CHAR(13);
    DECLARE @data_hora DATETIME2(0);
    DECLARE @ordem INT;
    DECLARE @tempo DECIMAL(19,3);
    DECLARE @media DECIMAL(19,3);

    SELECT
        @cod_lote = E.cod_lote,
        @ean = L.EAN,
        @data_hora = E.data_hora,
        @ordem = E.ordem_no_lote
    FROM EVENTO E
    JOIN LOTE L ON E.cod_lote = L.cod_lote
    WHERE E.idevento = @idevento
      AND E.tipo = 'Recepcao';

    IF @cod_lote IS NULL
        RETURN;

    -- Identificar receções e respetivas receções anteriores
    ;WITH Rececoes AS (
        SELECT
            E.cod_lote,
            E.data_hora,
            E.ordem_no_lote,
            LAG(E.ordem_no_lote, 1, 0) OVER (
                PARTITION BY E.cod_lote
                ORDER BY E.ordem_no_lote
            ) AS ordem_anterior
        FROM EVENTO E
        JOIN LOTE L ON E.cod_lote = L.cod_lote
        WHERE L.EAN = @ean
          AND E.tipo = 'Recepcao'
          AND (
              (E.cod_lote = @cod_lote
               AND E.ordem_no_lote <= @ordem)
              OR
              (E.cod_lote <> @cod_lote
               AND E.data_hora < @data_hora)
          )
    ),
    Tempos AS (
        SELECT
            R.cod_lote,
            SUM(DATEDIFF_BIG(MINUTE, T.inicio, R.data_hora))
                AS minutos
        FROM Rececoes R
        CROSS APPLY (
            SELECT MIN(E.data_hora) AS inicio
            FROM EVENTO E
            WHERE E.cod_lote = R.cod_lote
              AND E.tipo = 'Transporte'
              AND E.ordem_no_lote > R.ordem_anterior
              AND E.ordem_no_lote < R.ordem_no_lote
        ) T
        WHERE T.inicio IS NOT NULL
        GROUP BY R.cod_lote
    )
    SELECT
        @tempo = MAX(CASE
            WHEN cod_lote = @cod_lote THEN minutos
        END),
        @media = AVG(CASE
            WHEN cod_lote <> @cod_lote
            THEN CAST(minutos AS DECIMAL(19,3))
        END)
    FROM Tempos;

    IF @media > 0 AND @tempo > 2 * @media
    BEGIN
        EXEC dbo.SP_GerarAlerta
            @cod_lote = @cod_lote,
            @ocorrencia = 'TransitoElevado',
            @motivo = 'Tempo de transito superior ao dobro da media historica.';
    END;
END;
GO

CREATE OR ALTER TRIGGER dbo.TR_VerificarTransito
ON EVENTO
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @idevento INT;

    DECLARE eventos CURSOR LOCAL FAST_FORWARD FOR
        SELECT idevento
        FROM inserted
        WHERE tipo = 'Recepcao'
        ORDER BY cod_lote, ordem_no_lote;

    OPEN eventos;

    FETCH NEXT FROM eventos INTO @idevento;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC dbo.SP_VerificarTransito
            @idevento = @idevento;

        FETCH NEXT FROM eventos INTO @idevento;
    END;

    CLOSE eventos;
    DEALLOCATE eventos;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SP_ResolverAlerta
    @id_alerta INT,
    @id_user INT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @cod_lote VARCHAR(30);
        DECLARE @estado VARCHAR(20);

        SELECT @cod_lote = cod_lote
        FROM ALERTA WITH (UPDLOCK, HOLDLOCK)
        WHERE id_alerta = @id_alerta;

        IF @cod_lote IS NULL
            THROW 50503, 'Alerta inexistente.', 1;

        -- Verificar permissões do utilizador
        IF NOT EXISTS (
            SELECT 1
            FROM UTILIZADOR U
            JOIN LOTE L ON L.cod_lote = @cod_lote
            WHERE U.id_user = @id_user
              AND (
                  (U.perfil = 'Operador' AND (
                      U.GLN = L.GLN
                      OR EXISTS (
                          SELECT 1
                          FROM EVENTO E
                          WHERE E.cod_lote = L.cod_lote
                            AND E.GLN = U.GLN
                      )
                  ))
                  OR
                  (U.perfil = 'Gestor' AND EXISTS (
                      SELECT 1
                      FROM RECEPCAOEMLOJA R
                      JOIN EVENTO E ON R.idevento = E.idevento
                      WHERE E.cod_lote = L.cod_lote
                        AND R.codigo_interno = U.codigo_interno
                  ))
              )
        )
            THROW 50504, 'Utilizador sem permissao.', 1;

        -- Consultar estado atual
        SELECT TOP 1 @estado = estado
        FROM HISTORICOALERTA
        WHERE id_alerta = @id_alerta
        ORDER BY data_hora DESC, id_mudanca DESC;

        IF @estado IS NULL OR @estado <> 'Ativo'
            THROW 50505, 'O alerta nao esta ativo.', 1;

        -- Registar resolução no histórico
        INSERT INTO HISTORICOALERTA
            (estado, id_alerta, id_user)
        VALUES
            ('Resolvido', @id_alerta, @id_user);

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;

        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SP_ConfigurarNotificacoes
    @id_user INT,
    @ativo BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF @ativo IS NULL
        THROW 50506, 'Estado de notificacao invalido.', 1;

    UPDATE UTILIZADOR
    SET notifica_alertas_alta = @ativo
    WHERE id_user = @id_user;

    IF @@ROWCOUNT = 0
        THROW 50507, 'Utilizador inexistente.', 1;
END;
GO