
# ============================================================
# INT-03 - Issue #204
# Pruebas de autorizacion y minimo privilegio
# Complemento de DAT-24
# ============================================================

$ErrorActionPreference = "Continue"

$script:correctas = 0
$script:total = 0

function Probar-Autorizacion {

    param(
        [int]$Nodo,
        [string]$Nombre,
        [string]$Rol,
        [string]$Consulta,
        [bool]$Permitida
    )

    $script:total++

    $contenedor = "cafeterias-dat11-n$Nodo"
    $base = "cafeterias_int_n$Nodo"

    Write-Host "`n===== P$($script:total): $Nombre =====" `
        -ForegroundColor Cyan

    Write-Host "Nodo: N$Nodo"
    Write-Host "Rol: $Rol"
    Write-Host "Operacion permitida esperada: $Permitida"

    $sql = @"
BEGIN;
SET LOCAL ROLE $Rol;
$Consulta
ROLLBACK;
"@

    $salida = docker exec $contenedor psql `
        -U dat11 `
        -d $base `
        -v ON_ERROR_STOP=1 `
        -v VERBOSITY=verbose `
        -c $sql 2>&1

    $codigo = $LASTEXITCODE
    $texto = $salida | Out-String

    Write-Host $texto

    $resultado = $false

    if ($Permitida) {

        $resultado = ($codigo -eq 0)

    } else {

        $resultado = (
            $codigo -ne 0 -and
            $texto -match "42501"
        )
    }

    if ($resultado) {

        $script:correctas++

        Write-Host "PRUEBA SATISFACTORIA" `
            -ForegroundColor Green

    } else {

        Write-Host "PRUEBA NO SATISFACTORIA" `
            -ForegroundColor Red
    }
}

# ============================================================
# N0 - Nodo central
# ============================================================

Probar-Autorizacion `
    -Nodo 0 `
    -Nombre "API consulta catalogo" `
    -Rol "cafeterias_api" `
    -Consulta "SELECT nombre FROM public.producto;" `
    -Permitida $true

Probar-Autorizacion `
    -Nodo 0 `
    -Nombre "API consulta directorio" `
    -Rol "cafeterias_api" `
    -Consulta "SELECT nodo, base_datos FROM public.directorio_fragmentos;" `
    -Permitida $true

Probar-Autorizacion `
    -Nodo 0 `
    -Nombre "API no puede consultar credenciales" `
    -Rol "cafeterias_api" `
    -Consulta "SELECT password_hash FROM public.usuario;" `
    -Permitida $false

Probar-Autorizacion `
    -Nodo 0 `
    -Nombre "API no puede modificar precios" `
    -Rol "cafeterias_api" `
    -Consulta "UPDATE public.menu SET precio = 99.00;" `
    -Permitida $false

Probar-Autorizacion `
    -Nodo 0 `
    -Nombre "AUTH puede consultar credenciales" `
    -Rol "cafeterias_auth" `
    -Consulta "SELECT COUNT(password_hash) AS credenciales FROM public.usuario;" `
    -Permitida $true

Probar-Autorizacion `
    -Nodo 0 `
    -Nombre "AUTH no puede modificar usuarios" `
    -Rol "cafeterias_auth" `
    -Consulta "UPDATE public.usuario SET nombre = 'Prueba INT03';" `
    -Permitida $false

Probar-Autorizacion `
    -Nodo 0 `
    -Nombre "WRITER puede modificar precios" `
    -Rol "cafeterias_writer" `
    -Consulta "UPDATE public.menu SET precio = 36.00 WHERE id_producto = '20400004-0000-4000-8000-000000000001';" `
    -Permitida $true

Probar-Autorizacion `
    -Nodo 0 `
    -Nombre "ANALITICA consulta vista autorizada" `
    -Rol "cafeterias_analitica" `
    -Consulta "SELECT * FROM analitica.resumen_catalogo;" `
    -Permitida $true

# ============================================================
# N1, N2 y N3 - Nodos de campus
# ============================================================

foreach ($n in 1..3) {

    $idPedido = "20400006-0000-4000-8000-00000000000$n"
    $idUsuario = "20400005-0000-4000-8000-00000000000$n"
    $idEstablecimiento = "20400002-0000-4000-8000-00000000000$n"
    $idProducto = "20400004-0000-4000-8000-00000000000$n"

    # Prueba positiva de escritura y calculo automatico.

    $sqlPedido = @"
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
    '20400007-0000-4000-8000-00000000000$n',
    '$idUsuario',
    '$idEstablecimiento',
    $n,
    'PENDIENTE',
    0,
    'EFECTIVO'
);

INSERT INTO public.detalle_pedido (
    id_pedido,
    id_producto,
    cantidad,
    precio_unitario
)
VALUES (
    '20400007-0000-4000-8000-00000000000$n',
    '$idProducto',
    2,
    10.00
);

SELECT id_campus, total
FROM public.pedido
WHERE id_pedido =
    '20400007-0000-4000-8000-00000000000$n';
"@

    Probar-Autorizacion `
        -Nodo $n `
        -Nombre "PEDIDOS puede registrar pedido y detalle" `
        -Rol "cafeterias_pedidos" `
        -Consulta $sqlPedido `
        -Permitida $true

    Probar-Autorizacion `
        -Nodo $n `
        -Nombre "PEDIDOS no puede eliminar pedidos" `
        -Rol "cafeterias_pedidos" `
        -Consulta "DELETE FROM public.pedido WHERE id_pedido = '$idPedido';" `
        -Permitida $false

    Probar-Autorizacion `
        -Nodo $n `
        -Nombre "WRITER puede actualizar estado" `
        -Rol "cafeterias_writer" `
        -Consulta "UPDATE public.pedido SET estado = 'ACEPTADO' WHERE id_pedido = '$idPedido';" `
        -Permitida $true

    Probar-Autorizacion `
        -Nodo $n `
        -Nombre "ANALITICA no puede consultar usuarios" `
        -Rol "cafeterias_analitica" `
        -Consulta "SELECT * FROM public.usuario;" `
        -Permitida $false
}

# ============================================================
# Resultado final
# ============================================================

Write-Host "`n===== RESULTADO FINAL =====" `
    -ForegroundColor Cyan

Write-Host "Pruebas realizadas: $script:total"
Write-Host "Pruebas satisfactorias: $script:correctas/$script:total"

if ($script:correctas -eq $script:total) {

    Write-Host "AUTORIZACION VALIDADA" `
        -ForegroundColor Green

} else {

    throw "Existen pruebas de autorizacion pendientes"
}
