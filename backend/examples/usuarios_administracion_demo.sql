
-- ==========================================================
-- CAFETERIAS UAA - Issue #64
-- Usuarios sinteticos para pruebas de autorizacion.
--
-- SOLO para la base local cafeterias_uaa_dev.
-- NO son cuentas reales ni tienen inicio de sesion habilitado.
-- ==========================================================

BEGIN;

-- 1. Crear usuarios de demostracion.
INSERT INTO usuario (
    id_usuario,
    nombre,
    correo,
    password_hash
)
VALUES
(
    '30000000-0000-4000-8000-000000000101',
    'Responsable DEMO autorizado',
    'gestor.demo@example.invalid',
    '!LOGIN_DESHABILITADO_DEMO'
),
(
    '30000000-0000-4000-8000-000000000102',
    'Responsable DEMO no asignado',
    'otro.gestor.demo@example.invalid',
    '!LOGIN_DESHABILITADO_DEMO'
),
(
    '30000000-0000-4000-8000-000000000103',
    'Administrador general DEMO',
    'admin.demo@example.invalid',
    '!LOGIN_DESHABILITADO_DEMO'
),
(
    '30000000-0000-4000-8000-000000000104',
    'Consumidor DEMO',
    'consumidor.demo@example.invalid',
    '!LOGIN_DESHABILITADO_DEMO'
)
ON CONFLICT (id_usuario) DO NOTHING;

-- 2. Asignar los roles existentes.
-- 1 = USUARIO_GENERAL
-- 2 = ADMIN_ESTABLECIMIENTO
-- 3 = ADMIN_GENERAL

INSERT INTO usuario_rol (
    id_usuario,
    id_rol
)
VALUES
(
    '30000000-0000-4000-8000-000000000101', 2
),
(
    '30000000-0000-4000-8000-000000000102', 2
),
(
    '30000000-0000-4000-8000-000000000103', 3
),
(
    '30000000-0000-4000-8000-000000000104', 1
)
ON CONFLICT (id_usuario, id_rol) DO NOTHING;

-- 3. Asignar solamente al responsable autorizado.
INSERT INTO usuario_establecimiento (
    id_usuario,
    id_establecimiento
)
VALUES (
    '30000000-0000-4000-8000-000000000101',
    '20000000-0000-4000-8000-000000000101'
)
ON CONFLICT (
    id_usuario,
    id_establecimiento
) DO NOTHING;

COMMIT;

-- 4. Verificar los usuarios y sus roles.
SELECT
    u.nombre,
    r.nombre AS rol,
    ue.id_establecimiento
FROM usuario AS u
JOIN usuario_rol AS ur
    ON ur.id_usuario = u.id_usuario
JOIN rol AS r
    ON r.id_rol = ur.id_rol
LEFT JOIN usuario_establecimiento AS ue
    ON ue.id_usuario = u.id_usuario
WHERE u.id_usuario IN (
    '30000000-0000-4000-8000-000000000101',
    '30000000-0000-4000-8000-000000000102',
    '30000000-0000-4000-8000-000000000103',
    '30000000-0000-4000-8000-000000000104'
)
ORDER BY u.nombre;
