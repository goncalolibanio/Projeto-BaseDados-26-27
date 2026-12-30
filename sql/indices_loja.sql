USE TP_BASEDADOS;
GO

-- Consultar o estado atual dos lotes
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_HistoricoLote_Estado'
      AND object_id = OBJECT_ID('dbo.HISTORICOLOTE')
)
    CREATE INDEX IX_HistoricoLote_Estado
    ON HISTORICOLOTE (cod_lote, data_hora DESC, id_mudanca DESC)
    INCLUDE (estado);
GO

-- Consultar o estado atual dos alertas
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_HistoricoAlerta_Estado'
      AND object_id = OBJECT_ID('dbo.HISTORICOALERTA')
)
    CREATE INDEX IX_HistoricoAlerta_Estado
    ON HISTORICOALERTA (id_alerta, data_hora DESC, id_mudanca DESC)
    INCLUDE (estado);
GO

-- Consultar alertas por lote e data
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Alerta_LoteData'
      AND object_id = OBJECT_ID('dbo.ALERTA')
)
    CREATE INDEX IX_Alerta_LoteData
    ON ALERTA (cod_lote, data_hora)
    INCLUDE (prioridade, gravidade, motivo);
GO

-- Consultar receções por loja
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Recepcao_Loja'
      AND object_id = OBJECT_ID('dbo.RECEPCAOEMLOJA')
)
    CREATE INDEX IX_Recepcao_Loja
    ON RECEPCAOEMLOJA (codigo_interno, idevento)
    INCLUDE (quant_recebida);
GO

-- Consultar vendas por loja
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Venda_Loja'
      AND object_id = OBJECT_ID('dbo.VENDA')
)
    CREATE INDEX IX_Venda_Loja
    ON VENDA (codigo_interno, idevento)
    INCLUDE (quantidade, preco_un);
GO

-- Consultar lotes por fornecedor
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Lote_Fornecedor'
      AND object_id = OBJECT_ID('dbo.LOTE')
)
    CREATE INDEX IX_Lote_Fornecedor
    ON LOTE (GLN);
GO

-- Consultar lotes do mesmo produto
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_Lote_Produto'
      AND object_id = OBJECT_ID('dbo.LOTE')
)
    CREATE INDEX IX_Lote_Produto
    ON LOTE (EAN);
GO