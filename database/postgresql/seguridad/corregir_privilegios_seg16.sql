
-- SEG-16 / Issue #181.
-- Correccion de privilegios excesivos de la cuenta de catalogo.
-- Ejecutar exclusivamente como administrador de cafeterias_uaa_dev.
-- No modifica datos, contrasenas ni otras cuentas tecnicas.

\set ON_ERROR_STOP on

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'cafeterias_uaa_dev' THEN
        RAISE EXCEPTION 'Base de datos incorrecta';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_roles
        WHERE rolname = 'cafeterias_api'
    ) THEN
        RAISE EXCEPTION 'No existe cafeterias_api';
    END IF;
END
$$;

-- Retirar exclusivamente los permisos innecesarios observados.

REVOKE SELECT ON TABLE
    public.cargo_pendiente,
    public.detalle_pedido,
    public.historial_pedido,
    public.historial_roles,
    public.movimiento_cargo,
    public.pago,
    public.pedido,
    public.rol,
    public.usuario,
    public.usuario_establecimiento,
    public.usuario_rol
FROM cafeterias_api;

-- Conservar los permisos necesarios para el catalogo.

GRANT SELECT ON TABLE
    public.campus,
    public.cafeteria,
    public.establecimiento,
    public.categoria,
    public.producto,
    public.menu
TO cafeterias_api;

-- Verificar la correccion antes de confirmar la transaccion.

DO $$
DECLARE
    tabla text;
BEGIN
    FOREACH tabla IN ARRAY ARRAY[
        'campus',
        'cafeteria',
        'establecimiento',
        'categoria',
        'producto',
        'menu'
    ]
    LOOP
        IF NOT has_table_privilege(
            'cafeterias_api',
            'public.' || tabla,
            'SELECT'
        ) THEN
            RAISE EXCEPTION
                'Falta permiso necesario sobre %', tabla;
        END IF;
    END LOOP;

    FOREACH tabla IN ARRAY ARRAY[
        'cargo_pendiente',
        'detalle_pedido',
        'historial_pedido',
        'historial_roles',
        'movimiento_cargo',
        'pago',
        'pedido',
        'rol',
        'usuario',
        'usuario_establecimiento',
        'usuario_rol'
    ]
    LOOP
        IF has_any_column_privilege(
            'cafeterias_api',
            'public.' || tabla,
            'SELECT'
        ) THEN
            RAISE EXCEPTION
                'Persiste acceso innecesario sobre %', tabla;
        END IF;
    END LOOP;

    IF has_column_privilege(
        'cafeterias_api',
        'public.usuario',
        'password_hash',
        'SELECT'
    ) THEN
        RAISE EXCEPTION
            'Persiste acceso a hashes de contrasenas';
    END IF;

    IF NOT has_column_privilege(
        'cafeterias_auth',
        'public.usuario',
        'password_hash',
        'SELECT'
    ) THEN
        RAISE EXCEPTION
            'La cuenta de autenticacion perdio su permiso';
    END IF;

    RAISE NOTICE
        'SEG16: seis tablas permitidas y once restringidas';
END
$$;

COMMIT;
