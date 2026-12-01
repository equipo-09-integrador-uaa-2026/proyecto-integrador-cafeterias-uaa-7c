
-- =============================================================
-- Issue #116 | Registro publico de usuarios
-- Proyecto Cafeterias UAA
-- Base autorizada: cafeterias_uaa_dev
-- Ejecutar con una cuenta administradora PostgreSQL.
--
-- No modifica las tablas existentes ni elimina informacion.
-- =============================================================

BEGIN;

-- 1. Proteger la base de datos de ejecuciones accidentales.
DO $$
BEGIN
    IF current_database() <> 'cafeterias_uaa_dev' THEN
        RAISE EXCEPTION
            'Este script solo puede ejecutarse en cafeterias_uaa_dev';
    END IF;
END;
$$;

-- 2. Crear roles independientes.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'cafeterias_registro_owner'
    ) THEN
        CREATE ROLE cafeterias_registro_owner
            NOLOGIN NOSUPERUSER NOCREATEDB
            NOCREATEROLE NOREPLICATION NOBYPASSRLS;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'cafeterias_registro'
    ) THEN
        CREATE ROLE cafeterias_registro
            LOGIN NOINHERIT NOSUPERUSER NOCREATEDB
            NOCREATEROLE NOREPLICATION NOBYPASSRLS;
    END IF;
END;
$$;

-- 3. La cuenta de FastAPI solo necesita conectarse
-- y localizar la funcion.
GRANT CONNECT ON DATABASE cafeterias_uaa_dev
TO cafeterias_registro;

GRANT USAGE ON SCHEMA public
TO cafeterias_registro, cafeterias_registro_owner;

-- 4. El propietario interno puede insertar los campos
-- necesarios del usuario, pero no modificar roles arbitrarios
-- mediante la API.
GRANT INSERT (
    nombre, correo, password_hash, id_campus_origen
)
ON public.usuario
TO cafeterias_registro_owner;

-- Necesario para recuperar el UUID generado por PostgreSQL.
GRANT SELECT (id_usuario)
ON public.usuario
TO cafeterias_registro_owner;

GRANT INSERT (id_usuario, id_rol)
ON public.usuario_rol
TO cafeterias_registro_owner;

-- 5. Funcion con rol de usuario general fijo.
CREATE OR REPLACE FUNCTION public.registrar_usuario_general(
    p_nombre VARCHAR(150),
    p_correo VARCHAR(255),
    p_password_hash TEXT,
    p_id_campus_origen SMALLINT
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog
AS $$
DECLARE
    v_id_usuario UUID;
BEGIN
    IF p_nombre IS NULL
       OR LENGTH(BTRIM(p_nombre)) = 0 THEN
        RAISE EXCEPTION 'Nombre invalido'
            USING ERRCODE = '22023';
    END IF;

    IF p_correo IS NULL
       OR LENGTH(BTRIM(p_correo)) < 3 THEN
        RAISE EXCEPTION 'Correo invalido'
            USING ERRCODE = '22023';
    END IF;

    -- La API debe entregar un hash Argon2id,
    -- nunca una contrasena en texto plano.
    IF p_password_hash IS NULL
       OR p_password_hash NOT LIKE '$argon2id$%' THEN
        RAISE EXCEPTION 'Hash de contrasena invalido'
            USING ERRCODE = '22023';
    END IF;

    INSERT INTO public.usuario (
        nombre,
        correo,
        password_hash,
        id_campus_origen
    )
    VALUES (
        BTRIM(p_nombre),
        LOWER(BTRIM(p_correo)),
        p_password_hash,
        p_id_campus_origen
    )
    RETURNING id_usuario INTO v_id_usuario;

    -- Rol fijo: USUARIO_GENERAL.
    -- El cliente no puede proporcionar otro rol.
    INSERT INTO public.usuario_rol (
        id_usuario,
        id_rol
    )
    VALUES (
        v_id_usuario,
        1
    );

    RETURN v_id_usuario;
END;
$$;

-- 6. La funcion no debe pertenecer a una cuenta
-- superusuaria de uso general.
-- PostgreSQL requiere temporalmente CREATE sobre
-- el esquema para transferir la propiedad.
GRANT CREATE ON SCHEMA public
TO cafeterias_registro_owner;

ALTER FUNCTION public.registrar_usuario_general(
    VARCHAR, VARCHAR, TEXT, SMALLINT
)
OWNER TO cafeterias_registro_owner;

REVOKE CREATE ON SCHEMA public
FROM cafeterias_registro_owner;

-- 7. Retirar acceso publico y conceder solo al rol API.
REVOKE ALL ON FUNCTION public.registrar_usuario_general(
    VARCHAR, VARCHAR, TEXT, SMALLINT
)
FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.registrar_usuario_general(
    VARCHAR, VARCHAR, TEXT, SMALLINT
)
TO cafeterias_registro;

COMMIT;
