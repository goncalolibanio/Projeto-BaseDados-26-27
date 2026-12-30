USE TP_BASEDADOS;
GO

BEGIN TRANSACTION;

-- Gerar alerta
EXEC dbo.SP_GerarAlerta
  @cod_lote = 'SAL-NOR-2026-014',
  @ocorrencia = 'QuebraFrioGrave',
  @motivo = 'Quebra da cadeia de frio - teste';

-- Tentar gerar o mesmo alerta novamente
EXEC dbo.SP_GerarAlerta
  @cod_lote = 'SAL-NOR-2026-014',
  @ocorrencia = 'QuebraFrioGrave',
  @motivo = 'Quebra da cadeia de frio - teste';

-- Verificar alerta e estado
SELECT A.*, H.estado
FROM ALERTA A
JOIN HISTORICOALERTA H ON A.id_alerta = H.id_alerta
WHERE A.cod_lote = 'SAL-NOR-2026-014'
  AND A.motivo = 'Quebra da cadeia de frio - teste';

ROLLBACK;