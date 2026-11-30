-- DAT-27 / #106. Ejecutar como administrador en cafeterias_uaa_dev.
-- Solo instalación nueva; no repetir sobre el esquema existente.
BEGIN;
DO $$ BEGIN
 IF current_database() <> 'cafeterias_uaa_dev' OR to_regnamespace('dat27_lab') IS NOT NULL THEN
  RAISE EXCEPTION 'Base incorrecta o laboratorio existente';
 END IF;
END $$;
CREATE SCHEMA dat27_lab;
CREATE TABLE dat27_lab.usuarios_sinteticos (
 id_usuario UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 nombre VARCHAR(150) NOT NULL,
 correo VARCHAR(255) NOT NULL UNIQUE,
 password_hash TEXT NOT NULL,
 campus VARCHAR(100) NOT NULL
);
INSERT INTO dat27_lab.usuarios_sinteticos (nombre,correo,password_hash,campus) VALUES
 ('Ana Prueba','ana.prueba@example.com','HASH_FICTICIO_01','Central'),
 ('Luis Ejemplo','luis.ejemplo@example.com','HASH_FICTICIO_02','Sur'),
 ('Maria Demo','maria.demo@example.com','HASH_FICTICIO_03','Posta Zootecnica');
-- Capturar hash inicial antes de aplicar la vista y permisos.
SELECT count(*) AS registros, encode(sha256(convert_to(jsonb_agg(to_jsonb(u) ORDER BY id_usuario)::text,'UTF8')),'hex') AS sha256 FROM dat27_lab.usuarios_sinteticos u;
CREATE VIEW dat27_lab.usuarios_protegidos AS
SELECT left(nombre,1)||'*****' AS nombre_enmascarado,
 left(correo,1)||'*****@*****' AS correo_enmascarado, campus
FROM dat27_lab.usuarios_sinteticos;
REVOKE ALL ON SCHEMA dat27_lab FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA dat27_lab FROM PUBLIC, cafeterias_analitica;
GRANT USAGE ON SCHEMA dat27_lab TO cafeterias_analitica;
GRANT SELECT ON dat27_lab.usuarios_protegidos TO cafeterias_analitica;
COMMIT;
