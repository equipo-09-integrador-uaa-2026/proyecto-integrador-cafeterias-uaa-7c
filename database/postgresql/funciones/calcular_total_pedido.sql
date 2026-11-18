
-- ============================================================
-- DAT-07: FUNCION PARA CALCULAR EL TOTAL DE UN PEDIDO
-- Proyecto: Cafeterias UAA
-- Responsable: Vanessa Carolina Torres Rojas
-- Motor: PostgreSQL 18
-- ============================================================

CREATE OR REPLACE FUNCTION calcular_total_pedido(
    p_id_pedido UUID
)
RETURNS NUMERIC(10, 2)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_total NUMERIC(10, 2);
BEGIN
    -- Verificar que el identificador no sea NULL.
    IF p_id_pedido IS NULL THEN
        RAISE EXCEPTION
            'El identificador del pedido no puede ser NULL'
            USING ERRCODE = '22004';
    END IF;

    -- Verificar que el pedido exista.
    IF NOT EXISTS (
        SELECT 1
        FROM pedido
        WHERE id_pedido = p_id_pedido
    ) THEN
        RAISE EXCEPTION
            'No existe el pedido con ID %', p_id_pedido
            USING ERRCODE = 'P0002';
    END IF;

    -- Calcular el total de los productos.
    SELECT COALESCE(
        SUM(cantidad * precio_unitario),
        0
    )
    INTO v_total
    FROM detalle_pedido
    WHERE id_pedido = p_id_pedido;

    -- Devolver el resultado sin modificar registros.
    RETURN v_total;
END;
$$;
