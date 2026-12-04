-- DAT-21: Generacion determinista de cargas progresivas.
-- campus = 0: conjunto completo.
-- campus = 1, 2 o 3: fragmento correspondiente.
-- Ejecutar exclusivamente en nodos con escritura.

SET TIME ZONE 'UTC';

WITH eventos AS (
    SELECT
        i AS id_evento,
        1 + ((i - 1) % 3) AS id_campus
    FROM generate_series(
        :inicio::bigint,
        :fin::bigint
    ) AS serie(i)
)
INSERT INTO dat21_lab.eventos_sinteticos (
    id_evento,
    fecha_hora_utc,
    id_campus,
    id_establecimiento,
    id_producto,
    tipo_evento,
    duracion_ms,
    resultado
)
SELECT
    id_evento,
    TIMESTAMPTZ '2026-11-01 00:00:00+00'
        + id_evento * INTERVAL '1 second',
    id_campus,
    id_campus * 10,
    1 + (id_evento % 2),
    CASE id_evento % 3
        WHEN 0 THEN 'consulta_menu'
        WHEN 1 THEN 'consulta_producto'
        ELSE 'consulta_disponibilidad'
    END,
    20 + ((id_evento * 37) % 2981),
    CASE
        WHEN id_evento % 10 = 0 THEN 'error'
        ELSE 'ok'
    END
FROM eventos
WHERE :campus = 0
   OR id_campus = :campus
ORDER BY id_evento;