USE TP_BASEDADOS;
GO


CREATE TABLE EMPRESA
(
  GLN CHAR(13) PRIMARY KEY,
  nome NVARCHAR(150) NOT NULL,
  id_fiscal VARCHAR(30) NOT NULL,
  pais CHAR(2) NOT NULL,
  morada NVARCHAR(250) NOT NULL,
  tipo VARCHAR(30) NOT NULL,
  
  CONSTRAINT CK_Empresa_Tipo CHECK (
		tipo IN ('Produtor', 'Transformador', 'Transportadora', 'Distribuidor')
		)
);

CREATE TABLE LOJA
(
  codigo_interno VARCHAR(10) PRIMARY KEY, -- VARCHAR, exemplos no csv: LIS01
  nome_responsavel NVARCHAR(150) NOT NULL,
  cidade NVARCHAR(100) NOT NULL,
  GLN CHAR(13) NOT NULL UNIQUE -- nos CVS forncedios está presente o atributo GLN e será preciso para identificar as lojas
);

CREATE TABLE PRODUTO
(
  EAN CHAR(13) PRIMARY KEY, -- código EAN
  nome NVARCHAR(150) NOT NULL,
  categoria NVARCHAR(50) NOT NULL,
  descrição NVARCHAR(500) NOT NULL,
  unidade_de_venda VARCHAR(10) NOT NULL,
  t_max DECIMAL(5,2) NOT NULL,
  condi_conservacao NVARCHAR(250) NOT NULL,
  t_min DECIMAL(5,2) NOT NULL,
  validade_dias INT NOT NULL,
  perecivel BIT NOT NULL, -- 0 ou 1

  CONSTRAINT CK_Produto_Temperatura CHECK (t_min <= t_max),
  CONSTRAINT CK_Produto_Validade CHECK (validade_dias > 0),
  CONSTRAINT CK_Produto_Unidade CHECK (
	unidade_de_venda IN ('kg', 'un', 'emb')
	)
);

CREATE TABLE LOTE
(
  cod_lote VARCHAR(30) PRIMARY KEY,
  data_prod DATE NOT NULL,
  data_validade DATE NOT NULL,
  quant_inicial DECIMAL(12,3) NOT NULL,
  origem_pais CHAR(2) NOT NULL,
  registado_em DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
  EAN CHAR(13) NOT NULL,
  GLN CHAR(13) NOT NULL,

  FOREIGN KEY (EAN) REFERENCES PRODUTO(EAN),
  FOREIGN KEY (GLN) REFERENCES EMPRESA(GLN),

  CONSTRAINT CK_Lote_Quantidade CHECK (quant_inicial > 0),
  CONSTRAINT CK_Lote_Validade CHECK (data_validade >= data_prod)
);

CREATE TABLE CERTIFICACAO
(
  id_certificacao INT IDENTITY(1,1) PRIMARY KEY,
  designacao NVARCHAR(100) NOT NULL,
  organismo_emissor NVARCHAR(150) NOT NULL,
  numero VARCHAR(50) NOT NULL,
  data_val DATE NOT NULL,
  GLN CHAR(13) NOT NULL,

  FOREIGN KEY (GLN) REFERENCES EMPRESA(GLN),

  CONSTRAINT UQ_Certificacao UNIQUE (organismo_emissor, numero)
);

CREATE TABLE UTILIZADOR
(
  id_user INT IDENTITY(1,1) PRIMARY KEY,
  username NVARCHAR(100) NOT NULL UNIQUE,
  hash_pp VARCHAR(255) NOT NULL,
  perfil VARCHAR(30) NOT NULL,
  notifica_alertas_alta BIT NOT NULL DEFAULT 1,
  GLN CHAR(13) NULL,
  codigo_interno VARCHAR(10) NULL,

  FOREIGN KEY (GLN) REFERENCES EMPRESA(GLN),
  FOREIGN KEY (codigo_interno) REFERENCES LOJA(codigo_interno),

  CONSTRAINT CK_Utilizador_Perfil CHECK (
        perfil IN ('Administrador', 'Operador',
                   'Gestor', 'Consumidor')
    ),

  CONSTRAINT CK_Utilizador_Associacao CHECK (
        (perfil = 'Operador' AND GLN IS NOT NULL AND codigo_interno IS NULL)
        OR
        (perfil = 'Gestor' AND GLN IS NULL AND codigo_interno IS NOT NULL)
        OR
        (perfil IN ('Administrador', 'Consumidor') AND GLN IS NULL AND codigo_interno IS NULL)
    )
);

