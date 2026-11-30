-- ============================================================
-- DAT-32: Registro de fragmentos en el directorio
-- Issue #113
-- Ejecutar exclusivamente en N0.
-- ============================================================

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'cafeterias_n0' THEN
        RAISE EXCEPTION
            'Los metadatos deben registrarse en N0';
    END IF;
END;
$$;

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
VALUES
(
    'PEDIDO_1',
    'pedido',
    'HORIZONTAL',
    1,
    'N1',
    'cafeterias-dat11-n1',
    'cafeterias_n1',
    'public',
    5434,
    'id_campus = 1'
),
(
    'PEDIDO_2',
    'pedido',
    'HORIZONTAL',
    2,
    'N2',
    'cafeterias-dat11-n2',
    'cafeterias_n2',
    'public',
    5435,
    'id_campus = 2'
),
(
    'PEDIDO_3',
    'pedido',
    'HORIZONTAL',
    3,
    'N3',
    'cafeterias-dat11-n3',
    'cafeterias_n3',
    'public',
    5436,
    'id_campus = 3'
),
(
    'DETALLE_PEDIDO_1',
    'detalle_pedido',
    'HORIZONTAL_DERIVADA',
    1,
    'N1',
    'cafeterias-dat11-n1',
    'cafeterias_n1',
    'public',
    5434,
    'Pedido asociado con id_campus = 1'
),
(
    'DETALLE_PEDIDO_2',
    'detalle_pedido',
    'HORIZONTAL_DERIVADA',
    2,
    'N2',
    'cafeterias-dat11-n2',
    'cafeterias_n2',
    'public',
    5435,
    'Pedido asociado con id_campus = 2'
),
(
    'DETALLE_PEDIDO_3',
    'detalle_pedido',
    'HORIZONTAL_DERIVADA',
    3,
    'N3',
    'cafeterias-dat11-n3',
    'cafeterias_n3',
    'public',
    5436,
    'Pedido asociado con id_campus = 3'
);

COMMIT;