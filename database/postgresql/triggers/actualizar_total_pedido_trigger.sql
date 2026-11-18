
-- ============================================================
-- DAT-08: TRIGGER PARA ACTUALIZAR EL TOTAL DE UN PEDIDO
-- Proyecto: Cafeterias UAA
-- Responsable: Vanessa Carolina Torres Rojas
-- Motor: PostgreSQL 18
--
-- Dependencias:
-- DAT-07: calcular_total_pedido(UUID)
-- DAT-06: actualizar_total_pedido(UUID)
-- ============================================================

-- 1. Crear la funcion que ejecutara el trigger.

CREATE OR REPLACE FUNCTION fn_trigger_actualizar_total_pedido()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN

    -- INSERT: se agrego un producto a un pedido.
    IF TG_OP = 'INSERT' THEN

        CALL actualizar_total_pedido(NEW.id_pedido);

        RETURN NEW;

    -- DELETE: se elimino un producto de un pedido.
    ELSIF TG_OP = 'DELETE' THEN

        CALL actualizar_total_pedido(OLD.id_pedido);

        RETURN OLD;

    -- UPDATE: se modifico un detalle.
    ELSIF TG_OP = 'UPDATE' THEN

        -- Si el detalle cambio de pedido,
        -- recalcular ambos pedidos.
        IF OLD.id_pedido IS DISTINCT FROM NEW.id_pedido THEN

            CALL actualizar_total_pedido(OLD.id_pedido);
            CALL actualizar_total_pedido(NEW.id_pedido);

        ELSE

            -- Si cambio cantidad, precio u otro campo,
            -- recalcular el pedido correspondiente.
            CALL actualizar_total_pedido(NEW.id_pedido);

        END IF;

        RETURN NEW;

    END IF;

    RETURN NULL;

END;
$$;


-- 2. Eliminar el trigger anterior si ya existia.
-- Esto permite volver a ejecutar el script.

DROP TRIGGER IF EXISTS
    trg_actualizar_total_pedido
ON detalle_pedido;


-- 3. Crear el trigger sobre detalle_pedido.

CREATE TRIGGER trg_actualizar_total_pedido
AFTER INSERT OR UPDATE OR DELETE
ON detalle_pedido
FOR EACH ROW
EXECUTE FUNCTION fn_trigger_actualizar_total_pedido();
