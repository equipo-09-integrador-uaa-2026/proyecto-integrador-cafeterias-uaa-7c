
-- ============================================================
-- DAT-11: Pedidos ficticios fragmentados por campus.
-- Ejecutar en N1, N2 y N3.
-- Variable requerida: campus_id.
-- ============================================================

BEGIN;

-- Crear un pedido por campus con identificador fijo.
INSERT INTO pedido (
    id_pedido,
    id_usuario,
    id_establecimiento,
    id_campus,
    estado,
    total,
    metodo_pago
)
VALUES (
    (
        '60000000-0000-4000-8000-' ||
        lpad(:'campus_id', 12, '0')
    )::uuid,
    '30000000-0000-4000-8000-000000000001',
    (
        '20000000-0000-4000-8000-' ||
        lpad(:'campus_id', 12, '0')
    )::uuid,
    :campus_id,
    'PENDIENTE',
    90.00,
    'EFECTIVO'
)
ON CONFLICT (id_pedido) DO NOTHING;

-- Fragmentacion derivada:
-- el detalle se guarda en el mismo nodo que su pedido.
INSERT INTO detalle_pedido (
    id_pedido,
    id_producto,
    cantidad,
    precio_unitario
)
VALUES (
    (
        '60000000-0000-4000-8000-' ||
        lpad(:'campus_id', 12, '0')
    )::uuid,
    '50000000-0000-4000-8000-000000000001',
    2,
    45.00
)
ON CONFLICT (id_pedido, id_producto) DO NOTHING;

COMMIT;

-- Comprobar pedido y detalle relacionados.
SELECT
    p.id_campus,
    p.id_pedido,
    p.estado,
    p.total,
    p.metodo_pago,
    d.cantidad,
    d.precio_unitario,
    d.cantidad * d.precio_unitario AS subtotal
FROM pedido p
JOIN detalle_pedido d
    ON d.id_pedido = p.id_pedido
ORDER BY p.id_pedido;
