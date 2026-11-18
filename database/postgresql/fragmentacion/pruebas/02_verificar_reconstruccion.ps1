
# ============================================================
# DAT-11: Reconstruccion logica de pedidos por campus
# PostgreSQL N1, N2, N3 mediante Docker.
# Datos de prueba sinteticos.
# No modifica ninguna base de datos.
# ============================================================

$ErrorActionPreference = "Stop"
$pedidos = @()

foreach ($n in 1..3) {
    Write-Host "Consultando fragmento N$n..."

    $resultado = @(
        docker exec "cafeterias-dat11-n$n" `
            psql -X -U dat11 -d "cafeterias_n$n" `
            -t -A -F "|" `
            -c "SELECT id_pedido, id_campus, total FROM pedido ORDER BY id_pedido;"
    )

    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo consultar N$n."
    }

    foreach ($linea in $resultado) {
        if ([string]::IsNullOrWhiteSpace($linea)) {
            continue
        }

        $campos = $linea.Split("|")

        if ($campos.Count -ne 3) {
            throw "Formato inesperado en N$n."
        }

        $pedidos += [PSCustomObject]@{
            Nodo = "N$n"
            IdPedido = $campos[0]
            Campus = [int]$campos[1]
            Total = [decimal]::Parse(
                $campos[2],
                [System.Globalization.CultureInfo]::InvariantCulture
            )
        }
    }
}

Write-Host "`nPEDIDOS RECONSTRUIDOS:"
$pedidos | Format-Table -AutoSize

# Verificar que cada pedido este en su campus.
$ubicacionCorrecta = @(
    $pedidos | Where-Object {
        $_.Campus -ne [int]$_.Nodo.Substring(1)
    }
).Count -eq 0

# Verificar que los ID sean unicos entre nodos.
$sinDuplicados = @(
    $pedidos | Group-Object IdPedido |
        Where-Object { $_.Count -gt 1 }
).Count -eq 0

# Identificadores esperados de los tres pedidos sinteticos.
$idsEsperados = @(
    1..3 | ForEach-Object {
        "60000000-0000-4000-8000-{0:D12}" -f $_
    }
)

# Completitud del conjunto de prueba conocido.
$completitud = (
    $pedidos.Count -eq $idsEsperados.Count -and
    @($pedidos | Where-Object {
        $_.IdPedido -notin $idsEsperados
    }).Count -eq 0 -and
    @($idsEsperados | Where-Object {
        $_ -notin $pedidos.IdPedido
    }).Count -eq 0
)

$total = ($pedidos | Measure-Object -Property Total -Sum).Sum

Write-Host "`nRESULTADOS DAT-11:"
Write-Host "Completitud: $completitud"
Write-Host "Disyuncion: $sinDuplicados"
Write-Host "Ubicacion correcta: $ubicacionCorrecta"
Write-Host "Pedidos reconstruidos: $($pedidos.Count)"
Write-Host "Importe total: $total"

if (-not ($completitud -and $sinDuplicados -and $ubicacionCorrecta)) {
    throw "FALLO: alguna propiedad de fragmentacion no se cumple."
}

Write-Host "`nPRUEBA APROBADA: reconstruccion correcta."
