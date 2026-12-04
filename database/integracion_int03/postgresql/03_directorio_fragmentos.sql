
-- ============================================================
-- INT-03 - Issue #204
-- Directorio operativo de fragmentos
-- Basado en DAT-32
-- ============================================================

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'cafeterias_int_n0' THEN
        RAISE EXCEPTION
            'Ejecutar exclusivamente en cafeterias_int_n0';
    END IF;
END;
$$;

CREATE TABLE IF NOT EXISTS public.directorio_fragmentos (

    nombre_fragmento VARCHAR(50) PRIMARY KEY,

    tabla_logica VARCHAR(50) NOT NULL
        CHECK (tabla_logica IN (
            'pedido',
            'detalle_pedido'
        )),

    tipo_fragmentacion VARCHAR(30) NOT NULL
        CHECK (tipo_fragmentacion IN (
            'HORIZONTAL',
            'HORIZONTAL_DERIVADA'
        )),

    id_campus SMALLINT NOT NULL
        REFERENCES public.campus(id_campus),

    nodo VARCHAR(5) NOT NULL,

    contenedor VARCHAR(100) NOT NULL,

    base_datos VARCHAR(100) NOT NULL,

    esquema VARCHAR(50) NOT NULL DEFAULT 'public',

    puerto_local INTEGER NOT NULL
        CHECK (puerto_local BETWEEN 1 AND 65535),

    criterio_fragmentacion TEXT NOT NULL,

    UNIQUE (tabla_logica, id_campus),

    CHECK (id_campus BETWEEN 1 AND 3),

    CHECK (nodo = 'N' || id_campus::text),

    CHECK (
        (tabla_logica = 'pedido'
         AND tipo_fragmentacion = 'HORIZONTAL')
        OR
        (tabla_logica = 'detalle_pedido'
         AND tipo_fragmentacion = 'HORIZONTAL_DERIVADA')
    )
);

INSERT INTO public.directorio_fragmentos (
    nombre_fragmento,
    tabla_logica,
    tipo_fragmentacion,
    id_campus,
    nodo,
    contenedor,
    base_datos,
    esquema,
    puerto_local,
    criterio_fragmentacion
)
SELECT
    upper(t.tabla) || '_' || c.id,
    t.tabla,
    t.tipo,
    c.id,
    'N' || c.id,
    'cafeterias-dat11-n' || c.id,
    'cafeterias_int_n' || c.id,
    'public',
    5433 + c.id,
    CASE
        WHEN t.tabla = 'pedido'
        THEN 'id_campus = ' || c.id
        ELSE 'Pedido asociado con id_campus = ' || c.id
    END
FROM generate_series(1, 3) AS c(id)
CROSS JOIN (
    VALUES
        ('pedido', 'HORIZONTAL'),
        ('detalle_pedido', 'HORIZONTAL_DERIVADA')
) AS t(tabla, tipo)
ON CONFLICT (nombre_fragmento) DO NOTHING;

COMMIT;

SELECT *
FROM public.directorio_fragmentos
ORDER BY tabla_logica, id_campus;
