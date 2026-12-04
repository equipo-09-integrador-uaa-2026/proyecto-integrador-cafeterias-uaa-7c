
# ============================================================
# INT-03 - Issue #204
# Pruebas negativas de fragmentacion
# ============================================================

$ErrorActionPreference = "Stop"
$ErrorActionPreference = "Continue"

$correctas = 0
$total = 5

# Intentar registrar pedidos en nodos incorrectos.
foreach ($n in 0..3) {

    $contenedor = "cafeterias-dat11-n$n"
    $base = "cafeterias_int_n$n"

    if ($n -eq 0) {
        $campus = 1
        $restriccion = "chk_int03_n0_sin_pedidos"
    } else {
        $campus = ($n % 3) + 1
        $restriccion = "chk_int03_campus_n$n"
    }

    $idUsuario = "20400005-0000-4000-8000-00000000000$campus"
    $idEstablecimiento = "20400002-0000-4000-8000-00000000000$campus"

    Write-Host "`n===== PRUEBA NEGATIVA N$n =====" `
        -ForegroundColor Cyan

    $sql = @"
BEGIN;

INSERT INTO public.pedido (
    id_usuario,
    id_establecimiento,
    id_campus,
    estado,
    total,
    metodo_pago
)
VALUES (
    '$idUsuario',
    '$idEstablecimiento',
    $campus,
    'PENDIENTE',
    0,
    'EFECTIVO'
);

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

    if ($codigo -ne 0 -and
        $texto -match "23514" -and
        $texto -match $restriccion) {

        Write-Host "RECHAZO CORRECTO" -ForegroundColor Green
        $correctas++

    } else {
        Write-Host "PRUEBA NO SATISFACTORIA" -ForegroundColor Red
    }
}

# Intentar insertar en N2 un detalle de un pedido de N1.

Write-Host "`n===== DETALLE EN NODO INCORRECTO =====" `
    -ForegroundColor Cyan

$sql = @"
BEGIN;

INSERT INTO public.detalle_pedido (
    id_pedido,
    id_producto,
    cantidad,
    precio_unitario
)
VALUES (
    '20400006-0000-4000-8000-000000000001',
    '20400004-0000-4000-8000-000000000001',
    1,
    35.50
);

ROLLBACK;
"@

$salida = docker exec cafeterias-dat11-n2 psql `
    -U dat11 `
    -d cafeterias_int_n2 `
    -v ON_ERROR_STOP=1 `
    -v VERBOSITY=verbose `
    -c $sql 2>&1

$codigo = $LASTEXITCODE
$texto = $salida | Out-String

Write-Host $texto

if ($codigo -ne 0 -and $texto -match "23503") {

    Write-Host "DETALLE RECHAZADO CORRECTAMENTE" `
        -ForegroundColor Green

    $correctas++

} else {
    Write-Host "PRUEBA NO SATISFACTORIA" -ForegroundColor Red
}

Write-Host "`n===== RESULTADO FINAL =====" `
    -ForegroundColor Cyan

Write-Host "Pruebas satisfactorias: $correctas/$total"

if ($correctas -eq $total) {
    Write-Host "FRAGMENTACION VALIDADA" -ForegroundColor Green
} else {
    throw "Existen pruebas pendientes de revision"
}
