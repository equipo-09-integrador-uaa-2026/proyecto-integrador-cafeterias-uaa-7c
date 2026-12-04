-- Habilitar listado de pedidos por gestor, sin permisos de escritura.
-- Requiere el rol cafeterias_indicadores existente (FL-14).
-- Ejecutar como administrador en cafeterias_uaa_dev.
BEGIN;
GRANT SELECT (total) ON TABLE public.pedido TO cafeterias_indicadores;
COMMIT;
