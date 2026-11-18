
-- ============================================================
-- DAT-06: PRUEBAS DEL PROCEDIMIENTO actualizar_total_pedido
-- Proyecto: Cafeterias UAA
-- Responsable: Vanessa Carolina Torres Rojas
-- Motor: PostgreSQL 18
-- Dependencia: DAT-07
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
    v_pedido UUID;
    v_pedido_vacio UUID;
    v_inexistente UUID := gen_random_uuid();

    v_total NUMERIC(10,2);
    v_pedido_antes JSONB;
    v_pedido_despues JSONB;
    v_detalles_antes JSONB;
    v_detalles_despues JSONB;
BEGIN

    -- Crear datos ficticios relacionados con el campus 1.
    INSERT INTO cafeteria (id_campus, nombre)
    VALUES (1, 'Cafeteria Prueba DAT06')
    RETURNING id_cafeteria INTO v_cafeteria;

    INSERT INTO establecimiento (id_cafeteria, nombre)
    VALUES (v_cafeteria, 'Establecimiento DAT06')
    RETURNING id_establecimiento INTO v_establecimiento;

    INSERT INTO usuario (nombre, correo, password_hash)
    VALUES (
        'Usuario Prueba DAT06',
        'dat06-' || gen_random_uuid()::TEXT || '@ejemplo.com',
        'hash_ficticio'
    )
    RETURNING id_usuario INTO v_usuario;

    INSERT INTO categoria (nombre)
    VALUES ('Categoria DAT06 ' || gen_random_uuid()::TEXT)
    RETURNING id_categoria INTO v_categoria;

    INSERT INTO producto (id_categoria, nombre)
    VALUES (v_categoria, 'Producto Prueba A')
    RETURNING id_producto INTO v_producto_1;

    INSERT INTO producto (id_categoria, nombre)
    VALUES (v_categoria, 'Producto Prueba B')
    RETURNING id_producto INTO v_producto_2;

    -- Crear pedido con total inicial diferente al calculado.
    INSERT INTO pedido (
        id_usuario,
        id_establecimiento,
        id_campus,
        total,
        metodo_pago
    )
    VALUES (
        v_usuario,
        v_establecimiento,
        1,
        999.99,
        'EFECTIVO'
    )
    RETURNING id_pedido INTO v_pedido;

    INSERT INTO detalle_pedido (
        id_pedido, id_producto, cantidad, precio_unitario
    )
    VALUES
        (v_pedido, v_producto_1, 2, 15.50),
        (v_pedido, v_producto_2, 3, 8.25);

    -- Guardar los valores originales para la prueba 5.
    SELECT to_jsonb(p) - 'total'
    INTO v_pedido_antes
    FROM pedido p
    WHERE p.id_pedido = v_pedido;

    SELECT COALESCE(
        jsonb_agg(to_jsonb(d) ORDER BY d.id_producto),
        '[]'::jsonb
    )
    INTO v_detalles_antes
    FROM detalle_pedido d
    WHERE d.id_pedido = v_pedido;

    -- PRUEBA 1: Actualizar el total del pedido.
    CALL actualizar_total_pedido(v_pedido);

    SELECT total
    INTO v_total
    FROM pedido
    WHERE id_pedido = v_pedido;

    IF v_total IS DISTINCT FROM 55.75 THEN
        RAISE EXCEPTION
            'FALLO PRUEBA 1: esperado 55.75, obtenido %',
            v_total;
    END IF;

    RAISE NOTICE
        'OK PRUEBA 1: pedido.total actualizado a %',
        v_total;

    -- PRUEBA 2: Pedido existente sin productos.
    INSERT INTO pedido (
        id_usuario,
        id_establecimiento,
        id_campus,
        total,
        metodo_pago
    )
    VALUES (
        v_usuario,
        v_establecimiento,
        1,
        100.00,
        'EFECTIVO'
    )
    RETURNING id_pedido INTO v_pedido_vacio;

    CALL actualizar_total_pedido(v_pedido_vacio);

    SELECT total
    INTO v_total
    FROM pedido
    WHERE id_pedido = v_pedido_vacio;

    IF v_total IS DISTINCT FROM 0 THEN
        RAISE EXCEPTION
            'FALLO PRUEBA 2: esperado 0.00, obtenido %',
            v_total;
    END IF;

    RAISE NOTICE
        'OK PRUEBA 2: pedido sin productos actualizado a %',
        v_total;

    -- PRUEBA 3: Pedido inexistente.
    BEGIN
        CALL actualizar_total_pedido(v_inexistente);

        RAISE EXCEPTION
            'FALLO PRUEBA 3: se acepto un pedido inexistente';

    EXCEPTION
        WHEN SQLSTATE 'P0002' THEN
            RAISE NOTICE
                'OK PRUEBA 3: pedido inexistente rechazado';
    END;

    -- PRUEBA 4: Identificador NULL.
    BEGIN
        CALL actualizar_total_pedido(NULL::UUID);

        RAISE EXCEPTION
            'FALLO PRUEBA 4: se acepto un identificador NULL';

    EXCEPTION
        WHEN SQLSTATE '22004' THEN
            RAISE NOTICE
                'OK PRUEBA 4: identificador NULL rechazado';
    END;

    -- PRUEBA 5: Verificar que otros datos no cambiaron.
    SELECT to_jsonb(p) - 'total'
    INTO v_pedido_despues
    FROM pedido p
    WHERE p.id_pedido = v_pedido;

    SELECT COALESCE(
        jsonb_agg(to_jsonb(d) ORDER BY d.id_producto),
        '[]'::jsonb
    )
    INTO v_detalles_despues
    FROM detalle_pedido d
    WHERE d.id_pedido = v_pedido;

    IF v_pedido_antes IS DISTINCT FROM v_pedido_despues THEN
        RAISE EXCEPTION
            'FALLO PRUEBA 5: se modificaron otros campos del pedido';
    END IF;

    IF v_detalles_antes IS DISTINCT FROM v_detalles_despues THEN
        RAISE EXCEPTION
            'FALLO PRUEBA 5: se modificaron los detalles';
    END IF;

    RAISE NOTICE
        'OK PRUEBA 5: otros campos y detalles sin cambios';

    RAISE NOTICE
        'DAT-06: TODAS LAS PRUEBAS SUPERADAS';

END;
$$;

-- Revertir todos los registros ficticios utilizados.
ROLLBACK;
