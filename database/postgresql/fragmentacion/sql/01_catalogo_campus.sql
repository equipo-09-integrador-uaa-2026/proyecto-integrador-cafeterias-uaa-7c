
-- DAT-11: Catálogo compartido de campus.
-- Los datos corresponden al esquema original crear_bd.sql.

CREATE TABLE IF NOT EXISTS campus (
    id_campus SMALLINT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL UNIQUE
);

INSERT INTO campus (id_campus, nombre)
VALUES
    (1, 'Campus Central'),
    (2, 'Posta Zoot' || chr(233) || 'cnica'),
    (3, 'Campus Sur')
ON CONFLICT (id_campus)
DO UPDATE SET nombre = EXCLUDED.nombre;

SELECT * FROM campus ORDER BY id_campus;
