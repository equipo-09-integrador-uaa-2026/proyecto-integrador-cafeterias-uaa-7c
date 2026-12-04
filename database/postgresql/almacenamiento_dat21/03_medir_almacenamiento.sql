-- DAT-21: Medicion de almacenamiento PostgreSQL.
-- Consulta de solo lectura para fragmentos, primarios y replicas.
-- Todas las magnitudes de almacenamiento se expresan en bytes.

SET TIME ZONE 'UTC';

SELECT
    current_database() AS base_datos,
    pg_is_in_recovery() AS replica,
    COUNT(*) AS registros,
    pg_database_size(current_database()) AS bd_bytes,
    pg_relation_size(
        'dat21_lab.eventos_sinteticos'
    ) AS tabla_bytes,
    pg_table_size(
        'dat21_lab.eventos_sinteticos'
    ) AS tabla_completa_bytes,
    pg_indexes_size(
        'dat21_lab.eventos_sinteticos'
    ) AS indices_bytes,
    pg_total_relation_size(
        'dat21_lab.eventos_sinteticos'
    ) AS total_relacion_bytes
FROM dat21_lab.eventos_sinteticos;