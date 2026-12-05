-- INT-04: permisos adicionales de fragmentos primarios.
BEGIN;
DO $$ BEGIN
 IF current_database() NOT IN ('cafeterias_int_n1','cafeterias_int_n2','cafeterias_int_n3') OR pg_is_in_recovery() THEN RAISE EXCEPTION 'Base o nodo incorrecto'; END IF;
 IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='cafeterias_sync') THEN
 CREATE ROLE cafeterias_sync NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
 END IF;
 IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='cafeterias_indicadores') THEN
 CREATE ROLE cafeterias_indicadores NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
 END IF;
 EXECUTE format('GRANT CONNECT ON DATABASE %I TO cafeterias_sync,cafeterias_indicadores',current_database());
END $$;
ALTER ROLE cafeterias_pedidos LOGIN;
ALTER ROLE cafeterias_writer LOGIN;
GRANT USAGE ON SCHEMA public TO cafeterias_sync,cafeterias_indicadores;
GRANT SELECT, INSERT, UPDATE ON public.categoria,public.producto,public.menu TO cafeterias_sync;
GRANT SELECT (id_usuario,nombre,correo,id_campus_origen,fecha_registro) ON public.usuario TO cafeterias_sync;
GRANT INSERT (id_usuario,nombre,correo,id_campus_origen,fecha_registro,password_hash), UPDATE (nombre,correo,id_campus_origen) ON public.usuario TO cafeterias_sync;
GRANT SELECT,INSERT,DELETE ON public.usuario_rol,public.usuario_establecimiento TO cafeterias_sync;
GRANT SELECT (id_establecimiento,activo), UPDATE (activo) ON public.establecimiento TO cafeterias_sync;
GRANT SELECT (id_usuario) ON public.usuario TO cafeterias_indicadores,cafeterias_writer;
-- El listado autorizado de pedidos solo necesita el nombre del cliente.
GRANT SELECT (nombre) ON public.usuario TO cafeterias_indicadores;
GRANT SELECT ON public.usuario_rol,public.usuario_establecimiento,public.establecimiento TO cafeterias_indicadores,cafeterias_writer;
GRANT SELECT ON public.pedido,public.detalle_pedido,public.producto TO cafeterias_indicadores;
ALTER ROLE cafeterias_sync LOGIN;
ALTER ROLE cafeterias_indicadores LOGIN;
COMMIT;
