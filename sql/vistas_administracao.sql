USE TP_BASEDADOS;
GO

CREATE OR ALTER VIEW dbo.VW_AuditoriaValidacoes AS
SELECT P.id_pedido, P.data_hora, U.username,
       P.ambito, R.cod_lote, R.resultado, R.ponto_falha
FROM PEDIDOVALIDACAO P
JOIN RESULTADOVALIDACAO R
    ON P.id_pedido = R.id_pedido
JOIN UTILIZADOR U
    ON P.id_user = U.id_user;
GO

CREATE OR ALTER VIEW dbo.VW_GestaoUtilizadores AS
SELECT id_user, username, perfil, GLN, codigo_interno
FROM UTILIZADOR;
GO