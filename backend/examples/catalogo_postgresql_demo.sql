
-- ==========================================================
-- CAFETERIAS UAA | Datos de demostracion PostgreSQL
-- Issue #61 - Integracion real FastAPI / PostgreSQL
--
-- ATENCION: DATOS SINTETICOS, NO OFICIALES.
-- Requiere el esquema database/postgresql/crear_bd.sql
-- No elimina ni modifica registros existentes.
-- ==========================================================

BEGIN;

-- 1. Cafeteria de demostracion en Campus Central
INSERT INTO cafeteria (
    id_cafeteria, id_campus, nombre, ubicacion
)
VALUES (
    '10000000-0000-4000-8000-000000000101',
    1,
    'Cafeteria DEMO - Campus Central',
    'Ubicacion ficticia para pruebas'
)
ON CONFLICT (id_cafeteria) DO NOTHING;

-- 2. Establecimiento de demostracion
INSERT INTO establecimiento (
    id_establecimiento,
    id_cafeteria,
    nombre,
    tipo_comida,
    hora_apertura,
    hora_cierre,
    activo
)
VALUES (
    '20000000-0000-4000-8000-000000000101',
    '10000000-0000-4000-8000-000000000101',
    'Establecimiento DEMO - Comida',
    'Comida de prueba',
    '08:00:00',
    '17:00:00',
    TRUE
)
ON CONFLICT (id_establecimiento) DO NOTHING;

-- 3. Categoria de demostracion
INSERT INTO categoria (id_categoria, nombre)
VALUES (
    '40000000-0000-4000-8000-000000000101',
    'Categoria DEMO - Comida'
)
ON CONFLICT (id_categoria) DO NOTHING;

-- 4. Producto de demostracion
INSERT INTO producto (
    id_producto,
    id_categoria,
    nombre,
    descripcion,
    ingredientes,
    alergenos
)
VALUES (
    '50000000-0000-4000-8000-000000000101',
    '40000000-0000-4000-8000-000000000101',
    'Molletes DEMO',
    'Dos piezas de prueba con frijoles y queso.',
    'Pan bolillo, Frijoles, Queso',
    'Leche'
)
ON CONFLICT (id_producto) DO NOTHING;

-- 5. Precio y disponibilidad del menu
INSERT INTO menu (
    id_establecimiento,
    id_producto,
    precio,
    disponible
)
VALUES (
    '20000000-0000-4000-8000-000000000101',
    '50000000-0000-4000-8000-000000000101',
    35.50,
    TRUE
)
ON CONFLICT (id_establecimiento, id_producto) DO NOTHING;

COMMIT;

-- 6. Verificar los datos relacionados
SELECT
    c.nombre AS campus,
    cf.nombre AS cafeteria,
    e.nombre AS establecimiento,
    p.nombre AS producto,
    m.precio,
    m.disponible
FROM menu AS m
JOIN producto AS p
    ON p.id_producto = m.id_producto
JOIN establecimiento AS e
    ON e.id_establecimiento = m.id_establecimiento
JOIN cafeteria AS cf
    ON cf.id_cafeteria = e.id_cafeteria
JOIN campus AS c
    ON c.id_campus = cf.id_campus
WHERE p.id_producto =
    '50000000-0000-4000-8000-000000000101';
