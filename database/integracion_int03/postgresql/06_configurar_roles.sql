
-- ============================================================
-- INT-03 - Issue #204
-- Configuracion inicial de roles y privilegios
-- Complemento de DAT-24
-- ============================================================

BEGIN;

-- Proteger las bases historicas y de desarrollo.

DO $$
DECLARE
    r TEXT;
BEGIN
    IF current_database() NOT IN (
        'cafeterias_int_n0',
        'cafeterias_int_n1',
        'cafeterias_int_n2',
        'cafeterias_int_n3'
    ) THEN
        RAISE EXCEPTION 'Base de datos incorrecta';
    END IF;

    FOREACH r IN ARRAY ARRAY[
        'cafeterias_api',
        'cafeterias_auth',
        'cafeterias_pedidos',
        'cafeterias_writer',
        'cafeterias_analitica'
    ]
    LOOP
        IF EXISTS (
            SELECT 1 FROM pg_roles WHERE rolname = r
        ) THEN
            RAISE EXCEPTION
                'El rol % ya existe. Revisar antes de continuar', r;
        END IF;

        EXECUTE format(
            'CREATE ROLE %I NOLOGIN NOSUPERUSER
             NOCREATEDB NOCREATEROLE
             NOREPLICATION NOBYPASSRLS',
            r
        );
    END LOOP;
END;
$$;

-- Restringir privilegios predeterminados de PUBLIC.

DO $$
BEGIN
    EXECUTE format(
        'REVOKE ALL ON DATABASE %I FROM PUBLIC',
        current_database()
    );
END;
$$;

REVOKE CREATE ON SCHEMA public FROM PUBLIC;

REVOKE ALL ON ALL TABLES
IN SCHEMA public FROM PUBLIC;

REVOKE ALL ON ALL SEQUENCES
IN SCHEMA public FROM PUBLIC;

REVOKE EXECUTE ON ALL ROUTINES
IN SCHEMA public FROM PUBLIC;

ALTER DEFAULT PRIVILEGES FOR ROLE dat11
REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

-- Permisos comunes de consulta del catalogo.

GRANT USAGE ON SCHEMA public TO cafeterias_api;

GRANT SELECT ON
    public.campus,
    public.cafeteria,
    public.establecimiento,
    public.categoria,
    public.producto,
    public.menu
TO cafeterias_api;

-- Privilegios diferenciados segun la responsabilidad del nodo.

DO $$
BEGIN

    EXECUTE format(
        'GRANT CONNECT ON DATABASE %I TO
         cafeterias_api,
         cafeterias_writer,
         cafeterias_analitica',
        current_database()
    );

    IF current_database() = 'cafeterias_int_n0' THEN

        -- Nodo central.

        GRANT SELECT ON public.directorio_fragmentos
        TO cafeterias_api;

        GRANT CONNECT ON DATABASE cafeterias_int_n0
        TO cafeterias_auth;

        GRANT USAGE ON SCHEMA public
        TO cafeterias_auth, cafeterias_writer;

        GRANT SELECT (
            id_usuario, nombre, correo, password_hash
        )
        ON public.usuario TO cafeterias_auth;

        GRANT SELECT ON
            public.rol,
            public.usuario_rol,
            public.usuario_establecimiento
        TO cafeterias_auth;

        GRANT SELECT (id_establecimiento, activo)
        ON public.establecimiento TO cafeterias_auth;

        GRANT SELECT ON
            public.campus,
            public.cafeteria,
            public.establecimiento,
            public.categoria,
            public.producto,
            public.menu
        TO cafeterias_writer;

        GRANT INSERT ON
            public.producto,
            public.menu
        TO cafeterias_writer;

        GRANT UPDATE (
            id_categoria,
            nombre,
            descripcion,
            ingredientes,
            alergenos,
            imagen_url
        )
        ON public.producto TO cafeterias_writer;

        GRANT UPDATE (
            precio,
            disponible,
            actualizado_en
        )
        ON public.menu TO cafeterias_writer;

    ELSE

        -- Nodos correspondientes a los campus.

        EXECUTE format(
            'GRANT CONNECT ON DATABASE %I
             TO cafeterias_pedidos',
            current_database()
        );

        GRANT USAGE ON SCHEMA public
        TO cafeterias_pedidos, cafeterias_writer;

        GRANT SELECT ON
            public.establecimiento,
            public.cafeteria,
            public.menu,
            public.pedido,
            public.detalle_pedido,
            public.historial_pedido
        TO cafeterias_pedidos;

        GRANT INSERT ON
            public.pedido,
            public.detalle_pedido,
            public.historial_pedido
        TO cafeterias_pedidos;

        GRANT UPDATE (total)
        ON public.pedido TO cafeterias_pedidos;

        GRANT EXECUTE ON FUNCTION
            public.calcular_total_pedido(UUID),
            public.fn_trigger_actualizar_total_pedido()
        TO cafeterias_pedidos;

        GRANT EXECUTE ON PROCEDURE
            public.actualizar_total_pedido(UUID)
        TO cafeterias_pedidos;

        GRANT SELECT (
            id_pedido,
            id_establecimiento,
            estado
        )
        ON public.pedido TO cafeterias_writer;

        GRANT UPDATE (estado)
        ON public.pedido TO cafeterias_writer;

        GRANT INSERT ON public.historial_pedido
        TO cafeterias_writer;

        GRANT SELECT (id_usuario)
        ON public.usuario TO cafeterias_writer;

    END IF;
END;
$$;

-- Vistas de consulta analitica.

CREATE SCHEMA IF NOT EXISTS analitica;

REVOKE ALL ON SCHEMA analitica FROM PUBLIC;

CREATE OR REPLACE VIEW analitica.resumen_pedidos_campus AS

SELECT
    c.id_campus,
    c.nombre AS campus,
    COUNT(p.id_pedido) AS cantidad_pedidos,
    COALESCE(SUM(p.total), 0) AS importe_total
FROM public.campus c
LEFT JOIN public.pedido p
    ON c.id_campus = p.id_campus
GROUP BY c.id_campus, c.nombre;

CREATE OR REPLACE VIEW analitica.resumen_catalogo AS

SELECT
    e.id_establecimiento,
    e.nombre AS establecimiento,
    COUNT(m.id_producto) AS productos,
    COUNT(m.id_producto)
        FILTER (WHERE m.disponible)
        AS productos_disponibles
FROM public.establecimiento e
LEFT JOIN public.menu m
    ON e.id_establecimiento = m.id_establecimiento
GROUP BY e.id_establecimiento, e.nombre;

GRANT USAGE ON SCHEMA analitica
TO cafeterias_analitica;

GRANT SELECT ON
    analitica.resumen_pedidos_campus,
    analitica.resumen_catalogo
TO cafeterias_analitica;

COMMIT;

-- Verificacion de los roles creados.

SELECT
    rolname,
    rolcanlogin,
    rolsuper,
    rolcreatedb,
    rolcreaterole,
    rolreplication,
    rolbypassrls
FROM pg_roles
WHERE rolname LIKE 'cafeterias_%'
ORDER BY rolname;
