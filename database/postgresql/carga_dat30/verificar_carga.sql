SET TIME ZONE 'UTC';
SELECT COUNT(*) AS total, COUNT(DISTINCT id_evento) AS unicos, COUNT(*) - COUNT(DISTINCT id_evento) AS duplicados FROM dat30_lab.eventos_sinteticos;
SELECT id_campus, COUNT(*) AS total FROM dat30_lab.eventos_sinteticos GROUP BY id_campus ORDER BY id_campus;
SELECT pg_size_pretty(pg_relation_size('dat30_lab.eventos_sinteticos')) AS tabla, pg_size_pretty(pg_indexes_size('dat30_lab.eventos_sinteticos')) AS indices, pg_size_pretty(pg_total_relation_size('dat30_lab.eventos_sinteticos')) AS total;
SELECT id_campus, COUNT(*) AS total, MD5(string_agg(to_jsonb(e)::text, '|' ORDER BY id_evento)) AS hash FROM dat30_lab.eventos_sinteticos e GROUP BY id_campus ORDER BY id_campus;
SELECT COUNT(*) AS total, encode(sha256(convert_to(string_agg(to_jsonb(e)::text, '|' ORDER BY id_evento), 'UTF8')), 'hex') AS sha256 FROM dat30_lab.eventos_sinteticos e;
