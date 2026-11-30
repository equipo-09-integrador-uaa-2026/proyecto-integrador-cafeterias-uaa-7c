-- ============================================================
-- DAT-32: Directorio de fragmentos PostgreSQL
-- Issue #113
-- Complemento de la implementacion del Issue #44
-- Ejecutar exclusivamente en N0 (cafeterias_n0).
-- ============================================================

BEGIN;

-- Verificar que la ejecucion corresponda al nodo central.
DO $$
BEGIN
    IF current_database() <> 'cafeterias_n0' THEN
        RAISE EXCEPTION
            'El directorio debe instalarse exclusivamente en N0';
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

    nodo VARCHAR(5) NOT NULL
        CHECK (nodo IN ('N1', 'N2', 'N3')),

    contenedor VARCHAR(100) NOT NULL,

    base_datos VARCHAR(100) NOT NULL,

    esquema VARCHAR(50) NOT NULL DEFAULT 'public',

    puerto_local INTEGER NOT NULL
        CHECK (puerto_local BETWEEN 1 AND 65535),

    criterio_fragmentacion TEXT NOT NULL,

    CONSTRAINT uq_fragmento_tabla_campus
        UNIQUE (tabla_logica, id_campus),

    CONSTRAINT chk_directorio_tipo
        CHECK (
            (tabla_logica = 'pedido'
                AND tipo_fragmentacion = 'HORIZONTAL')
            OR
            (tabla_logica = 'detalle_pedido'
                AND tipo_fragmentacion = 'HORIZONTAL_DERIVADA')
        )
);

COMMIT;