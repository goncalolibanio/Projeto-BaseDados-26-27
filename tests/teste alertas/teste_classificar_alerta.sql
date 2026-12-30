USE TP_BASEDADOS;
GO

SELECT
  dbo.FN_ClassificarAlerta('Conforme') AS nivel_1,
  dbo.FN_ClassificarAlerta('ValidadeProxima') AS nivel_2,
  dbo.FN_ClassificarAlerta('AtrasoGrave') AS nivel_3,
  dbo.FN_ClassificarAlerta('Recolha') AS nivel_4,
  dbo.FN_ClassificarAlerta('Invalido') AS invalido;