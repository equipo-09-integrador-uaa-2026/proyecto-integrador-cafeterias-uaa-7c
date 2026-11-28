
-- PY-23 | Permisos iniciales de lectura de foros
-- Ejecutar en cafeterias_uaa_dev como postgres.

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'cafeterias_uaa_dev' THEN
        RAISE EXCEPTION 'Base de datos incorrecta';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_roles
        WHERE rolname = 'cafeterias_foros'
    ) THEN
        CREATE ROLE cafeterias_foros LOGIN;
    END IF;
END;
$$;

GRANT CONNECT ON DATABASE cafeterias_uaa_dev
TO cafeterias_foros;

GRANT USAGE ON SCHEMA public
TO cafeterias_foros;

GRANT SELECT ON
    public.foro,
    public.pregunta,
    public.respuesta,
    public.establecimiento,
    public.cafeteria
TO cafeterias_foros;

-- Mostrar autores sin permitir consultar credenciales.
GRANT SELECT (id_usuario, nombre)
ON public.usuario
TO cafeterias_foros;

COMMIT;
