USE TP_BASEDADOS;
GO

CREATE OR ALTER VIEW dbo.VW_AlertasAtivos
AS
SELECT
    A.id_alerta,
    A.data_hora,
    A.prioridade,
    A.gravidade,
    A.motivo,
    A.cod_lote,
    P.nome AS produto,
    H.estado
FROM ALERTA A
JOIN LOTE L ON A.cod_lote = L.cod_lote
JOIN PRODUTO P ON L.EAN = P.EAN
CROSS APPLY (
    SELECT TOP 1 estado
    FROM HISTORICOALERTA
    WHERE id_alerta = A.id_alerta
    ORDER BY data_hora DESC, id_mudanca DESC
) H
WHERE H.estado = 'Ativo';
GO

CREATE OR ALTER VIEW dbo.VW_ProdutosPorLoja
AS
SELECT DISTINCT
    R.codigo_interno,
    L.cod_lote,
    P.EAN,
    P.nome AS produto,
    P.categoria,
    L.data_validade,
    H.estado,
    dbo.FN_StockDisponivel(
        L.cod_lote, R.codigo_interno
    ) AS stock
FROM RECEPCAOEMLOJA R
JOIN EVENTO E ON R.idevento = E.idevento
JOIN LOTE L ON E.cod_lote = L.cod_lote
JOIN PRODUTO P ON L.EAN = P.EAN
CROSS APPLY (
    SELECT TOP 1 estado
    FROM HISTORICOLOTE
    WHERE cod_lote = L.cod_lote
    ORDER BY data_hora DESC, id_mudanca DESC
) H;
GO

CREATE OR ALTER VIEW dbo.VW_AlertasPorLoja
AS
SELECT
    P.codigo_interno,
    A.id_alerta,
    A.data_hora,
    A.cod_lote,
    A.produto,
    A.prioridade,
    A.gravidade,
    A.motivo,
    A.estado,
    P.stock
FROM dbo.VW_AlertasAtivos A
JOIN dbo.VW_ProdutosPorLoja P
    ON A.cod_lote = P.cod_lote;
GO