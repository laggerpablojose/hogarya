-- Descarta exclusivamente los registros del esquema de pruebas.
-- Ejecutar después de que la aplicación o los tests hayan creado sus tablas.
-- Los IDs generados son positivos. El filtro por clave primaria permite conservar SQL_SAFE_UPDATES.
USE `02-BocchieriDiazLaggerDiaz_pruebas`;
DELETE FROM informes_resolucion WHERE id > 0;
DELETE FROM historial_estados_incidente WHERE id > 0;
DELETE FROM incidentes WHERE id > 0;
DELETE FROM pagos WHERE id > 0;
DELETE FROM facturas WHERE id > 0;
