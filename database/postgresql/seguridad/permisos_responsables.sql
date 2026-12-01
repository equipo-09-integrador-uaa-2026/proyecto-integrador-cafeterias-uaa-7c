
-- Issue #124 - Administracion de responsables
-- Ejecutar como postgres en cafeterias_uaa_dev.
-- No recrea tablas ni modifica el registro publico.

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'cafeterias_uaa_dev' THEN
        RAISE EXCEPTION 'Base de datos no autorizada';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'cafeterias_responsables_owner'
    ) THEN
        CREATE ROLE cafeterias_responsables_owner
            NOLOGIN NOSUPERUSER NOCREATEDB
            NOCREATEROLE NOREPLICATION NOBYPASSRLS;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'cafeterias_responsables'
    ) THEN
        CREATE ROLE cafeterias_responsables
            LOGIN NOINHERIT NOSUPERUSER NOCREATEDB
            NOCREATEROLE NOREPLICATION NOBYPASSRLS;
    END IF;
END;
$$;

GRANT CONNECT ON DATABASE cafeterias_uaa_dev
TO cafeterias_responsables;

GRANT USAGE ON SCHEMA public
TO cafeterias_responsables, cafeterias_responsables_owner;

-- El propietario interno recibe solo los permisos
-- necesarios para ejecutar las funciones.
GRANT SELECT (id_usuario, nombre, correo)
ON public.usuario TO cafeterias_responsables_owner;

GRANT SELECT (id_usuario, id_rol)
ON public.usuario_rol TO cafeterias_responsables_owner;

GRANT SELECT (id_usuario, id_establecimiento)
ON public.usuario_establecimiento
TO cafeterias_responsables_owner;

GRANT SELECT (id_establecimiento, activo)
ON public.establecimiento
TO cafeterias_responsables_owner;

GRANT UPDATE (activo)
ON public.establecimiento
TO cafeterias_responsables_owner;

GRANT INSERT (id_usuario, id_rol, asignado_por)
ON public.usuario_rol TO cafeterias_responsables_owner;

GRANT DELETE ON public.usuario_rol
TO cafeterias_responsables_owner;

GRANT INSERT (id_usuario, id_establecimiento)
ON public.usuario_establecimiento
TO cafeterias_responsables_owner;

GRANT DELETE ON public.usuario_establecimiento
TO cafeterias_responsables_owner;

GRANT INSERT (id_usuario, id_rol, accion, realizado_por)
ON public.historial_roles
TO cafeterias_responsables_owner;

-- 1. Verificar que el actor tiene ADMIN_GENERAL.
-- El UUID proviene del JWT validado por FastAPI.
CREATE OR REPLACE FUNCTION public._exigir_admin_general(
    p_actor UUID
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.usuario_rol AS ur
        WHERE ur.id_usuario = p_actor
          AND ur.id_rol = 3
    ) THEN
        RAISE EXCEPTION 'Operacion no autorizada'
            USING ERRCODE = '42501';
    END IF;
END;
$$;

