
-- =====================================================
-- DAT-16: Datos sinteticos para la prueba de failover
-- Issue #54 - Ingenieria de Datos I
--
-- Ejecutar solamente en el primario inicial N1,
-- antes de simular su caida.
-- =====================================================

CREATE TABLE IF NOT EXISTS prueba_failover_dat16 (
    id INTEGER PRIMARY KEY,
    descripcion TEXT NOT NULL
);

INSERT INTO prueba_failover_dat16 (id, descripcion)
VALUES (1, 'Registro original antes del failover')
ON CONFLICT (id)
DO UPDATE SET descripcion = EXCLUDED.descripcion;

SELECT id, descripcion
FROM prueba_failover_dat16
ORDER BY id;
