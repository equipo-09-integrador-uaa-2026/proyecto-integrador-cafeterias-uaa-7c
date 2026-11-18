
-- ============================================================
-- DAT-07: PRUEBAS DE calcular_total_pedido
-- Responsable: Vanessa Carolina Torres Rojas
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
    v_resultado NUMERIC(10,2);
    v_total_guardado NUMERIC(10,2);
    v_cantidad_detalles INTEGER;
BEGIN

    -- 1. Crear datos ficticios relacionados con Campus 1.
    INSERT INTO cafeteria (id_campus, nombre)
    VALUES (1, 'Cafeteria Prueba DAT07')
    RETURNING id_cafeteria INTO v_cafeteria;

    INSERT INTO establecimiento (id_cafeteria, nombre)
    VALUES (v_cafeteria, 'Establecimiento DAT07')
    RETURNING id_establecimiento INTO v_establecimiento;

    INSERT INTO usuario (nombre, correo, password_hash)
    VALUES (
        'Usuario Prueba DAT07',
        'dat07-' || gen_random_uuid()::TEXT || '@ejemplo.com',
        'hash_ficticio'
    )
    RETURNING id_usuario INTO v_usuario;

    INSERT INTO categoria (nombre)
    VALUES ('Categoria DAT07 ' || gen_random_uuid()::TEXT)
    RETURNING id_categoria INTO v_categoria;

    INSERT INTO producto (id_categoria, nombre)
    VALUES (v_categoria, 'Producto Prueba A')
    RETURNING id_producto INTO v_producto_1;

    INSERT INTO producto (id_categoria, nombre)
    VALUES (v_categoria, 'Producto Prueba B')
    RETURNING id_producto INTO v_producto_2;

    -- 2. Crear pedido con total almacenado ficticio.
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

    -- 3. Agregar dos productos al pedido.
    INSERT INTO detalle_pedido (
        id_pedido, id_producto, cantidad, precio_unitario
    )
    VALUES
        (v_pedido, v_producto_1, 2, 15.50),
        (v_pedido, v_producto_2, 3, 8.25);

    -- PRUEBA 1: Calcular total con varios productos.
    SELECT calcular_total_pedido(v_pedido)
    INTO v_resultado;

    IF v_resultado <> 55.75 THEN
        RAISE EXCEPTION
            'FALLO prueba 1: esperado 55.75, obtenido %',
            v_resultado;
    END IF;

    RAISE NOTICE 'OK PRUEBA 1: total calculado = %',
        v_resultado;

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
        0,
        'EFECTIVO'
    )
    RETURNING id_pedido INTO v_pedido_vacio;

    SELECT calcular_total_pedido(v_pedido_vacio)
    INTO v_resultado;

    IF v_resultado <> 0 THEN
        RAISE EXCEPTION
            'FALLO prueba 2: esperado 0, obtenido %',
            v_resultado;
    END IF;

    RAISE NOTICE 'OK PRUEBA 2: pedido sin productos = %',
        v_resultado;

    -- PRUEBA 3: Pedido inexistente.
    BEGIN
        PERFORM calcular_total_pedido(v_inexistente);

        RAISE EXCEPTION
            'FALLO prueba 3: se acepto un pedido inexistente';

    EXCEPTION
        WHEN no_data_found THEN
            RAISE NOTICE
                'OK PRUEBA 3: pedido inexistente rechazado';
    END;

    -- PRUEBA 4: Identificador NULL.
    BEGIN
        PERFORM calcular_total_pedido(NULL::UUID);

        RAISE EXCEPTION
            'FALLO prueba 4: se acepto un identificador NULL';

    EXCEPTION
        WHEN null_value_not_allowed THEN
            RAISE NOTICE
                'OK PRUEBA 4: identificador NULL rechazado';
    END;

    -- PRUEBA 5: La funcion no modifica pedido.total.
    SELECT total
    INTO v_total_guardado
    FROM pedido
    WHERE id_pedido = v_pedido;

    IF v_total_guardado <> 999.99 THEN
        RAISE EXCEPTION
            'FALLO prueba 5: pedido.total fue modificado';
    END IF;

    -- Verificar que tampoco cambio los detalles.
    SELECT COUNT(*)
    INTO v_cantidad_detalles
    FROM detalle_pedido
    WHERE id_pedido = v_pedido;

    IF v_cantidad_detalles <> 2 THEN
        RAISE EXCEPTION
            'FALLO prueba 5: se modificaron los detalles';
    END IF;

    RAISE NOTICE
        'OK PRUEBA 5: pedido.total y detalles sin cambios';

    RAISE NOTICE
        'DAT-07: TODAS LAS PRUEBAS SUPERADAS';
END;
$$;

-- Eliminar todos los datos ficticios de esta prueba.
ROLLBACK;