CREATE TABLE EVENTO
(
  idevento INT IDENTITY(1,1) PRIMARY KEY,
  tipo VARCHAR(30) NOT NULL,
  data_hora DATETIME2(0) NOT NULL,
  local NVARCHAR(250) NOT NULL,
  latitude DECIMAL(9,6) NOT NULL,
  longitude DECIMAL(9,6) NOT NULL,
  temperatura DECIMAL(5,2) NULL,
  origem_transporte NVARCHAR(150) NULL,
  destino_transporte NVARCHAR(150) NULL,
  motivo_correcao NVARCHAR(500) NULL,
  observacoes NVARCHAR(500) NULL,
  ordem_no_lote INT NOT NULL,
  cod_lote VARCHAR(30) NOT NULL,
  GLN CHAR(13) NULL,
  codigo_interno VARCHAR(10) NULL,
  id_user INT NOT NULL,
  id_evento_corrigido INT NULL,

  FOREIGN KEY (cod_lote) REFERENCES LOTE(cod_lote),
  FOREIGN KEY (GLN) REFERENCES EMPRESA(GLN),
  FOREIGN KEY (codigo_interno) REFERENCES LOJA(codigo_interno),
  FOREIGN KEY (id_user) REFERENCES UTILIZADOR(id_user),
  FOREIGN KEY (id_evento_corrigido) REFERENCES EVENTO(idevento),

  CONSTRAINT UQ_Evento_Ordem UNIQUE (cod_lote, ordem_no_lote),

  CONSTRAINT CK_Evento_Ordem CHECK (ordem_no_lote > 0),
  CONSTRAINT CK_Evento_Latitude CHECK (latitude BETWEEN -90 AND 90),
  CONSTRAINT CK_Evento_Longitude CHECK (longitude BETWEEN -180 AND 180),
  CONSTRAINT CK_Evento_Tipo CHECK (
     tipo IN ('Captura', 'Producao', 'Transformacao',
              'Transporte', 'Recepcao', 'Armazenamento',
              'Embalamento', 'Expedicao', 'Venda',
              'Recolha', 'Correcao')
    ),

  CONSTRAINT CK_Evento_Responsavel CHECK (
    (GLN IS NOT NULL AND codigo_interno IS NULL)
        OR
    (GLN IS NULL AND codigo_interno IS NOT NULL)
    ),

  CONSTRAINT CK_Evento_Correcao CHECK (
     (tipo = 'Correcao' AND id_evento_corrigido IS NOT NULL
        AND motivo_correcao IS NOT NULL)
     OR
     (tipo <> 'Correcao' AND id_evento_corrigido IS NULL
        AND motivo_correcao IS NULL)
    )
);

CREATE TABLE BLOCO
(
  idbloco INT IDENTITY(1,1) PRIMARY KEY,
  hash_ant CHAR(64) NOT NULL, -- hash hexadecimal
  hash_atual CHAR(64) NOT NULL UNIQUE,
  valor_alea BIGINT NOT NULL,
  data_hora DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
  cod_lote VARCHAR(30) NOT NULL,
  idevento INT NOT NULL UNIQUE,

  FOREIGN KEY (cod_lote) REFERENCES LOTE(cod_lote),
  FOREIGN KEY (idevento) REFERENCES EVENTO(idevento)
);

CREATE TABLE DOCUMENTO
(
  id_documento INT IDENTITY(1,1) PRIMARY KEY,
  tipo NVARCHAR(80) NOT NULL,
  ref VARCHAR(100) NOT NULL,
  data_emissao DATE NOT NULL,
  entidade_emissora NVARCHAR(150) NOT NULL,
  hash_ficheiro CHAR(64) NOT NULL
);

CREATE TABLE VENDA
(
  idevento INT PRIMARY KEY,
  quantidade DECIMAL(12,3) NOT NULL,
  preco_un DECIMAL(10,2) NOT NULL,
  codigo_interno VARCHAR(10) NOT NULL,

  FOREIGN KEY (idevento) REFERENCES EVENTO(idevento),
  FOREIGN KEY (codigo_interno) REFERENCES LOJA(codigo_interno),

  CONSTRAINT CK_Venda_Quantidade CHECK (quantidade > 0),
  CONSTRAINT CK_Venda_Preco CHECK (preco_un > 0)
);

