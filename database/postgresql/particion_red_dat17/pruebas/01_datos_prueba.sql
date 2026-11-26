
-- =====================================================
-- DAT-17: Datos sinteticos para particion de red
-- Ingenieria de Datos I
--
-- Ejecutar solamente en el nodo primario N1,
-- antes de simular la particion de red.
-- =====================================================

CREATE TABLE IF NOT EXISTS prueba_particion_dat17 (
    id INTEGER PRIMARY KEY,
    descripcion TEXT NOT NULL
);

INSERT INTO prueba_particion_dat17 (id, descripcion)
VALUES
    (1, 'Registro inicial A'),
    (2, 'Registro inicial B')
ON CONFLICT (id)
DO UPDATE SET descripcion = EXCLUDED.descripcion;

SELECT id, descripcion
FROM prueba_particion_dat17
ORDER BY id;
