-- FL-14 / Python: lector acotado para indicadores de pedidos.
-- Ejecutar en cafeterias_uaa_dev como administrador; no manipula pedidos.
-- Establecer la contraseña DESPUES mediante \password cafeterias_indicadores en psql.
BEGIN;
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cafeterias_indicadores') THEN
        CREATE ROLE cafeterias_indicadores LOGIN;
    END IF;
END;
$$;

GRANT CONNECT ON DATABASE cafeterias_uaa_dev TO cafeterias_indicadores;
GRANT USAGE ON SCHEMA public TO cafeterias_indicadores;
GRANT SELECT (id_usuario, nombre) ON TABLE public.usuario TO cafeterias_indicadores;
GRANT SELECT (id_usuario, id_rol) ON TABLE public.usuario_rol TO cafeterias_indicadores;
GRANT SELECT (id_usuario, id_establecimiento) ON TABLE public.usuario_establecimiento TO cafeterias_indicadores;
GRANT SELECT (id_establecimiento, activo) ON TABLE public.establecimiento TO cafeterias_indicadores;
GRANT SELECT (id_pedido, id_usuario, id_establecimiento, fecha_hora, estado, total)
    ON TABLE public.pedido TO cafeterias_indicadores;
GRANT SELECT (id_pedido, id_producto, cantidad, comentario)
    ON TABLE public.detalle_pedido TO cafeterias_indicadores;
GRANT SELECT (id_producto, nombre)
    ON TABLE public.producto TO cafeterias_indicadores;
COMMIT;