CREATE TABLE PEDIDOVALIDACAO
(
  id_pedido INT IDENTITY(1,1) PRIMARY KEY,
  data_hora DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
  ambito VARCHAR(20) NOT NULL,
  id_user INT NOT NULL,

  FOREIGN KEY (id_user) REFERENCES UTILIZADOR(id_user),

  CONSTRAINT CK_PedidoValidacao_Ambito CHECK (
    ambito IN ('Individual', 'Global')
  )
);

CREATE TABLE ALERTA
(
  id_alerta INT IDENTITY(1,1) PRIMARY KEY,
  data_hora DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
  prioridade VARCHAR(10) NOT NULL,
  gravidade INT NOT NULL,
  motivo NVARCHAR(500) NOT NULL,
  cod_lote VARCHAR(30) NOT NULL,

  FOREIGN KEY (cod_lote) REFERENCES LOTE(cod_lote),

  CONSTRAINT CK_Alerta_Prioridade CHECK (
    prioridade IN ('Baixa', 'Media', 'Alta')
  ),

  CONSTRAINT CK_Alerta_Gravidade CHECK (
    gravidade BETWEEN 1 AND 4
  )
);

CREATE TABLE RESULTADOVALIDACAO
(
  id_resultado INT IDENTITY(1,1) PRIMARY KEY,
  resultado VARCHAR(20) NOT NULL,
  ponto_falha INT NULL,
  id_pedido INT NOT NULL,
  cod_lote VARCHAR(30) NOT NULL,

  FOREIGN KEY (id_pedido) REFERENCES PEDIDOVALIDACAO(id_pedido),
  FOREIGN KEY (cod_lote) REFERENCES LOTE(cod_lote),
  FOREIGN KEY (ponto_falha) REFERENCES BLOCO(idbloco),

  CONSTRAINT UQ_ResultadoValidacao UNIQUE (id_pedido, cod_lote),

  CONSTRAINT CK_ResultadoValidacao CHECK (
    (resultado = 'Valida' AND ponto_falha IS NULL)
    OR
    (resultado = 'Comprometida' AND ponto_falha IS NOT NULL)
  )
);

CREATE TABLE RECEPCAOEMLOJA
(
  idevento INT PRIMARY KEY,
  quant_recebida DECIMAL(12,3) NOT NULL,
  codigo_interno VARCHAR(10) NOT NULL,

  FOREIGN KEY (idevento) REFERENCES EVENTO(idevento),
  FOREIGN KEY (codigo_interno) REFERENCES LOJA(codigo_interno),

  CONSTRAINT CK_Recepcao_Quantidade CHECK (quant_recebida > 0)
);

CREATE TABLE HISTORICOLOTE
(
  id_mudanca INT IDENTITY(1,1) PRIMARY KEY,
  estado VARCHAR(20) NOT NULL,
  data_hora DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
  cod_lote VARCHAR(30) NOT NULL,

  FOREIGN KEY (cod_lote) REFERENCES LOTE(cod_lote),

  CONSTRAINT CK_HistoricoLote_Estado CHECK (
    estado IN ('Disponivel', 'Esgotado', 'Recolhido')
  )
);

CREATE TABLE HISTORICOALERTA
(
  id_mudanca INT IDENTITY(1,1) PRIMARY KEY,
  estado VARCHAR(20) NOT NULL,
  data_hora DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
  id_alerta INT NOT NULL,
  id_user INT NULL,

  FOREIGN KEY (id_alerta) REFERENCES ALERTA(id_alerta),
  FOREIGN KEY (id_user) REFERENCES UTILIZADOR(id_user),

  CONSTRAINT CK_HistoricoAlerta_Estado CHECK (
    estado IN ('Ativo', 'Resolvido')
  ),

  CONSTRAINT CK_HistoricoAlerta_Resolucao CHECK (
    estado <> 'Resolvido' OR id_user IS NOT NULL
  )
);

CREATE TABLE ACOMPANHADO_POR
(
  idevento INT NOT NULL,
  id_documento INT NOT NULL,

  PRIMARY KEY (idevento, id_documento),

  FOREIGN KEY (idevento) REFERENCES EVENTO(idevento),
  FOREIGN KEY (id_documento) REFERENCES DOCUMENTO(id_documento)
); 