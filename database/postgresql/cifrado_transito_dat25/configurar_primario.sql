-- DAT-25 / #99. Ejecutar con psql como dat17 en N1, solo después de generar los certificados y respaldar configuración.
-- No ejecutar dentro de una transacción ni en la réplica.
\set ON_ERROR_STOP on
ALTER SYSTEM SET ssl_cert_file = 'tls_dat25/server.crt';
ALTER SYSTEM SET ssl_key_file = 'tls_dat25/server.key';
ALTER SYSTEM SET ssl_min_protocol_version = 'TLSv1.2';
ALTER SYSTEM SET ssl = 'on';
SELECT pg_reload_conf();
SELECT name, setting, pending_restart FROM pg_settings WHERE name IN ('ssl','ssl_cert_file','ssl_key_file','ssl_min_protocol_version') ORDER BY name;
