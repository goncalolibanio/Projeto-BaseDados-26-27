USE TP_BASEDADOS;
GO

-- Evitar uma importação duplicada
IF EXISTS (SELECT 1 FROM EVENTO)
    THROW 50200, 'A tabela EVENTO nao esta vazia.', 1;

DECLARE
    @lote VARCHAR(30),
    @ordem INT,
    @tipo VARCHAR(30),
    @data DATETIME2(0),
    @local NVARCHAR(250),
    @lat DECIMAL(9,6),
    @lon DECIMAL(9,6),
    @temp DECIMAL(5,2),
    @gln CHAR(13),
    @loja VARCHAR(10),
    @user INT,
    @evento INT,
    @obs NVARCHAR(500),
    @rota NVARCHAR(500),
    @origem NVARCHAR(150),
    @destino NVARCHAR(150),
    @ordem_corrigida INT,
    @evento_corrigido INT,
    @motivo NVARCHAR(500);

DECLARE cursor_eventos CURSOR LOCAL FAST_FORWARD FOR
SELECT C.codigo_lote, C.ordem, C.tipo_evento,
       C.data_hora, C.localizacao,
       CONVERT(DECIMAL(9,6), C.latitude),
       CONVERT(DECIMAL(9,6), C.longitude),
       CONVERT(DECIMAL(5,2), NULLIF(C.temperatura, '')),
       E.GLN, L.codigo_interno,
       U.id_user, C.observacoes,
       R.observacoes, C.ordem_corrigida
FROM EVENTOS_CSV C
LEFT JOIN EMPRESA E ON C.gln_entidade = E.GLN
LEFT JOIN LOJA L ON C.gln_entidade = L.GLN
OUTER APPLY (
    SELECT TOP 1 id_user
    FROM UTILIZADOR
    WHERE (perfil = 'Operador' AND GLN = E.GLN)
       OR (perfil = 'Gestor' AND codigo_interno = L.codigo_interno)
    ORDER BY id_user
) U
OUTER APPLY (
    SELECT TOP 1 observacoes
    FROM EVENTOS_CSV R
    WHERE R.codigo_lote = C.codigo_lote
      AND R.ordem <= C.ordem
      AND R.tipo_evento = 'Transporte'
      AND (R.ordem = C.ordem OR R.documento_ref = C.documento_ref)
      AND R.observacoes LIKE N'%→%'
    ORDER BY R.ordem DESC
) R
ORDER BY C.codigo_lote, C.ordem;

BEGIN TRY
    BEGIN TRANSACTION;

    OPEN cursor_eventos;

    FETCH NEXT FROM cursor_eventos INTO
        @lote, @ordem, @tipo, @data, @local,
        @lat, @lon, @temp, @gln, @loja,
        @user, @obs, @rota, @ordem_corrigida;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @origem = NULL;
        SET @destino = NULL;
        SET @motivo = NULL;
        SET @evento_corrigido = NULL;

        IF @tipo = 'Transporte'
        BEGIN
            SET @origem = TRIM(
                LEFT(@rota, CHARINDEX(N'→', @rota) - 1)
            );

            SET @destino = TRIM(
                SUBSTRING(@rota, CHARINDEX(N'→', @rota) + 1, 150)
            );
        END;

        IF @tipo = 'Correcao'
        BEGIN
            SET @motivo = @obs;

            SELECT @evento_corrigido = idevento
            FROM EVENTO
            WHERE cod_lote = @lote
              AND ordem_no_lote = @ordem_corrigida;
        END;

        EXEC dbo.SP_RegistarEvento
            @cod_lote = @lote,
            @tipo = @tipo,
            @data_hora = @data,
            @local = @local,
            @latitude = @lat,
            @longitude = @lon,
            @id_user = @user,
            @idevento = @evento OUTPUT,
            @temperatura = @temp,
            @GLN = @gln,
            @codigo_interno = @loja,
            @origem_transporte = @origem,
            @destino_transporte = @destino,
            @motivo_correcao = @motivo,
            @observacoes = @obs,
            @id_evento_corrigido = @evento_corrigido;

        FETCH NEXT FROM cursor_eventos INTO
            @lote, @ordem, @tipo, @data, @local,
            @lat, @lon, @temp, @gln, @loja,
            @user, @obs, @rota, @ordem_corrigida;
    END;

    CLOSE cursor_eventos;
    DEALLOCATE cursor_eventos;

    COMMIT TRANSACTION;

    PRINT 'Importacao concluida.';

END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;