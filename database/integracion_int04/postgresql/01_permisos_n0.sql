-- INT-04: permisos adicionales centrales, sin contrasenas.
BEGIN;
DO $$ BEGIN
 IF current_database() <> 'cafeterias_int_n0' THEN RAISE EXCEPTION 'Base incorrecta'; END IF;
 IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='cafeterias_sync') THEN
 CREATE ROLE cafeterias_sync NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
 END IF;
END $$;
ALTER ROLE cafeterias_writer LOGIN;
GRANT CONNECT ON DATABASE cafeterias_int_n0 TO cafeterias_sync;
GRANT USAGE ON SCHEMA public TO cafeterias_sync;
GRANT SELECT (id_usuario,nombre,correo,id_campus_origen,fecha_registro) ON public.usuario TO cafeterias_sync;
GRANT SELECT ON public.usuario_rol,public.usuario_establecimiento TO cafeterias_sync;
GRANT SELECT (id_establecimiento,activo) ON public.establecimiento TO cafeterias_sync;
GRANT SELECT (id_usuario) ON public.usuario TO cafeterias_writer;
GRANT SELECT ON public.usuario_rol,public.usuario_establecimiento TO cafeterias_writer;
GRANT SELECT (id_campus_origen,fecha_registro) ON public.usuario TO cafeterias_auth;
GRANT SELECT ON public.campus,public.cafeteria TO cafeterias_auth;
GRANT SELECT (id_cafeteria,nombre) ON public.establecimiento TO cafeterias_auth;
ALTER ROLE cafeterias_sync LOGIN;
COMMIT;
