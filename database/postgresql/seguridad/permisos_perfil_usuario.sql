
-- ============================================================
-- FL-30 | Lectura del perfil para GET /api/v1/auth/me
-- Entorno: cafeterias_uaa_dev
-- No modifica datos ni contrasenas.
-- Ejecutar como administrador PostgreSQL.
-- ============================================================

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'cafeterias_uaa_dev' THEN
        RAISE EXCEPTION
            'Este script solo admite cafeterias_uaa_dev';
    END IF;
END;
$$;

GRANT USAGE ON SCHEMA public TO cafeterias_auth;

-- Perfil basico: no se necesita password_hash.
GRANT SELECT (id_usuario, nombre)
ON TABLE public.usuario
TO cafeterias_auth;

-- Roles asignados.
GRANT SELECT (id_usuario, id_rol)
ON TABLE public.usuario_rol
TO cafeterias_auth;

GRANT SELECT (id_rol, nombre)
ON TABLE public.rol
TO cafeterias_auth;

-- Establecimientos asociados al gestor.
GRANT SELECT (id_usuario, id_establecimiento)
ON TABLE public.usuario_establecimiento
TO cafeterias_auth;

-- Consultar los establecimientos activos.
GRANT SELECT (id_establecimiento, activo)
ON TABLE public.establecimiento
TO cafeterias_auth;

COMMIT;
