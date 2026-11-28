
-- PY-23 | Escritura controlada de preguntas y respuestas
-- Ejecutar como postgres sobre cafeterias_uaa_dev.
-- No modifica tablas ni datos existentes.

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'cafeterias_uaa_dev' THEN
        RAISE EXCEPTION 'Base de datos incorrecta';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_roles
        WHERE rolname = 'cafeterias_foros_writer'
    ) THEN
        CREATE ROLE cafeterias_foros_writer LOGIN;
    END IF;
END;
$$;

GRANT CONNECT ON DATABASE cafeterias_uaa_dev
TO cafeterias_foros_writer;

GRANT USAGE ON SCHEMA public
TO cafeterias_foros_writer;

-- Lectura necesaria para comprobar autores y permisos.
-- No se concede acceso a password_hash.
GRANT SELECT (id_usuario, nombre)
ON public.usuario
TO cafeterias_foros_writer;

GRANT SELECT (id_usuario, id_rol)
ON public.usuario_rol
TO cafeterias_foros_writer;

GRANT SELECT (id_usuario, id_establecimiento)
ON public.usuario_establecimiento
TO cafeterias_foros_writer;

GRANT SELECT (id_establecimiento, activo)
ON public.establecimiento
TO cafeterias_foros_writer;

GRANT SELECT (id_foro, id_establecimiento)
ON public.foro
TO cafeterias_foros_writer;

-- Lectura de columnas necesarias para validación y RETURNING.
GRANT SELECT (
    id_pregunta, id_foro, id_usuario,
    id_campus, contenido, fecha_creacion
)
ON public.pregunta
TO cafeterias_foros_writer;

GRANT SELECT (
    id_respuesta, id_pregunta, id_usuario,
    contenido, fecha_creacion
)
ON public.respuesta
TO cafeterias_foros_writer;

-- Solo se permite insertar columnas de publicación.
GRANT INSERT (
    id_foro, id_usuario, id_campus, contenido
)
ON public.pregunta
TO cafeterias_foros_writer;

GRANT INSERT (
    id_pregunta, id_usuario, contenido
)
ON public.respuesta
TO cafeterias_foros_writer;

COMMIT;
