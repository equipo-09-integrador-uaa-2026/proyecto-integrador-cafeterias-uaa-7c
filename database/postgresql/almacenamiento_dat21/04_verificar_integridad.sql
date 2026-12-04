-- DAT-21: Verificacion final de integridad.
-- Consultas de solo lectura.

SET TIME ZONE 'UTC';

\echo ===== IDENTIFICACION DEL NODO =====

SELECT
    current_database() AS base_datos,
    pg_is_in_recovery() AS replica;

\echo ===== INTEGRIDAD DE REGISTROS =====

SELECT
    COUNT(*) AS total,
    COUNT(DISTINCT id_evento) AS identificadores_unicos,
    COUNT(*) - COUNT(DISTINCT id_evento) AS duplicados,
    MIN(id_evento) AS id_minimo,
    MAX(id_evento) AS id_maximo,
    COUNT(*) FILTER (
        WHERE id_evento NOT BETWEEN 1 AND 100000
    ) AS fuera_intervalo,
    COUNT(*) FILTER (
        WHERE id_campus <> 1 + ((id_evento - 1) % 3)
    ) AS campus_incorrecto
FROM dat21_lab.eventos_sinteticos;

\echo ===== DISTRIBUCION Y HASH POR CAMPUS =====

SELECT
    id_campus,
    COUNT(*) AS registros,
    MD5(
        string_agg(
            to_jsonb(e)::text,
            '|' ORDER BY id_evento
        )
    ) AS hash_md5
FROM dat21_lab.eventos_sinteticos e
GROUP BY id_campus
ORDER BY id_campus;

\echo ===== HASH GLOBAL SHA-256 =====

SELECT
    COUNT(*) AS registros,
    encode(
        sha256(
            convert_to(
                string_agg(
                    to_jsonb(e)::text,
                    '|' ORDER BY id_evento
                ),
                'UTF8'
            )
        ),
        'hex'
    ) AS hash_sha256
FROM dat21_lab.eventos_sinteticos e;

\echo ===== CONSERVACION DE DAT-30 =====

SELECT
    COUNT(*) AS registros_dat30
FROM dat30_lab.eventos_sinteticos;