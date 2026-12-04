-- DAT-21: Hash canonico para conciliacion entre motores.

SET TIME ZONE 'UTC';

WITH normalizados AS (
    SELECT
        id_evento,
        concat_ws(
            '|',
            id_evento,
            to_char(
                fecha_hora_utc AT TIME ZONE 'UTC',
                'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
            ),
            id_campus,
            id_establecimiento,
            id_producto,
            tipo_evento,
            duracion_ms,
            resultado
        ) AS evento
    FROM dat21_lab.eventos_sinteticos
)
SELECT
    COUNT(*) AS registros,
    encode(
        sha256(
            convert_to(
                string_agg(
                    evento,
                    E'\n' ORDER BY id_evento
                ),
                'UTF8'
            )
        ),
        'hex'
    ) AS hash_intermotor
FROM normalizados;