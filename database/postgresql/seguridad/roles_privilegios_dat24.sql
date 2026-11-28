-- DAT-24 / Issue #97. Consolidación de la configuración local.
-- Ejecutar como administrador únicamente en cafeterias_uaa_dev.
-- Revisar antes de usar en otra instalación: los REVOKE afectan PUBLIC.
-- No contiene contraseñas. No ejecutar nuevamente si ya se configuró.
BEGIN;
DO $$
DECLARE r text;
BEGIN
 IF current_database() <> 'cafeterias_uaa_dev' THEN
  RAISE EXCEPTION 'Base incorrecta';
 END IF;
 FOREACH r IN ARRAY ARRAY['cafeterias_api','cafeterias_auth','cafeterias_pedidos','cafeterias_writer','cafeterias_analitica'] LOOP
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname=r) THEN
   EXECUTE format('CREATE ROLE %I LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS',r);
  ELSE
   RAISE EXCEPTION 'Rol % existente: revisar privilegios antes de aplicar',r;
  END IF;
 END LOOP;
END $$;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT CONNECT ON DATABASE cafeterias_uaa_dev TO cafeterias_api,cafeterias_auth,cafeterias_pedidos,cafeterias_writer,cafeterias_analitica;
GRANT USAGE ON SCHEMA public TO cafeterias_api,cafeterias_auth,cafeterias_pedidos,cafeterias_writer;
GRANT SELECT ON public.campus,public.cafeteria,public.establecimiento,public.categoria,public.producto,public.menu TO cafeterias_api,cafeterias_writer;
GRANT SELECT (id_usuario,nombre,correo,password_hash) ON public.usuario TO cafeterias_auth;
-- Permisos reutilizados de permisos_perfil_usuario.sql
GRANT SELECT (id_usuario,id_rol) ON public.usuario_rol TO cafeterias_auth,cafeterias_writer;
GRANT SELECT (id_rol,nombre) ON public.rol TO cafeterias_auth,cafeterias_writer;
GRANT SELECT (id_usuario,id_establecimiento) ON public.usuario_establecimiento TO cafeterias_auth,cafeterias_writer;
GRANT SELECT (id_establecimiento,activo) ON public.establecimiento TO cafeterias_auth;
-- Permisos reutilizados de permisos_pedidos.sql
GRANT SELECT ON public.establecimiento,public.cafeteria,public.menu,public.pedido,public.detalle_pedido,public.historial_pedido TO cafeterias_pedidos;
GRANT INSERT ON public.pedido,public.detalle_pedido,public.historial_pedido TO cafeterias_pedidos;
GRANT UPDATE (total) ON public.pedido TO cafeterias_pedidos;
GRANT EXECUTE ON FUNCTION public.calcular_total_pedido(uuid),public.fn_trigger_actualizar_total_pedido() TO cafeterias_pedidos;
GRANT EXECUTE ON PROCEDURE public.actualizar_total_pedido(uuid) TO cafeterias_pedidos;
-- Permisos reutilizados de permisos_estados_pedido.sql
GRANT SELECT (id_pedido,id_establecimiento,estado) ON public.pedido TO cafeterias_writer;
GRANT UPDATE (estado) ON public.pedido TO cafeterias_writer;
GRANT INSERT ON public.historial_pedido TO cafeterias_writer;
GRANT SELECT (id_usuario) ON public.usuario TO cafeterias_writer;
GRANT INSERT ON public.producto,public.menu TO cafeterias_writer;
GRANT UPDATE (id_categoria,nombre,descripcion,ingredientes,alergenos,imagen_url) ON public.producto TO cafeterias_writer;
GRANT UPDATE (precio,disponible,actualizado_en) ON public.menu TO cafeterias_writer;
CREATE SCHEMA IF NOT EXISTS analitica;
REVOKE ALL ON SCHEMA analitica FROM PUBLIC;
CREATE OR REPLACE VIEW analitica.resumen_pedidos_campus AS
 SELECT c.id_campus,c.nombre AS campus,count(p.id_pedido) AS cantidad_pedidos,coalesce(sum(p.total),0) AS importe_total
 FROM public.campus c LEFT JOIN public.pedido p ON c.id_campus=p.id_campus GROUP BY c.id_campus,c.nombre;
CREATE OR REPLACE VIEW analitica.resumen_catalogo AS
 SELECT e.id_establecimiento,e.nombre AS establecimiento,count(m.id_producto) AS productos,count(m.id_producto) FILTER (WHERE m.disponible=TRUE) AS productos_disponibles
 FROM public.establecimiento e LEFT JOIN public.menu m ON e.id_establecimiento=m.id_establecimiento GROUP BY e.id_establecimiento,e.nombre;
GRANT USAGE ON SCHEMA analitica TO cafeterias_analitica;
GRANT SELECT ON analitica.resumen_pedidos_campus,analitica.resumen_catalogo TO cafeterias_analitica;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;
REVOKE EXECUTE ON ALL ROUTINES IN SCHEMA public FROM PUBLIC;
COMMIT;
