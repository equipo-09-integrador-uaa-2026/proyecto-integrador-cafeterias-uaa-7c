
# ============================================================
# INT-03 - Issue #204
# Reconstruccion global mediante el directorio de fragmentos
# Complemento de DAT-31 y DAT-32
# ============================================================

$ErrorActionPreference = "Stop"

$cultura = [System.Globalization.CultureInfo]::InvariantCulture

$fragmentos = @(
    docker exec cafeterias-dat11-n0 psql `
        -U dat11 `
        -d cafeterias_int_n0 `
        -At `
        -F "|" `
        -c "SELECT id_campus, nodo, contenedor, base_datos FROM public.directorio_fragmentos WHERE tabla_logica = 'pedido' ORDER BY id_campus;"
)

if ($LASTEXITCODE -ne 0 -or $fragmentos.Count -ne 3) {
    throw "No se pudo recuperar el directorio completo"
}

$pedidos = @()

foreach ($fragmento in $fragmentos) {

    $campus, $nodo, $contenedor, $base = $fragmento -split "\|"

    Write-Host "`nConsultando $nodo - Campus $campus" `
        -ForegroundColor Cyan

    $filas = @(
        docker exec $contenedor psql `
            -U dat11 `
            -d $base `
            -At `
            -F "|" `
            -v ON_ERROR_STOP=1 `
            -c "SELECT id_pedido, id_campus, total, public.calcular_total_pedido(id_pedido) FROM public.pedido ORDER BY id_pedido;"
    )

    if ($LASTEXITCODE -ne 0) {
        throw "Fragmento no disponible: $nodo"
    }

    foreach ($fila in $filas) {

        $id, $campusReal, $importe, $calculado = $fila -split "\|"

        $pedidos += [PSCustomObject]@{
            Nodo = $nodo
            Pedido = $id
            Campus = [int]$campusReal
            Total = [decimal]::Parse($importe, $cultura)
            Calculado = [decimal]::Parse($calculado, $cultura)
            UbicacionCorrecta = ($campusReal -eq $campus)
        }
    }
}

Write-Host "`n===== RECONSTRUCCION GLOBAL =====" `
    -ForegroundColor Cyan

$pedidos | Format-Table -AutoSize

$totalPedidos = $pedidos.Count

$totalGlobal = ($pedidos |
    Measure-Object -Property Total -Sum).Sum

$duplicados = @(
    $pedidos |
        Group-Object Pedido |
        Where-Object { $_.Count -gt 1 }
).Count

$malUbicados = @(
    $pedidos |
        Where-Object { -not $_.UbicacionCorrecta }
).Count

$totalesIncorrectos = @(
    $pedidos |
        Where-Object { $_.Total -ne $_.Calculado }
).Count

Write-Host "`n===== VALIDACION =====" `
    -ForegroundColor Cyan

Write-Host "Pedidos globales: $totalPedidos"
Write-Host "Importe global: $totalGlobal"
Write-Host "Identificadores duplicados: $duplicados"
Write-Host "Pedidos mal ubicados: $malUbicados"
Write-Host "Totales incorrectos: $totalesIncorrectos"

if (
    $totalPedidos -eq 3 -and
    $totalGlobal -eq 401 -and
    $duplicados -eq 0 -and
    $malUbicados -eq 0 -and
    $totalesIncorrectos -eq 0
) {
    Write-Host "RECONSTRUCCION GLOBAL: OK" `
        -ForegroundColor Green
} else {
    throw "La reconstruccion presenta diferencias"
}
