
-- ============================================================
-- DAT-11: Verificacion local de fragmentos PostgreSQL.
-- Ejecutar individualmente en N1, N2 y N3.
-- Variable requerida: campus_id.
-- No modifica datos.
-- ============================================================

\echo '1. Verificando restriccion de campus'

SELECT
    conname AS restriccion,
    pg_get_constraintdef(oid) AS definicion
FROM pg_constraint
WHERE conrelid = 'pedido'::regclass
  AND conname = 'chk_pedido_campus_fragmento';

\echo '2. Verificando ubicacion de los pedidos'

SELECT
    current_database() AS nodo,
    id_campus,
    COUNT(*) AS pedidos,
    SUM(total) AS importe
FROM pedido
GROUP BY id_campus
ORDER BY id_campus;

\echo '3. Buscando pedidos de campus incorrectos'

SELECT
    COUNT(*) AS pedidos_fuera_de_fragmento
FROM pedido
WHERE id_campus <> :campus_id;

\echo '4. Verificando detalles y totales'

SELECT
    p.id_campus,
    p.id_pedido,
    COUNT(d.id_producto) AS lineas_detalle,
    p.total,
    COALESCE(
        SUM(d.cantidad * d.precio_unitario),
        0
    ) AS total_detalles,
    p.total = COALESCE(
        SUM(d.cantidad * d.precio_unitario),
        0
    ) AS total_correcto
FROM pedido p
LEFT JOIN detalle_pedido d
    ON d.id_pedido = p.id_pedido
GROUP BY p.id_campus, p.id_pedido, p.total
ORDER BY p.id_pedido;

\echo '5. Buscando detalles sin pedido'

SELECT
    COUNT(*) AS detalles_huerfanos
FROM detalle_pedido d
LEFT JOIN pedido p
    ON p.id_pedido = d.id_pedido
WHERE p.id_pedido IS NULL;
