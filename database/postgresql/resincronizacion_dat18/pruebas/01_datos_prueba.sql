-- =====================================================
-- DAT-18: Datos sinteticos para prueba de resincronizacion
-- Ingenieria de Datos I
-- Segunda entrega
-- Issue #69
-- =====================================================

BEGIN;

CREATE TABLE IF NOT EXISTS prueba_resincronizacion_dat18 (
    id INTEGER PRIMARY KEY,
    descripcion TEXT NOT NULL,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO prueba_resincronizacion_dat18 (id, descripcion)
VALUES
    (1, 'Registro inicial A'),
    (2, 'Registro inicial B')
ON CONFLICT (id) DO NOTHING;

COMMIT;

SELECT *
FROM prueba_resincronizacion_dat18
ORDER BY id;