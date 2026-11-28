-- DAT-24. Ejecutar por bloques como postgres en cafeterias_uaa_dev.
SELECT current_database(),current_user,session_user;
SELECT rolname,rolcanlogin,rolsuper,rolcreatedb,rolcreaterole,rolreplication,rolbypassrls FROM pg_roles WHERE rolname='postgres' OR rolname LIKE 'cafeterias_%' ORDER BY rolname;
SELECT grantee,table_name,privilege_type FROM information_schema.role_table_grants WHERE table_schema='public' AND grantee LIKE 'cafeterias_%';
SELECT grantee,table_name,column_name,privilege_type FROM information_schema.column_privileges WHERE table_schema='public' AND grantee LIKE 'cafeterias_%';
SELECT miembro.rolname AS cuenta,grupo.rolname AS rol_asignado,m.admin_option FROM pg_auth_members m JOIN pg_roles miembro ON miembro.oid=m.member JOIN pg_roles grupo ON grupo.oid=m.roleid WHERE miembro.rolname LIKE 'cafeterias_%';
-- Consolidación de las 22 comprobaciones observadas en tres consultas.
SELECT prueba,esperado,obtenido,CASE WHEN esperado=obtenido THEN 'OK' ELSE 'ERROR' END AS resultado FROM (VALUES
 ('API consultar catálogo',TRUE,has_table_privilege('cafeterias_api','public.producto','SELECT')),
 ('API modificar catálogo',FALSE,has_table_privilege('cafeterias_api','public.producto','UPDATE')),
 ('API consultar contraseñas',FALSE,has_column_privilege('cafeterias_api','public.usuario','password_hash','SELECT')),
 ('AUTH consultar credenciales',TRUE,has_column_privilege('cafeterias_auth','public.usuario','password_hash','SELECT')),
 ('AUTH modificar contraseñas',FALSE,has_column_privilege('cafeterias_auth','public.usuario','password_hash','UPDATE')),
 ('PEDIDOS registrar pedido',TRUE,has_table_privilege('cafeterias_pedidos','public.pedido','INSERT')),
 ('PEDIDOS actualizar total',TRUE,has_column_privilege('cafeterias_pedidos','public.pedido','total','UPDATE')),
 ('PEDIDOS cambiar estado',FALSE,has_column_privilege('cafeterias_pedidos','public.pedido','estado','UPDATE')),
 ('WRITER registrar producto',TRUE,has_table_privilege('cafeterias_writer','public.producto','INSERT')),
 ('WRITER cambiar estado',TRUE,has_column_privilege('cafeterias_writer','public.pedido','estado','UPDATE')),
 ('WRITER consultar contraseñas',FALSE,has_column_privilege('cafeterias_writer','public.usuario','password_hash','SELECT')),
 ('Resumen pedidos',TRUE,has_table_privilege('cafeterias_analitica','analitica.resumen_pedidos_campus','SELECT')),
 ('Resumen catálogo',TRUE,has_table_privilege('cafeterias_analitica','analitica.resumen_catalogo','SELECT')),
 ('Usuarios',FALSE,has_table_privilege('cafeterias_analitica','public.usuario','SELECT')),
 ('Pedidos individuales',FALSE,has_table_privilege('cafeterias_analitica','public.pedido','SELECT')),
 ('Insertar pedidos',FALSE,has_table_privilege('cafeterias_analitica','public.pedido','INSERT')),
 ('Eliminar pedidos',FALSE,has_table_privilege('cafeterias_analitica','public.pedido','DELETE')),
 ('Analítica contraseñas',FALSE,has_column_privilege('cafeterias_analitica','public.usuario','password_hash','SELECT')),
 ('Analítica crear objetos',FALSE,has_schema_privilege('cafeterias_analitica','public','CREATE')),
 ('cafeterias_pedidos calcular_total_pedido',TRUE,has_function_privilege('cafeterias_pedidos','public.calcular_total_pedido(uuid)','EXECUTE')),
 ('cafeterias_pedidos actualizar_total_pedido',TRUE,has_function_privilege('cafeterias_pedidos','public.actualizar_total_pedido(uuid)','EXECUTE')),
 ('cafeterias_analitica actualizar_total_pedido',FALSE,has_function_privilege('cafeterias_analitica','public.actualizar_total_pedido(uuid)','EXECUTE'))
) AS pruebas(prueba,esperado,obtenido);
-- Lectura analítica autorizada
BEGIN;
SET LOCAL ROLE cafeterias_analitica;
SELECT current_user,* FROM analitica.resumen_pedidos_campus;
SELECT * FROM analitica.resumen_catalogo;
ROLLBACK;
-- Operaciones API autorizadas (sin filas modificadas)
BEGIN;
SET LOCAL ROLE cafeterias_api;
SELECT current_user,count(*) FROM public.campus;
SET LOCAL ROLE cafeterias_pedidos;
SELECT current_user,count(*) FROM public.pedido;
SET LOCAL ROLE cafeterias_writer;
UPDATE public.pedido SET estado=estado WHERE FALSE;
ROLLBACK;
-- Ejecutar cada bloque negativo por separado; esperar 42501 y ejecutar ROLLBACK incluso si hay error.
BEGIN;
SET LOCAL ROLE cafeterias_pedidos;
UPDATE public.pedido SET estado='CANCELADO' WHERE FALSE;
ROLLBACK;
BEGIN;
SET LOCAL ROLE cafeterias_analitica;
SELECT password_hash FROM public.usuario LIMIT 0;
ROLLBACK;
BEGIN;
SET LOCAL ROLE cafeterias_analitica;
DELETE FROM public.pedido WHERE FALSE;
ROLLBACK;
SELECT current_user;
