
-- =====================================================
-- DAT-20: Consulta de usuarios y sesiones PostgreSQL
-- Ingenieria de Datos I
-- Issue #79
-- =====================================================

\echo '=== USUARIOS DEL LABORATORIO ==='

SELECT
    rolname AS usuario,
    rolcanlogin AS puede_iniciar_sesion,
    rolsuper AS superusuario,
    rolreplication AS replicacion
FROM pg_roles
WHERE rolname IN ('dat17', 'dat17_replica')
ORDER BY rolname;

\echo '=== SESIONES DE CLIENTES ==='

SELECT
    pid,
    usename AS usuario,
    datname AS base_datos,
    application_name AS aplicacion,
    state AS estado,
    backend_start AS inicio_sesion,
    query_start AS inicio_consulta,
    wait_event_type AS tipo_espera,
    wait_event AS evento_espera
FROM pg_stat_activity
WHERE datname = current_database()
    AND backend_type = 'client backend'
    AND pid <> pg_backend_pid()
ORDER BY pid;

\echo '=== RESUMEN DE SESIONES ==='

SELECT
    COUNT(*) AS total_sesiones,
    COUNT(*) FILTER (
        WHERE state = 'active'
    ) AS sesiones_activas,
    COUNT(*) FILTER (
        WHERE state = 'idle'
    ) AS sesiones_inactivas,
    COUNT(*) FILTER (
        WHERE application_name LIKE 'DAT20_%'
    ) AS sesiones_dat20
FROM pg_stat_activity
WHERE datname = current_database()
    AND backend_type = 'client backend'
    AND pid <> pg_backend_pid();
