
-- ============================================================
-- PY-23 | Permisos para cambios administrativos de estado
-- Ejecutar como administrador en cafeterias_uaa_dev.
-- No modifica datos ni tablas.
-- ============================================================

BEGIN;

-- Leer solamente los campos de pedido que necesita
-- el proceso de autorizacion y cambio de estado.
GRANT SELECT (
    id_pedido,
    id_establecimiento,
    estado
)
ON TABLE public.pedido
TO cafeterias_writer;

-- El gestor autorizado puede cambiar el estado,
-- pero no el total, usuario, campus ni otros campos.
GRANT UPDATE (estado)
ON TABLE public.pedido
TO cafeterias_writer;

-- Guardar cada transicion en el historial.
GRANT INSERT
ON TABLE public.historial_pedido
TO cafeterias_writer;

COMMIT;
