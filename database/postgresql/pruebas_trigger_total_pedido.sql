
-- ============================================================
-- DAT-08: PRUEBAS DEL TRIGGER DE TOTAL DE PEDIDO
-- Proyecto: Cafeterias UAA
-- Responsable: Vanessa Carolina Torres Rojas
-- Motor: PostgreSQL 18
-- Dependencias: DAT-07 y DAT-06
-- ============================================================

BEGIN;

DO $$
DECLARE
    v_cafeteria UUID;
    v_establecimiento UUID;
    v_usuario UUID;
    v_categoria UUID;
    v_producto_1 UUID;
    v_producto_2 UUID;
    v_pedido_1 UUID;
    v_pedido_2 UUID;
    v_total NUMERIC(10,2);
    v_otro_total NUMERIC(10,2);
    v_pedido_antes JSONB;
    v_pedido_despues JSONB;
BEGIN
    -- Crear datos ficticios.
    INSERT INTO cafeteria (id_campus, nombre)
    VALUES (1, 'Cafeteria Prueba DAT08')
    RETURNING id_cafeteria INTO v_cafeteria;

    INSERT INTO establecimiento (id_cafeteria, nombre)
    VALUES (v_cafeteria, 'Establecimiento DAT08')
    RETURNING id_establecimiento INTO v_establecimiento;

    INSERT INTO usuario (nombre, correo, password_hash)
    VALUES (
        'Usuario Prueba DAT08',
        'dat08-' || gen_random_uuid()::TEXT || '@ejemplo.com',
        'hash_ficticio'
    )
    RETURNING id_usuario INTO v_usuario;

    INSERT INTO categoria (nombre)
    VALUES ('Categoria DAT08 ' || gen_random_uuid()::TEXT)
    RETURNING id_categoria INTO v_categoria;

    INSERT INTO producto (id_categoria, nombre)
    VALUES (v_categoria, 'Producto DAT08 A')
    RETURNING id_producto INTO v_producto_1;

    INSERT INTO producto (id_categoria, nombre)
    VALUES (v_categoria, 'Producto DAT08 B')
    RETURNING id_producto INTO v_producto_2;

    INSERT INTO pedido (
        id_usuario, id_establecimiento, id_campus,
        total, metodo_pago
    )
    VALUES (
        v_usuario, v_establecimiento, 1, 0, 'EFECTIVO'
    )
    RETURNING id_pedido INTO v_pedido_1;

    INSERT INTO pedido (
        id_usuario, id_establecimiento, id_campus,
        total, metodo_pago
    )
    VALUES (
        v_usuario, v_establecimiento, 1, 0, 'EFECTIVO'
    )
    RETURNING id_pedido INTO v_pedido_2;

    -- Guardar otros campos del pedido para compararlos.
    SELECT to_jsonb(p) - 'total'
    INTO v_pedido_antes
    FROM pedido p
    WHERE id_pedido = v_pedido_1;

    -- PRUEBA 1: INSERT de un producto.
    INSERT INTO detalle_pedido (
        id_pedido, id_producto, cantidad, precio_unitario
    )
    VALUES (v_pedido_1, v_producto_1, 2, 15.50);

    SELECT total INTO v_total
    FROM pedido WHERE id_pedido = v_pedido_1;

    IF v_total IS DISTINCT FROM 31.00 THEN
        RAISE EXCEPTION 'FALLO PRUEBA 1: total %', v_total;
    END IF;

    RAISE NOTICE 'OK PRUEBA 1: INSERT = %', v_total;

    -- PRUEBA 2: INSERT de otro producto.
    INSERT INTO detalle_pedido (
        id_pedido, id_producto, cantidad, precio_unitario
    )
    VALUES (v_pedido_1, v_producto_2, 3, 8.25);

    SELECT total INTO v_total
    FROM pedido WHERE id_pedido = v_pedido_1;

    IF v_total IS DISTINCT FROM 55.75 THEN
        RAISE EXCEPTION 'FALLO PRUEBA 2: total %', v_total;
    END IF;

    RAISE NOTICE 'OK PRUEBA 2: varios productos = %', v_total;

    -- PRUEBA 3: UPDATE de cantidad.
    UPDATE detalle_pedido
    SET cantidad = 4
    WHERE id_pedido = v_pedido_1
      AND id_producto = v_producto_1;

    SELECT total INTO v_total
    FROM pedido WHERE id_pedido = v_pedido_1;

    IF v_total IS DISTINCT FROM 86.75 THEN
        RAISE EXCEPTION 'FALLO PRUEBA 3: total %', v_total;
    END IF;

    RAISE NOTICE 'OK PRUEBA 3: UPDATE cantidad = %',
        v_total;

    -- PRUEBA 4: UPDATE de precio unitario.
    UPDATE detalle_pedido
    SET precio_unitario = 10.00
    WHERE id_pedido = v_pedido_1
      AND id_producto = v_producto_2;

    SELECT total INTO v_total
    FROM pedido WHERE id_pedido = v_pedido_1;

    IF v_total IS DISTINCT FROM 92.00 THEN
        RAISE EXCEPTION 'FALLO PRUEBA 4: total %', v_total;
    END IF;

    RAISE NOTICE 'OK PRUEBA 4: UPDATE precio = %', v_total;

    -- PRUEBA 5: DELETE de un producto.
    DELETE FROM detalle_pedido
    WHERE id_pedido = v_pedido_1
      AND id_producto = v_producto_1;

    SELECT total INTO v_total
    FROM pedido WHERE id_pedido = v_pedido_1;

    IF v_total IS DISTINCT FROM 30.00 THEN
        RAISE EXCEPTION 'FALLO PRUEBA 5: total %', v_total;
    END IF;

    RAISE NOTICE 'OK PRUEBA 5: DELETE = %', v_total;

    -- PRUEBA 6: Mover un detalle a otro pedido.
    UPDATE detalle_pedido
    SET id_pedido = v_pedido_2
    WHERE id_pedido = v_pedido_1
      AND id_producto = v_producto_2;

    SELECT total INTO v_total
    FROM pedido WHERE id_pedido = v_pedido_1;

    SELECT total INTO v_otro_total
    FROM pedido WHERE id_pedido = v_pedido_2;

    IF v_total IS DISTINCT FROM 0
       OR v_otro_total IS DISTINCT FROM 30.00 THEN
        RAISE EXCEPTION
            'FALLO PRUEBA 6: origen %, destino %',
            v_total, v_otro_total;
    END IF;

    RAISE NOTICE
        'OK PRUEBA 6: origen = %, destino = %',
        v_total, v_otro_total;

    -- PRUEBA 7: UPDATE en el segundo pedido.
    UPDATE detalle_pedido
    SET cantidad = 2
    WHERE id_pedido = v_pedido_2
      AND id_producto = v_producto_2;

    SELECT total INTO v_total
    FROM pedido WHERE id_pedido = v_pedido_2;

    IF v_total IS DISTINCT FROM 20.00 THEN
        RAISE EXCEPTION 'FALLO PRUEBA 7: total %', v_total;
    END IF;

    RAISE NOTICE 'OK PRUEBA 7: segundo pedido = %',
        v_total;

    -- PRUEBA 8: DELETE del ultimo producto.
    DELETE FROM detalle_pedido
    WHERE id_pedido = v_pedido_2
      AND id_producto = v_producto_2;

    SELECT total INTO v_total
    FROM pedido WHERE id_pedido = v_pedido_2;

    IF v_total IS DISTINCT FROM 0 THEN
        RAISE EXCEPTION 'FALLO PRUEBA 8: total %', v_total;
    END IF;

    RAISE NOTICE 'OK PRUEBA 8: pedido vacio = %',
        v_total;

    -- PRUEBA 9: Otros campos sin modificaciones.
    SELECT to_jsonb(p) - 'total'
    INTO v_pedido_despues
    FROM pedido p
    WHERE id_pedido = v_pedido_1;

    IF v_pedido_antes IS DISTINCT FROM v_pedido_despues THEN
        RAISE EXCEPTION
            'FALLO PRUEBA 9: otros campos modificados';
    END IF;

    RAISE NOTICE
        'OK PRUEBA 9: otros campos sin modificaciones';

    RAISE NOTICE
        'DAT-08: TODAS LAS PRUEBAS SUPERADAS';
END;
$$;

-- Deshacer datos y modificaciones ficticias.
ROLLBACK;
