
-- ============================================================
-- DAT-06: PROCEDIMIENTO PARA ACTUALIZAR EL TOTAL DE UN PEDIDO
-- Proyecto: Cafeterias UAA
-- Responsable: Vanessa Carolina Torres Rojas
-- Motor: PostgreSQL 18
-- Dependencia: DAT-07 (calcular_total_pedido)
-- ============================================================

CREATE OR REPLACE PROCEDURE actualizar_total_pedido(
    p_id_pedido UUID
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_total NUMERIC(10, 2);
BEGIN
    -- 1. Obtener el total utilizando la funcion DAT-07.
    -- La funcion valida los identificadores NULL e inexistentes.
    v_total := calcular_total_pedido(p_id_pedido);

    -- 2. Actualizar el total almacenado del pedido.
    UPDATE pedido
    SET total = v_total
    WHERE id_pedido = p_id_pedido;
END;
$$;
