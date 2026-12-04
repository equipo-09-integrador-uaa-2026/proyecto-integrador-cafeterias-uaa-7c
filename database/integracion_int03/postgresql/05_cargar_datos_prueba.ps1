
# ============================================================
# INT-03 - Issue #204
# Carga controlada de datos sinteticos
# Modelo relacional distribuido
# ============================================================

$ErrorActionPreference = "Stop"

$datos = @(
    @{
        Campus = 1
        Nombre = "Campus Central"
        Producto = "Molletes INT03"
        Cantidad = 2
        Precio = "35.50"
    },
    @{
        Campus = 2
        Nombre = "Posta Zootecnica"
        Producto = "Torta INT03"
        Cantidad = 3
        Precio = "50.00"
    },
    @{
        Campus = 3
        Nombre = "Campus Sur"
        Producto = "Ensalada INT03"
        Cantidad = 4
        Precio = "45.00"
    }
)

# Cargar referencias identicas en todos los nodos.
# Los identificadores son fijos y exclusivamente sinteticos.

foreach ($n in 0..3) {

    $contenedor = "cafeterias-dat11-n$n"
    $base = "cafeterias_int_n$n"

    Write-Host "`n===== REFERENCIAS N$n =====" `
        -ForegroundColor Cyan

    foreach ($dato in $datos) {

        $c = $dato.Campus

        $idCafeteria = "20400001-0000-4000-8000-00000000000$c"
        $idEstablecimiento = "20400002-0000-4000-8000-00000000000$c"
        $idCategoria = "20400003-0000-4000-8000-00000000000$c"
        $idProducto = "20400004-0000-4000-8000-00000000000$c"
        $idUsuario = "20400005-0000-4000-8000-00000000000$c"

        $nombreCampus = $dato.Nombre
        $producto = $dato.Producto
        $precio = $dato.Precio

        $sql = @"
BEGIN;

INSERT INTO public.cafeteria (
    id_cafeteria, id_campus, nombre
)
VALUES (
    '$idCafeteria', $c, 'Cafeteria INT03 - $nombreCampus'
)
ON CONFLICT (id_cafeteria) DO NOTHING;

INSERT INTO public.establecimiento (
    id_establecimiento, id_cafeteria, nombre, activo
)
VALUES (
    '$idEstablecimiento',
    '$idCafeteria',
    'Establecimiento INT03 - $nombreCampus',
    TRUE
)
ON CONFLICT (id_establecimiento) DO NOTHING;

INSERT INTO public.categoria (
    id_categoria, nombre
)
VALUES (
    '$idCategoria', 'Categoria INT03 - $c'
)
ON CONFLICT (id_categoria) DO NOTHING;

INSERT INTO public.producto (
    id_producto, id_categoria, nombre
)
VALUES (
    '$idProducto', '$idCategoria', '$producto'
)
ON CONFLICT (id_producto) DO NOTHING;

INSERT INTO public.menu (
    id_establecimiento,
    id_producto,
    precio,
    disponible
)
VALUES (
    '$idEstablecimiento',
    '$idProducto',
    $precio,
    TRUE
)
ON CONFLICT (id_establecimiento, id_producto)
DO NOTHING;

INSERT INTO public.usuario (
    id_usuario,
    nombre,
    correo,
    password_hash,
    id_campus_origen
)
VALUES (
    '$idUsuario',
    'Usuario sintetico INT03 - $c',
    'int03.campus$c@example.invalid',
    'NO_VALID_LOGIN_INT03',
    $c
)
ON CONFLICT (id_usuario) DO NOTHING;

COMMIT;
"@

        docker exec $contenedor psql `
            -U dat11 `
            -d $base `
            -v ON_ERROR_STOP=1 `
            -c $sql

        if ($LASTEXITCODE -ne 0) {
            throw "Error al cargar referencias en N$n"
        }
    }

    Write-Host "Referencias N$n cargadas correctamente" `
        -ForegroundColor Green
}

# Cargar un pedido exclusivamente en su nodo correspondiente.

foreach ($dato in $datos) {

    $n = $dato.Campus

    $contenedor = "cafeterias-dat11-n$n"
    $base = "cafeterias_int_n$n"

    $idEstablecimiento = "20400002-0000-4000-8000-00000000000$n"
    $idProducto = "20400004-0000-4000-8000-00000000000$n"
    $idUsuario = "20400005-0000-4000-8000-00000000000$n"
    $idPedido = "20400006-0000-4000-8000-00000000000$n"

    $cantidad = $dato.Cantidad
    $precio = $dato.Precio

    Write-Host "`n===== PEDIDO N$n =====" `
        -ForegroundColor Cyan

    $sql = @"
BEGIN;

INSERT INTO public.pedido (
    id_pedido,
    id_usuario,
    id_establecimiento,
    id_campus,
    estado,
    total,
    metodo_pago
)
VALUES (
    '$idPedido',
    '$idUsuario',
    '$idEstablecimiento',
    $n,
    'PENDIENTE',
    0,
    'EFECTIVO'
)
ON CONFLICT (id_pedido) DO NOTHING;

INSERT INTO public.detalle_pedido (
    id_pedido,
    id_producto,
    cantidad,
    precio_unitario,
    comentario
)
VALUES (
    '$idPedido',
    '$idProducto',
    $cantidad,
    $precio,
    'Prueba sintetica INT03'
)
ON CONFLICT (id_pedido, id_producto)
DO NOTHING;

COMMIT;

SELECT id_pedido,
       id_campus,
       total,
       public.calcular_total_pedido(id_pedido)
           AS total_calculado
FROM public.pedido
WHERE id_pedido = '$idPedido';
"@

    docker exec $contenedor psql `
        -U dat11 `
        -d $base `
        -v ON_ERROR_STOP=1 `
        -c $sql

    if ($LASTEXITCODE -ne 0) {
        throw "Error al cargar pedido en N$n"
    }

    Write-Host "Pedido N$n cargado correctamente" `
        -ForegroundColor Green
}

Write-Host "`nCARGA SINTETICA INT-03 COMPLETADA" `
    -ForegroundColor Green
