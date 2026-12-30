USE TP_BASEDADOS;
GO

CREATE OR ALTER VIEW dbo.VW_EstatisticasLoja
AS
SELECT
    LJ.codigo_interno,
    L.total_lotes,
    L.lotes_com_stock,
    L.lotes_validade_proxima,
    A.alertas_ativos,
    A.alertas_nivel_3,
    A.alertas_nivel_4
FROM LOJA LJ
OUTER APPLY (
    SELECT
        COUNT(*) AS total_lotes,
        COUNT(CASE WHEN stock > 0
            THEN 1 END) AS lotes_com_stock,
        COUNT(CASE
            WHEN stock > 0
             AND estado = 'Disponivel'
             AND data_validade < DATEADD(DAY, 7, CAST(GETDATE() AS DATE))
            THEN 1 END) AS lotes_validade_proxima
    FROM dbo.VW_ProdutosPorLoja
    WHERE codigo_interno = LJ.codigo_interno
) L
OUTER APPLY (
    SELECT
        COUNT(*) AS alertas_ativos,
        COUNT(CASE WHEN gravidade = 3
            THEN 1 END) AS alertas_nivel_3,
        COUNT(CASE WHEN gravidade = 4
            THEN 1 END) AS alertas_nivel_4
    FROM dbo.VW_AlertasPorLoja
    WHERE codigo_interno = LJ.codigo_interno
) A;
GO

CREATE OR ALTER VIEW dbo.VW_NovosLotesLoja
AS
WITH PrimeirasRececoes AS (
    SELECT
        R.codigo_interno,
        E.cod_lote,
        MIN(E.data_hora) AS primeira_rececao
    FROM RECEPCAOEMLOJA R
    JOIN EVENTO E ON R.idevento = E.idevento
    GROUP BY R.codigo_interno, E.cod_lote
)
SELECT
    R.codigo_interno,
    L.GLN,
    EM.nome AS fornecedor,
    L.origem_pais,
    COUNT(*) AS quantidade_lotes
FROM PrimeirasRececoes R
JOIN LOTE L ON R.cod_lote = L.cod_lote
JOIN EMPRESA EM ON L.GLN = EM.GLN
WHERE R.primeira_rececao >= DATEADD(MONTH, -1, GETDATE())
  AND R.primeira_rececao <= GETDATE()
GROUP BY
    R.codigo_interno, L.GLN,
    EM.nome, L.origem_pais;
GO

CREATE OR ALTER VIEW dbo.VW_EvolucaoCadeiaFrioLoja
AS
SELECT
    P.codigo_interno,
    YEAR(A.data_hora) AS ano,
    MONTH(A.data_hora) AS mes,
    COUNT(*) AS quantidade_quebras
FROM ALERTA A
JOIN dbo.VW_ProdutosPorLoja P
    ON A.cod_lote = P.cod_lote
WHERE A.motivo LIKE 'QuebraFrio%'
GROUP BY
    P.codigo_interno,
    YEAR(A.data_hora),
    MONTH(A.data_hora);
GO