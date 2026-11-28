-- DAT-25 / #99. Ejecutar una sola vez con psql en N1-R, después de copiar root.crt.
-- Conserva primary_conninfo existente. No imprimirlo: puede contener secretos.
\set ON_ERROR_STOP on
SELECT format(
    'ALTER SYSTEM SET primary_conninfo = %L',
    current_setting('primary_conninfo') ||
    ' sslmode=verify-full sslrootcert=/var/lib/postgresql/18/docker/tls_dat25/root.crt gssencmode=disable'
) WHERE pg_is_in_recovery() AND current_setting('primary_conninfo') <> '' \gexec
SELECT pg_reload_conf();
SELECT status, sender_host, sender_port FROM pg_stat_wal_receiver;
