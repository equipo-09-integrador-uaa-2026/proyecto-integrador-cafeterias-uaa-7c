
-- ============================================================
-- DAT-12: Datos sinteticos para probar la replicacion
-- Ejecutar solamente en el primario N1.
-- No ejecutar directamente en N1-R.
-- ============================================================

CREATE TABLE IF NOT EXISTS prueba_replicacion_dat12 (
    id INTEGER PRIMARY KEY,
    descripcion TEXT NOT NULL
);

-- Insertar o actualizar un registro sintetico.
INSERT INTO prueba_replicacion_dat12 (id, descripcion)
VALUES (1, 'Registro inicial DAT12')
ON CONFLICT (id)
DO UPDATE SET descripcion = EXCLUDED.descripcion;

-- Actualizar el registro para generar un cambio WAL.
UPDATE prueba_replicacion_dat12
SET descripcion = 'Replicacion activa despues del reinicio'
WHERE id = 1;

-- Verificar el resultado en el primario.
SELECT id, descripcion
FROM prueba_replicacion_dat12
ORDER BY id;
