-- DAT-21: Preparacion del entorno experimental.
-- Ejecutar exclusivamente en nodos con escritura.
-- No modifica esquemas de actividades anteriores.

CREATE SCHEMA dat21_lab;

CREATE TABLE dat21_lab.eventos_sinteticos (
    id_evento BIGINT PRIMARY KEY,
    fecha_hora_utc TIMESTAMPTZ NOT NULL,
    id_campus SMALLINT NOT NULL
        CHECK (id_campus IN (1, 2, 3)),
    id_establecimiento INTEGER NOT NULL,
    id_producto INTEGER NOT NULL,
    tipo_evento VARCHAR(50) NOT NULL
        CHECK (tipo_evento IN (
            'consulta_menu',
            'consulta_producto',
            'consulta_disponibilidad'
        )),
    duracion_ms INTEGER NOT NULL
        CHECK (duracion_ms BETWEEN 20 AND 3000),
    resultado VARCHAR(10) NOT NULL
        CHECK (resultado IN ('ok', 'error'))
);

SELECT current_database() AS base_datos,
       current_schema() AS esquema_actual,
       COUNT(*) AS registros
FROM dat21_lab.eventos_sinteticos;