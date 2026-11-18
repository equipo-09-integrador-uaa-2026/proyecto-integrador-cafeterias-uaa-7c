
-- PRUEBA 1: Rechazar un correo con formato incorrecto.
DO $$
BEGIN
    BEGIN
        INSERT INTO usuario (nombre, correo, password_hash)
        VALUES ('Usuario Prueba', 'correo_invalido', 'hash_ficticio');

        RAISE EXCEPTION 'FALLO: Se acepto el correo invalido';

    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'OK: PostgreSQL rechazo el correo invalido';
    END;
END;
$$;


-- PRUEBA 2: No permitir identificadores de campus duplicados.
DO $$
BEGIN
    BEGIN
        INSERT INTO campus (id_campus, nombre)
        VALUES (1, 'Campus Duplicado');

        RAISE EXCEPTION 'FALLO: Se acepto el campus duplicado';

    EXCEPTION
        WHEN unique_violation THEN
            RAISE NOTICE 'OK: PostgreSQL rechazo el campus duplicado';
    END;
END;
$$;


-- PRUEBA 3: Una cafeteria debe pertenecer a un campus existente.
DO $$
BEGIN
    BEGIN
        INSERT INTO cafeteria (id_campus, nombre)
        VALUES (999, 'Cafeteria de Prueba');

        RAISE EXCEPTION 'FALLO: Se acepto un campus inexistente';

    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'OK: PostgreSQL rechazo la clave foranea inexistente';
    END;
END;
$$;


-- PRUEBA 4: Impedir dos usuarios con el mismo correo.
DO $$
DECLARE
    correo_prueba TEXT :=
        'prueba-' || gen_random_uuid()::TEXT || '@ejemplo.com';
BEGIN
    BEGIN
        INSERT INTO usuario (nombre, correo, password_hash)
        VALUES ('Usuario Uno', correo_prueba, 'hash_ficticio');

        INSERT INTO usuario (nombre, correo, password_hash)
        VALUES ('Usuario Dos', UPPER(correo_prueba), 'hash_ficticio');

        RAISE EXCEPTION 'FALLO: Se acepto el correo duplicado';

    EXCEPTION
        WHEN unique_violation THEN
            RAISE NOTICE 'OK: PostgreSQL rechazo el correo duplicado';
    END;
END;
$$;
