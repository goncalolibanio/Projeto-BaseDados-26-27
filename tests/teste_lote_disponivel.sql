USE TP_BASEDADOS;
GO

BEGIN TRANSACTION;

INSERT INTO LOTE
(
  cod_lote, data_prod, data_validade,
  quant_inicial, origem_pais, EAN, GLN
)
SELECT
  'LOTE-TESTE', data_prod, data_validade,
  quant_inicial, origem_pais, EAN, GLN
FROM LOTE
WHERE cod_lote = 'BAC-NOR-2026-001';

SELECT *
FROM HISTORICOLOTE
WHERE cod_lote = 'LOTE-TESTE';

ROLLBACK;