-- 2. Buscar una cuenta por correo exacto.
CREATE OR REPLACE FUNCTION public.buscar_usuario_responsable(
    p_actor UUID,
    p_correo TEXT
)
RETURNS TABLE (
    id_usuario UUID,
    nombre VARCHAR(150),
    correo VARCHAR(255)
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $$
BEGIN
    PERFORM public._exigir_admin_general(p_actor);

    RETURN QUERY
    SELECT u.id_usuario, u.nombre, u.correo
    FROM public.usuario AS u
    WHERE LOWER(u.correo) = LOWER(BTRIM(p_correo))
    LIMIT 1;
END;
$$;

-- 3. Listar responsables de un establecimiento.
CREATE OR REPLACE FUNCTION public.listar_responsables(
    p_actor UUID,
    p_establecimiento UUID
)
RETURNS TABLE (
    id_usuario UUID,
    nombre VARCHAR(150),
    correo VARCHAR(255),
    id_establecimiento UUID
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $$
BEGIN
    PERFORM public._exigir_admin_general(p_actor);

    IF NOT EXISTS (
        SELECT 1
        FROM public.establecimiento AS e
        WHERE e.id_establecimiento = p_establecimiento
    ) THEN
        RAISE EXCEPTION 'Establecimiento no encontrado'
            USING ERRCODE = 'P0002';
    END IF;

    RETURN QUERY
    SELECT
        u.id_usuario,
        u.nombre,
        u.correo,
        ue.id_establecimiento
    FROM public.usuario_establecimiento AS ue
    JOIN public.usuario AS u
      ON u.id_usuario = ue.id_usuario
    WHERE ue.id_establecimiento = p_establecimiento
    ORDER BY u.nombre, u.id_usuario;
END;
$$;

-- 4. Asignar responsable.
CREATE OR REPLACE FUNCTION public.asignar_responsable(
    p_actor UUID,
    p_usuario UUID,
    p_establecimiento UUID
)
RETURNS TABLE (
    id_usuario UUID,
    nombre VARCHAR(150),
    correo VARCHAR(255),
    id_establecimiento UUID
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
    v_rol_insertado INTEGER;
BEGIN
    PERFORM public._exigir_admin_general(p_actor);

    -- Serializar cambios de un mismo usuario.
    PERFORM pg_catalog.pg_advisory_xact_lock(
        124, pg_catalog.hashtext(p_usuario::TEXT)
    );

    IF NOT EXISTS (
        SELECT 1 FROM public.usuario AS u
        WHERE u.id_usuario = p_usuario
    ) THEN
        RAISE EXCEPTION 'Usuario no encontrado'
            USING ERRCODE = 'P0002';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM public.establecimiento AS e
        WHERE e.id_establecimiento = p_establecimiento
          AND e.activo = TRUE
    ) THEN
        RAISE EXCEPTION 'Establecimiento inexistente o inactivo'
            USING ERRCODE = 'P0002';
    END IF;

    IF EXISTS (
        SELECT 1 FROM public.usuario_rol AS ur
        WHERE ur.id_usuario = p_usuario
          AND ur.id_rol = 3
    ) THEN
        RAISE EXCEPTION
            'Un administrador general no requiere esta asignacion'
            USING ERRCODE = '22023';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.usuario_establecimiento AS ue
        WHERE ue.id_usuario = p_usuario
          AND ue.id_establecimiento = p_establecimiento
    ) THEN
        RAISE EXCEPTION 'Asignacion duplicada'
            USING ERRCODE = '23505';
    END IF;

    -- Agregar rol 2 solo cuando haga falta.
    INSERT INTO public.usuario_rol (
        id_usuario, id_rol, asignado_por
    )
    VALUES (p_usuario, 2, p_actor)
    ON CONFLICT DO NOTHING;

    GET DIAGNOSTICS v_rol_insertado = ROW_COUNT;

    -- El trigger existente limita a 3 responsables.
    INSERT INTO public.usuario_establecimiento (
        id_usuario, id_establecimiento
    )
    VALUES (p_usuario, p_establecimiento);

    IF v_rol_insertado = 1 THEN
        INSERT INTO public.historial_roles (
            id_usuario, id_rol, accion, realizado_por
        )
        VALUES (p_usuario, 2, 'ASIGNADO', p_actor);
    END IF;

    RETURN QUERY
    SELECT
        u.id_usuario,
        u.nombre,
        u.correo,
        p_establecimiento
    FROM public.usuario AS u
    WHERE u.id_usuario = p_usuario;
END;
$$;

-- 5. Revocar una asignacion concreta.
CREATE OR REPLACE FUNCTION public.revocar_responsable(
    p_actor UUID,
    p_usuario UUID,
    p_establecimiento UUID
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
    v_asignaciones INTEGER;
    v_roles INTEGER;
BEGIN
    PERFORM public._exigir_admin_general(p_actor);

    PERFORM pg_catalog.pg_advisory_xact_lock(
        124, pg_catalog.hashtext(p_usuario::TEXT)
    );

    -- Serializar altas y bajas sobre el establecimiento.
    UPDATE public.establecimiento
    SET activo = activo
    WHERE id_establecimiento = p_establecimiento;

    DELETE FROM public.usuario_establecimiento
    WHERE id_usuario = p_usuario
      AND id_establecimiento = p_establecimiento;

    GET DIAGNOSTICS v_asignaciones = ROW_COUNT;

    IF v_asignaciones = 0 THEN
        RAISE EXCEPTION 'Asignacion no encontrada'
            USING ERRCODE = 'P0002';
    END IF;

    -- Conservar rol 2 si administra otros establecimientos.
    IF NOT EXISTS (
        SELECT 1
        FROM public.usuario_establecimiento AS ue
        WHERE ue.id_usuario = p_usuario
    ) THEN
        DELETE FROM public.usuario_rol
        WHERE id_usuario = p_usuario
          AND id_rol = 2;

        GET DIAGNOSTICS v_roles = ROW_COUNT;

        IF v_roles = 1 THEN
            INSERT INTO public.historial_roles (
                id_usuario, id_rol, accion, realizado_por
            )
            VALUES (p_usuario, 2, 'REVOCADO', p_actor);
        END IF;
    END IF;

    RETURN TRUE;
END;
$$;

-- Transferir las funciones a un rol sin LOGIN.
GRANT CREATE ON SCHEMA public
TO cafeterias_responsables_owner;

ALTER FUNCTION public._exigir_admin_general(UUID)
OWNER TO cafeterias_responsables_owner;

ALTER FUNCTION public.buscar_usuario_responsable(UUID, TEXT)
OWNER TO cafeterias_responsables_owner;

ALTER FUNCTION public.listar_responsables(UUID, UUID)
OWNER TO cafeterias_responsables_owner;

ALTER FUNCTION public.asignar_responsable(UUID, UUID, UUID)
OWNER TO cafeterias_responsables_owner;

ALTER FUNCTION public.revocar_responsable(UUID, UUID, UUID)
OWNER TO cafeterias_responsables_owner;

REVOKE CREATE ON SCHEMA public
FROM cafeterias_responsables_owner;

-- Revocar la ejecucion publica de las funciones.
REVOKE ALL ON FUNCTION public._exigir_admin_general(UUID)
FROM PUBLIC;

REVOKE ALL ON FUNCTION public.buscar_usuario_responsable(UUID, TEXT)
FROM PUBLIC;

REVOKE ALL ON FUNCTION public.listar_responsables(UUID, UUID)
FROM PUBLIC;

REVOKE ALL ON FUNCTION public.asignar_responsable(UUID, UUID, UUID)
FROM PUBLIC;

REVOKE ALL ON FUNCTION public.revocar_responsable(UUID, UUID, UUID)
FROM PUBLIC;

-- La API puede ejecutar solo las cuatro funciones publicadas.
GRANT EXECUTE ON FUNCTION
    public.buscar_usuario_responsable(UUID, TEXT),
    public.listar_responsables(UUID, UUID),
    public.asignar_responsable(UUID, UUID, UUID),
    public.revocar_responsable(UUID, UUID, UUID)
TO cafeterias_responsables;

COMMIT;
