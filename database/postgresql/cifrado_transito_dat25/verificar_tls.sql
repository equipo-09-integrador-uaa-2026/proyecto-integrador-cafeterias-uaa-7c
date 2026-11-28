-- DAT-25 / #99. Consultas sin cambios de datos.
-- En una conexión TCP TLS:
SELECT ssl, version, cipher, bits FROM pg_stat_ssl WHERE pid = pg_backend_pid();
-- En el primario:
SELECT r.application_name, r.state, r.sync_state, s.ssl, s.version, s.cipher, s.bits
FROM pg_stat_replication r JOIN pg_stat_ssl s ON r.pid = s.pid;
SELECT line_number, type, database, user_name, address, auth_method, error FROM pg_hba_file_rules ORDER BY line_number;
-- En ambos nodos, después de crear el registro de prueba:
SELECT pg_is_in_recovery();
SELECT * FROM public.prueba_tls_dat25;
