
-- ============================================================
-- PY-23 | Permisos minimos para el modulo de pedidos
-- Proyecto: Cafeterias UAA
-- Entorno: PostgreSQL local de desarrollo
--
-- Ejecutar como administrador sobre cafeterias_uaa_dev.
-- No modifica las tablas ni los datos existentes.
-- No contiene contrasenas.
-- ============================================================

BEGIN;

-- 1. Crear la cuenta de servicio si todavia no existe.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_roles
        WHERE rolname = 'cafeterias_pedidos'
    ) THEN
        CREATE ROLE cafeterias_pedidos LOGIN;
    END IF;
END;
$$;

-- 2. Permitir conexion y uso del esquema.
GRANT CONNECT ON DATABASE cafeterias_uaa_dev
    TO cafeterias_pedidos;

GRANT USAGE ON SCHEMA public
    TO cafeterias_pedidos;

-- 3. Consultas necesarias para validar el pedido,
--    obtener precios y consultar pedidos propios.
GRANT SELECT ON TABLE
    public.establecimiento,
    public.cafeteria,
    public.menu,
    public.pedido,
    public.detalle_pedido,
    public.historial_pedido
TO cafeterias_pedidos;

-- 4. Registrar encabezado, detalles e historial.
GRANT INSERT ON TABLE
    public.pedido,
    public.detalle_pedido,
    public.historial_pedido
TO cafeterias_pedidos;

-- 5. El trigger necesita actualizar el total del pedido.
--    No se concede UPDATE de estado ni de otras columnas.
GRANT UPDATE (total)
ON TABLE public.pedido
TO cafeterias_pedidos;

-- 6. Permitir ejecutar las rutinas del calculo.
GRANT EXECUTE ON FUNCTION
    public.calcular_total_pedido(UUID)
TO cafeterias_pedidos;

GRANT EXECUTE ON PROCEDURE
    public.actualizar_total_pedido(UUID)
TO cafeterias_pedidos;

GRANT EXECUTE ON FUNCTION
    public.fn_trigger_actualizar_total_pedido()
TO cafeterias_pedidos;

COMMIT;
