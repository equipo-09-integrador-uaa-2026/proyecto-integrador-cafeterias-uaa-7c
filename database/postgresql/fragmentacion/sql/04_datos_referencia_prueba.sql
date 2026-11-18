
-- ============================================================
-- DAT-11: Datos sinteticos para probar la fragmentacion
-- Ejecutar solo en N1, N2 y N3.
-- Variable requerida: campus_id
--
-- Ningun usuario, establecimiento o producto es real.
-- ============================================================

-- Usuario ficticio con el mismo ID en los tres nodos.
-- No representa autenticacion ni sincronizacion real.
INSERT INTO usuario (
    id_usuario, nombre, correo, password_hash
)
VALUES (
    '30000000-0000-4000-8000-000000000001',
    'Usuario ficticio DAT11',
    'dat11@example.invalid',
    'NO_ES_UN_HASH_VALIDO_SOLO_PRUEBAS'
)
ON CONFLICT (id_usuario) DO NOTHING;

-- Categoria ficticia
INSERT INTO categoria (id_categoria, nombre)
VALUES (
    '40000000-0000-4000-8000-000000000001',
    'Categoria de prueba DAT11'
)
ON CONFLICT (id_categoria) DO NOTHING;

-- Producto ficticio
INSERT INTO producto (
    id_producto, id_categoria, nombre, descripcion
)
VALUES (
    '50000000-0000-4000-8000-000000000001',
    '40000000-0000-4000-8000-000000000001',
    'Producto ficticio DAT11',
    'Producto sintetico para pruebas de fragmentacion'
)
ON CONFLICT (id_producto) DO NOTHING;

-- Cafeteria ficticia correspondiente al campus del nodo
INSERT INTO cafeteria (
    id_cafeteria, id_campus, nombre
)
VALUES (
    (
        '10000000-0000-4000-8000-' ||
        lpad(:'campus_id', 12, '0')
    )::uuid,
    :campus_id,
    'Cafeteria ficticia N' || :'campus_id'
)
ON CONFLICT (id_cafeteria) DO NOTHING;

-- Establecimiento ficticio del campus
INSERT INTO establecimiento (
    id_establecimiento, id_cafeteria, nombre
)
VALUES (
    (
        '20000000-0000-4000-8000-' ||
        lpad(:'campus_id', 12, '0')
    )::uuid,
    (
        '10000000-0000-4000-8000-' ||
        lpad(:'campus_id', 12, '0')
    )::uuid,
    'Establecimiento ficticio N' || :'campus_id'
)
ON CONFLICT (id_establecimiento) DO NOTHING;

-- Menu ficticio del establecimiento
INSERT INTO menu (
    id_establecimiento, id_producto, precio, disponible
)
VALUES (
    (
        '20000000-0000-4000-8000-' ||
        lpad(:'campus_id', 12, '0')
    )::uuid,
    '50000000-0000-4000-8000-000000000001',
    45.00,
    TRUE
)
ON CONFLICT (id_establecimiento, id_producto) DO NOTHING;

-- Verificacion
SELECT
    c.id_campus,
    c.nombre AS campus,
    cf.nombre AS cafeteria,
    e.nombre AS establecimiento
FROM establecimiento e
JOIN cafeteria cf
    ON cf.id_cafeteria = e.id_cafeteria
JOIN campus c
    ON c.id_campus = cf.id_campus
WHERE c.id_campus = :campus_id;
