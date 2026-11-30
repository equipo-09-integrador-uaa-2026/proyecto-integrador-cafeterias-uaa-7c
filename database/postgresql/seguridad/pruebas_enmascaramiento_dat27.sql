-- Ejecutar por bloques en pgAdmin; autocommit activo.
SELECT current_database(), current_user;
SELECT column_name,data_type FROM information_schema.columns WHERE table_schema='public' AND table_name='usuario' ORDER BY ordinal_position;
SELECT rolname,rolsuper,rolbypassrls FROM pg_roles WHERE rolname IN ('cafeterias_analitica','cafeterias_auth','cafeterias_api');
SELECT count(*) AS usuarios_originales FROM public.usuario;
SELECT has_table_privilege('cafeterias_analitica','public.usuario','SELECT') AS lectura_usuario,
 has_column_privilege('cafeterias_analitica','public.usuario','correo','SELECT') AS lectura_correo,
 has_column_privilege('cafeterias_analitica','public.usuario','password_hash','SELECT') AS lectura_password_hash;
SELECT * FROM dat27_lab.usuarios_sinteticos ORDER BY correo;
SELECT has_schema_privilege('cafeterias_analitica','dat27_lab','USAGE') AS acceso_esquema,
 has_table_privilege('cafeterias_analitica','dat27_lab.usuarios_protegidos','SELECT') AS lectura_protegida,
 has_table_privilege('cafeterias_analitica','dat27_lab.usuarios_sinteticos','SELECT') AS lectura_original,
 has_table_privilege('cafeterias_analitica','dat27_lab.usuarios_sinteticos','UPDATE') AS escritura_original,
 has_column_privilege('cafeterias_analitica','dat27_lab.usuarios_sinteticos','password_hash','SELECT') AS lectura_hash;
SET ROLE cafeterias_analitica;
SELECT current_user;
SELECT * FROM dat27_lab.usuarios_protegidos ORDER BY campus;
-- Ejecutar cada negativa individualmente: esperar SQLSTATE 42501.
SELECT * FROM dat27_lab.usuarios_sinteticos;
SELECT correo FROM dat27_lab.usuarios_sinteticos;
SELECT password_hash FROM dat27_lab.usuarios_sinteticos;
UPDATE dat27_lab.usuarios_sinteticos SET nombre='Modificacion no autorizada' WHERE FALSE;
SELECT campus,count(*) AS total_usuarios FROM dat27_lab.usuarios_protegidos GROUP BY campus ORDER BY campus;
RESET ROLE;
SELECT current_user;
-- Comparar con hash inicial de esta misma instalación; UUID aleatorios.
SELECT count(*) AS registros, encode(sha256(convert_to(jsonb_agg(to_jsonb(u) ORDER BY id_usuario)::text,'UTF8')),'hex') AS sha256 FROM dat27_lab.usuarios_sinteticos u;
SELECT count(*) AS usuarios_originales FROM public.usuario;
