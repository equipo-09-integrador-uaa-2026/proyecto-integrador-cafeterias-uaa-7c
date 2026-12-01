-- DAT-31, Issue #128. Ejecutar en N1, N2 o N3 con -v campus=N.
\set ON_ERROR_STOP on
BEGIN READ ONLY;
SELECT count(*) AS pedidos, coalesce(sum(total),0) AS importe FROM public.pedido;
SELECT count(*) AS detalles, coalesce(sum(cantidad),0) AS unidades,
       coalesce(sum(cantidad*precio_unitario),0) AS subtotal FROM public.detalle_pedido;
SELECT count(*) AS detalles_huerfanos FROM public.detalle_pedido d
LEFT JOIN public.pedido p ON p.id_pedido=d.id_pedido WHERE p.id_pedido IS NULL;
SELECT count(*) AS pedidos_fuera_fragmento FROM public.pedido WHERE id_campus IS DISTINCT FROM :campus;
COMMIT;
