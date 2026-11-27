-- Issue #80 | Cafeterías UAA | PostgreSQL 18
-- Ejecutar completo, después de instalar DAT-07, DAT-06 y DAT-08.
-- Datos ficticios; ninguna modificación se confirma.
BEGIN;
SET LOCAL search_path TO public;
DO $$
DECLARE
    c1 uuid; c2 uuid; e1 uuid; cat uuid; p1 uuid; p2 uuid;
    u uuid[] := ARRAY[gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),gen_random_uuid()];
    ped uuid; f uuid; fg uuid; q uuid; i integer;
    suf text := gen_random_uuid()::text;
BEGIN
    INSERT INTO cafeteria(id_campus,nombre) VALUES (1,'Prueba 80 A') RETURNING id_cafeteria INTO c1;
    INSERT INTO cafeteria(id_campus,nombre) VALUES (3,'Prueba 80 B') RETURNING id_cafeteria INTO c2;
    INSERT INTO establecimiento(id_cafeteria,nombre) VALUES(c1,'Prueba 80') RETURNING id_establecimiento INTO e1;
    INSERT INTO categoria(nombre) VALUES('Prueba 80 '||suf) RETURNING id_categoria INTO cat;
    INSERT INTO producto(id_categoria,nombre) VALUES(cat,'Producto A') RETURNING id_producto INTO p1;
    INSERT INTO producto(id_categoria,nombre) VALUES(cat,'Producto B') RETURNING id_producto INTO p2;
    INSERT INTO menu(id_establecimiento,id_producto,precio) VALUES(e1,p1,25);
    FOR i IN 1..4 LOOP
        INSERT INTO usuario(id_usuario,nombre,correo,password_hash) VALUES(u[i],'Prueba '||i,'p80-'||suf||'-'||i||'@example.com','hash-ficticio');
        INSERT INTO usuario_rol(id_usuario,id_rol) VALUES(u[i],2);
    END LOOP;
    FOR i IN 1..3 LOOP
        INSERT INTO usuario_establecimiento(id_usuario,id_establecimiento) VALUES(u[i],e1);
    END LOOP;
    BEGIN
        INSERT INTO usuario_establecimiento(id_usuario,id_establecimiento) VALUES(u[4],e1);
        RAISE EXCEPTION 'FALLO P01: cuarta asignación aceptada';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE '%máximo de 3%' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'P01 OK: tres administradores; cuarto rechazado';
    INSERT INTO pedido(id_usuario,id_establecimiento,id_campus,total,metodo_pago) VALUES(u[1],e1,1,0,'EFECTIVO') RETURNING id_pedido INTO ped;
    BEGIN
        INSERT INTO pedido(id_usuario,id_establecimiento,id_campus,total,metodo_pago) VALUES(u[1],e1,3,0,'EFECTIVO');
        RAISE EXCEPTION 'FALLO P02: campus incorrecto aceptado';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE '%campus del pedido%' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'P02 OK: campus correcto aceptado e incorrecto rechazado';
    INSERT INTO detalle_pedido(id_pedido,id_producto,cantidad,precio_unitario,comentario) VALUES(ped,p1,2,25,'Sin cebolla');
    BEGIN
        INSERT INTO detalle_pedido(id_pedido,id_producto,cantidad,precio_unitario) VALUES(ped,p2,1,25);
        RAISE EXCEPTION 'FALLO P03: producto ajeno aceptado';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE '%no pertenece al menú%' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'P03 OK: producto ajeno al menú rechazado';
    IF (SELECT comentario FROM detalle_pedido WHERE id_pedido=ped AND id_producto=p1) IS DISTINCT FROM 'Sin cebolla' THEN RAISE EXCEPTION 'FALLO P04'; END IF;
    UPDATE detalle_pedido SET comentario=NULL WHERE id_pedido=ped AND id_producto=p1;
    IF NOT EXISTS(SELECT 1 FROM detalle_pedido WHERE id_pedido=ped AND id_producto=p1 AND comentario IS NULL) THEN RAISE EXCEPTION 'FALLO P04: NULL'; END IF;
    RAISE NOTICE 'P04 OK: comentario de texto y NULL';
    IF (SELECT total FROM pedido WHERE id_pedido=ped) IS DISTINCT FROM 50 OR calcular_total_pedido(ped) IS DISTINCT FROM 50 THEN RAISE EXCEPTION 'FALLO P05: INSERT'; END IF;
    UPDATE detalle_pedido SET cantidad=3 WHERE id_pedido=ped AND id_producto=p1;
    IF (SELECT total FROM pedido WHERE id_pedido=ped) IS DISTINCT FROM 75 THEN RAISE EXCEPTION 'FALLO P05: UPDATE'; END IF;
    DELETE FROM detalle_pedido WHERE id_pedido=ped AND id_producto=p1;
    IF (SELECT total FROM pedido WHERE id_pedido=ped) IS DISTINCT FROM 0 THEN RAISE EXCEPTION 'FALLO P05: DELETE'; END IF;
    INSERT INTO detalle_pedido(id_pedido,id_producto,cantidad,precio_unitario) VALUES(ped,p1,2,25);
    RAISE NOTICE 'P05 OK: totales 50, 75 y 0 con INSERT, UPDATE y DELETE';
    UPDATE pedido SET estado='NO_RECOGIDO' WHERE id_pedido=ped;
    BEGIN
        INSERT INTO cargo_pendiente(id_pedido,id_usuario,monto) VALUES(ped,u[2],50);
        RAISE EXCEPTION 'FALLO P06: usuario ajeno aceptado';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE '%usuario del cargo%' THEN RAISE; END IF;
    END;
    INSERT INTO cargo_pendiente(id_pedido,id_usuario,monto) VALUES(ped,u[1],50);
    RAISE NOTICE 'P06 OK: cargo del propietario aceptado; ajeno rechazado';
    BEGIN
        UPDATE pedido SET id_usuario=u[2] WHERE id_pedido=ped;
        RAISE EXCEPTION 'FALLO P07: cambio de propietario aceptado';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE '%No se permite modificar el usuario%' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'P07 OK: cambio de propietario rechazado';
    SELECT id_foro INTO STRICT f FROM foro WHERE id_establecimiento=e1;
    SELECT id_foro INTO STRICT fg FROM foro WHERE id_establecimiento IS NULL;
    RAISE NOTICE 'P08 OK: foro general y foro automático del establecimiento';
    INSERT INTO pregunta(id_foro,id_usuario,id_campus,contenido) VALUES(fg,u[1],1,'Pregunta general') RETURNING id_pregunta INTO q;
    INSERT INTO respuesta(id_pregunta,id_usuario,contenido) VALUES(q,u[2],'Respuesta de prueba');
    INSERT INTO pregunta(id_foro,id_usuario,contenido) VALUES(f,u[1],'Pregunta particular');
    BEGIN
        INSERT INTO pregunta(id_foro,id_usuario,id_campus,contenido) VALUES(f,u[1],1,'Pregunta incorrecta');
        RAISE EXCEPTION 'FALLO P09: campus en foro particular aceptado';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE 'Solo las preguntas del foro general%' THEN RAISE; END IF;
    END;
    BEGIN
        DELETE FROM foro WHERE id_foro=f;
        RAISE EXCEPTION 'FALLO P09: foro eliminado';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE 'No se permite eliminar ni truncar%' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'P09 OK: preguntas, respuesta y protección del foro';
    BEGIN
        UPDATE cafeteria SET id_campus=3 WHERE id_cafeteria=c1;
        RAISE EXCEPTION 'FALLO P10: campus cambiado';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'No se permite cambiar el campus%' THEN RAISE; END IF;
    END;
    BEGIN
        UPDATE establecimiento SET id_cafeteria=c2 WHERE id_establecimiento=e1;
        RAISE EXCEPTION 'FALLO P10: cafetería cambiada';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'No se permite cambiar la cafetería%' THEN RAISE; END IF;
    END;
    RAISE NOTICE 'P10 OK: cambios de ubicación rechazados';
    RAISE NOTICE 'RESULTADO: 10 de 10 grupos de pruebas superados';
END;
$$;
ROLLBACK;
