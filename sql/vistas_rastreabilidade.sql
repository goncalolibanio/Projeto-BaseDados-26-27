USE TP_BASEDADOS;
GO

CREATE OR ALTER VIEW dbo.VW_EstadoCadeias AS
SELECT L.cod_lote,
       COALESCE(R.resultado, 'Nao validada') AS estado,
       R.ponto_falha,
       R.data_hora AS ultima_validacao
FROM LOTE L
OUTER APPLY (
    SELECT TOP 1 RV.resultado, RV.ponto_falha, P.data_hora
    FROM RESULTADOVALIDACAO RV
    JOIN PEDIDOVALIDACAO P ON RV.id_pedido = P.id_pedido
    WHERE RV.cod_lote = L.cod_lote
    ORDER BY P.data_hora DESC, P.id_pedido DESC
) R;
GO

SELECT * FROM dbo.VW_EstadoCadeias;

CREATE OR ALTER VIEW dbo.VW_RastreabilidadeLotes AS
SELECT L.cod_lote, L.EAN, P.nome, L.origem_pais,
       L.data_prod, L.data_validade
FROM LOTE L
JOIN PRODUTO P ON L.EAN = P.EAN;
GO

CREATE OR ALTER VIEW dbo.VW_RastreabilidadeEventos AS
SELECT EV.cod_lote, EV.tipo, EV.data_hora, EV.local,
       EV.temperatura, EV.ordem_no_lote,
       COALESCE(E.nome, N'Loja - ' + L.cidade) AS responsavel
FROM EVENTO EV
LEFT JOIN EMPRESA E ON EV.GLN = E.GLN
LEFT JOIN LOJA L ON EV.codigo_interno = L.codigo_interno;
GO

CREATE OR ALTER VIEW dbo.VW_RastreabilidadeCertificacoes AS
SELECT DISTINCT EV.cod_lote, E.nome, C.designacao,
       C.organismo_emissor, C.numero, C.data_val
FROM EVENTO EV
JOIN EMPRESA E ON EV.GLN = E.GLN
JOIN CERTIFICACAO C ON E.GLN = C.GLN;
GO