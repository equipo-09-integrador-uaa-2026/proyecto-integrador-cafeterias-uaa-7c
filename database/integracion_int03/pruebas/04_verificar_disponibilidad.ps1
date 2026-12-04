# INT-03 - Issue #204
# Disponibilidad y recuperacion de fragmentos.

$ErrorActionPreference = "Stop"

$nodo = "cafeterias-dat11-n2"

function Consultar-Nodo {
    param([int]$Numero)

    docker exec "cafeterias-dat11-n$Numero" psql `
        -U dat11 `
        -d "cafeterias_int_n$Numero" `
        -v ON_ERROR_STOP=1 `
        -c "SELECT id_campus, COUNT(*) AS pedidos, SUM(total) AS importe FROM public.pedido GROUP BY id_campus;"

    if ($LASTEXITCODE -ne 0) {
        throw "Nodo N$Numero no disponible"
    }
}

Write-Host "`n===== ESTADO INICIAL =====" `
    -ForegroundColor Cyan

foreach ($n in 1..3) {
    Consultar-Nodo $n
}

try {

    Write-Host "`n===== CAIDA CONTROLADA N2 =====" `
        -ForegroundColor Cyan

    docker stop $nodo

    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo detener N2"
    }

    $estado = docker inspect `
        --format "{{.State.Running}}" $nodo

    if ($LASTEXITCODE -ne 0 -or $estado -ne "false") {
        throw "No se confirmo la caida"
    }

    Write-Host "N2 DETENIDO" -ForegroundColor Green

    Write-Host "`n===== DISPONIBILIDAD N1 =====" `
        -ForegroundColor Cyan

    Consultar-Nodo 1

    Write-Host "`n===== DISPONIBILIDAD N3 =====" `
        -ForegroundColor Cyan

    Consultar-Nodo 3

    Write-Host "N1 Y N3 DISPONIBLES" `
        -ForegroundColor Green

} finally {

    Write-Host "`n===== RECUPERACION N2 =====" `
        -ForegroundColor Cyan

    docker start $nodo

    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo recuperar N2"
    }

    $disponible = $false

    foreach ($intento in 1..30) {

        docker exec $nodo pg_isready `
            -U dat11 -d cafeterias_int_n2

        if ($LASTEXITCODE -eq 0) {
            $disponible = $true
            break
        }

        Start-Sleep -Seconds 2
    }

    if (-not $disponible) {
        throw "N2 no recuperado"
    }
}

Consultar-Nodo 2

Write-Host "`n===== RECONSTRUCCION POSTERIOR =====" `
    -ForegroundColor Cyan

$script = Join-Path $PSScriptRoot `
    "02_reconstruccion_global.ps1"

powershell -ExecutionPolicy Bypass -File $script

if ($LASTEXITCODE -ne 0) {
    throw "Reconstruccion posterior incorrecta"
}

Write-Host "`nDISPONIBILIDAD Y RECUPERACION: OK" `
    -ForegroundColor Green