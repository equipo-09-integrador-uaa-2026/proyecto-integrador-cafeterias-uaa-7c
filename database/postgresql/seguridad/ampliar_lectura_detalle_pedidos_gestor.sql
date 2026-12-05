-- Issue #228: ampliación mínima de lectura de pedidos del gestor.
-- Ejecutar manualmente como administrador SOLO en la base autorizada.
-- No modifica usuarios, pedidos, contraseñas, contenido ni datos existentes.
-- Compatible con cafeterias_uaa_dev y fragmentos INT-04 N1/N2/N3.
\set ON_ERROR_STOP on
BEGIN;
DO $$
BEGIN
    IF current_database() NOT IN (
        'cafeterias_uaa_dev', 'cafeterias_int_n1',
        'cafeterias_int_n2', 'cafeterias_int_n3'
    ) OR pg_is_in_recovery() THEN
        RAISE EXCEPTION 'Base no autorizada o réplica de solo lectura';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cafeterias_indicadores') THEN
        RAISE EXCEPTION 'La cuenta cafeterias_indicadores no existe';
    END IF;
END;
$$;

GRANT SELECT (nombre) ON TABLE public.usuario TO cafeterias_indicadores;
GRANT SELECT (id_usuario, total) ON TABLE public.pedido TO cafeterias_indicadores;
GRANT SELECT (comentario) ON TABLE public.detalle_pedido TO cafeterias_indicadores;

DO $$
BEGIN
    IF NOT has_column_privilege('cafeterias_indicadores', 'public.usuario', 'nombre', 'SELECT')
       OR NOT has_column_privilege('cafeterias_indicadores', 'public.pedido', 'id_usuario', 'SELECT')
       OR NOT has_column_privilege('cafeterias_indicadores', 'public.pedido', 'total', 'SELECT')
       OR NOT has_column_privilege('cafeterias_indicadores', 'public.detalle_pedido', 'comentario', 'SELECT') THEN
        RAISE EXCEPTION 'Faltan permisos para el listado de pedidos';
    END IF;
    IF has_column_privilege('cafeterias_indicadores', 'public.usuario', 'correo', 'SELECT')
       OR has_column_privilege('cafeterias_indicadores', 'public.usuario', 'password_hash', 'SELECT') THEN
        RAISE EXCEPTION 'Privilegios excesivos en usuario: revisar sin ampliar';
    END IF;
END;
$$;
COMMIT;
