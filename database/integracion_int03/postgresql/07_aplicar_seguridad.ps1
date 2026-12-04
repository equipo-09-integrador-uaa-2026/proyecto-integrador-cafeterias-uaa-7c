
# ============================================================
# INT-03 - Issue #204
# Aplicacion de seguridad en los cuatro nodos primarios
# ============================================================

$ErrorActionPreference = "Stop"

$script = Join-Path $PSScriptRoot "06_configurar_roles.sql"

if (-not (Test-Path $script)) {
    throw "No se encontro el script SQL de seguridad"
}

# Verificar disponibilidad y ausencia de conflictos.

foreach ($n in 0..3) {

    $contenedor = "cafeterias-dat11-n$n"
    $base = "cafeterias_int_n$n"

    docker exec $contenedor pg_isready -U dat11 -d $base

    if ($LASTEXITCODE -ne 0) {
        throw "Nodo N$n no disponible"
    }

    $existentes = docker exec $contenedor psql `
        -U dat11 -d $base -At `
        -v ON_ERROR_STOP=1 `
        -c "SELECT COUNT(*) FROM pg_roles WHERE rolname IN ('cafeterias_api','cafeterias_auth','cafeterias_pedidos','cafeterias_writer','cafeterias_analitica');"

    if ($LASTEXITCODE -ne 0 -or $existentes -ne "0") {
        throw "Conflicto de roles en N$n"
    }
}

# Aplicar configuracion.

foreach ($n in 0..3) {

    $contenedor = "cafeterias-dat11-n$n"
    $base = "cafeterias_int_n$n"

    Write-Host "`n===== SEGURIDAD N$n =====" `
        -ForegroundColor Cyan

    docker cp $script "${contenedor}:/tmp/06_configurar_roles.sql"

    if ($LASTEXITCODE -ne 0) {
        throw "Error al copiar el script en N$n"
    }

    docker exec $contenedor psql `
        -U dat11 `
        -d $base `
        -v ON_ERROR_STOP=1 `
        -f /tmp/06_configurar_roles.sql

    if ($LASTEXITCODE -ne 0) {
        throw "Error al configurar seguridad en N$n"
    }

    Write-Host "SEGURIDAD N$n CONFIGURADA" `
        -ForegroundColor Green
}

Write-Host "`nCONFIGURACION INICIAL COMPLETADA" `
    -ForegroundColor Green
