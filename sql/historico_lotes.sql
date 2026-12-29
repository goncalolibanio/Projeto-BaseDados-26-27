USE TP_BASEDADOS;
GO

CREATE OR ALTER TRIGGER dbo.TR_LoteDisponivel
ON LOTE
AFTER INSERT
AS
BEGIN
  SET NOCOUNT ON;

  INSERT INTO HISTORICOLOTE (estado, cod_lote)
  SELECT 'Disponivel', cod_lote
  FROM inserted;
END;
GO

-- Inicializar o histórico dos lotes já existentes
INSERT INTO HISTORICOLOTE (estado, cod_lote)
SELECT 'Disponivel', L.cod_lote
FROM LOTE L
WHERE NOT EXISTS (
  SELECT 1
  FROM HISTORICOLOTE H
  WHERE H.cod_lote = L.cod_lote
);
GO

CREATE OR ALTER TRIGGER dbo.TR_LoteEsgotado
ON VENDA
AFTER INSERT
AS
BEGIN
  SET NOCOUNT ON;

  INSERT INTO HISTORICOLOTE (estado, cod_lote)
  SELECT 'Esgotado', L.cod_lote
  FROM LOTE L
  WHERE L.cod_lote IN (
    SELECT E.cod_lote
    FROM inserted I
    JOIN EVENTO E ON I.idevento = E.idevento
  )
  AND L.quant_inicial = (
    SELECT SUM(V.quantidade)
    FROM VENDA V
    JOIN EVENTO E ON V.idevento = E.idevento
    WHERE E.cod_lote = L.cod_lote
  )
  AND (
    SELECT TOP 1 H.estado
    FROM HISTORICOLOTE H
    WHERE H.cod_lote = L.cod_lote
    ORDER BY H.data_hora DESC, H.id_mudanca DESC
  ) = 'Disponivel';
END;
GO

CREATE OR ALTER TRIGGER dbo.TR_LoteRecolhido
ON EVENTO
AFTER INSERT
AS
BEGIN
  SET NOCOUNT ON;

  INSERT INTO HISTORICOLOTE (estado, cod_lote)
  SELECT DISTINCT 'Recolhido', I.cod_lote
  FROM inserted I
  WHERE I.tipo = 'Recolha'
    AND NOT EXISTS (
      SELECT 1
      FROM HISTORICOLOTE H
      WHERE H.cod_lote = I.cod_lote
        AND H.estado = 'Recolhido'
    );
END;
GO