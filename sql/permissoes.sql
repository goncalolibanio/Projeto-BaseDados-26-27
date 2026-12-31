USE TP_BASEDADOS;
GO

CREATE ROLE role_administrador;
CREATE ROLE role_consumidor;
CREATE ROLE role_operador;
CREATE ROLE role_gestor;
GO

CREATE USER consumidor_teste2
FOR LOGIN consumidor_teste2;

ALTER ROLE role_consumidor
ADD MEMBER consumidor_teste2;
GO

-- Consumidor
GRANT EXECUTE ON dbo.SP_ValidarLote TO role_consumidor;

-- Operador
GRANT EXECUTE ON dbo.SP_RegistarEvento TO role_operador;

-- Administrador
GRANT EXECUTE ON dbo.SP_ValidarLote TO role_administrador;
GRANT EXECUTE ON dbo.SP_ValidarTodasCadeias TO role_administrador;
GRANT SELECT ON dbo.VW_EstadoCadeias TO role_administrador;
GO

CREATE USER teste_consumidor WITHOUT LOGIN;
CREATE USER teste_operador WITHOUT LOGIN;
CREATE USER teste_gestor WITHOUT LOGIN;
CREATE USER teste_administrador WITHOUT LOGIN;

ALTER ROLE role_consumidor ADD MEMBER teste_consumidor;
ALTER ROLE role_operador ADD MEMBER teste_operador;
ALTER ROLE role_gestor ADD MEMBER teste_gestor;
ALTER ROLE role_administrador ADD MEMBER teste_administrador;
GO


CREATE OR ALTER VIEW dbo.VW_UtilizadorAutenticado AS
SELECT id_user, username, hash_pp, perfil, GLN, codigo_interno
FROM dbo.UTILIZADOR
WHERE username = ORIGINAL_LOGIN();
GO

GRANT SELECT ON dbo.VW_UtilizadorAutenticado TO role_consumidor;
GRANT SELECT ON dbo.VW_UtilizadorAutenticado TO role_operador;
GRANT SELECT ON dbo.VW_UtilizadorAutenticado TO role_gestor;
GRANT SELECT ON dbo.VW_UtilizadorAutenticado TO role_administrador;
GO

CREATE USER administrador_teste
FOR LOGIN administrador_teste;

ALTER ROLE role_administrador
ADD MEMBER administrador_teste;
GO

-- Consumidor
GRANT SELECT ON dbo.VW_RastreabilidadeLotes TO role_consumidor;
GRANT SELECT ON dbo.VW_RastreabilidadeEventos TO role_consumidor;
GRANT SELECT ON dbo.VW_RastreabilidadeCertificacoes TO role_consumidor;

-- Administrador
GRANT SELECT ON dbo.VW_RastreabilidadeLotes TO role_administrador;
GRANT SELECT ON dbo.VW_RastreabilidadeEventos TO role_administrador;
GRANT SELECT ON dbo.VW_RastreabilidadeCertificacoes TO role_administrador;
GO

GRANT SELECT ON dbo.VW_AuditoriaValidacoes TO role_administrador;
GRANT SELECT ON dbo.VW_GestaoUtilizadores TO role_administrador;
GO

GRANT SELECT ON dbo.VW_EstatisticasGlobais TO role_administrador;
GRANT SELECT ON dbo.VW_NovosLotes TO role_administrador;
GO

GRANT EXECUTE ON dbo.SP_AlterarPerfil TO role_administrador;
GO

GRANT SELECT ON dbo.VW_EvolucaoQuebrasFrio
TO role_administrador;
GO