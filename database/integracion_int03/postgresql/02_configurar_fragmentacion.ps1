
# ============================================================
# INT-03 - Issue #204
# Configuracion de fragmentacion horizontal por campus
# ============================================================

$ErrorActionPreference = "Stop"

# Verificar previamente la disponibilidad de las bases.
foreach ($n in 1..3) {

    $contenedor = "cafeterias-dat11-n$n"
    $base = "cafeterias_int_n$n"

    docker exec $contenedor pg_isready -U dat11 -d $base

    if ($LASTEXITCODE -ne 0) {
        throw "Nodo N$n no disponible"
    }
}

# Aplicar las restricciones de fragmentacion.
foreach ($n in 1..3) {

    $contenedor = "cafeterias-dat11-n$n"
    $base = "cafeterias_int_n$n"

    Write-Host "`n===== FRAGMENTACION N$n =====" -ForegroundColor Cyan

    $sql = @"
BEGIN;

ALTER TABLE public.pedido
ADD CONSTRAINT chk_int03_campus_n$n
CHECK (id_campus = $n);

COMMIT;
"@

    docker exec $contenedor psql `
        -U dat11 `
        -d $base `
        -v ON_ERROR_STOP=1 `
        -c $sql

    if ($LASTEXITCODE -ne 0) {
        throw "Error al configurar la fragmentacion de N$n"
    }

    Write-Host "Fragmentacion N$n configurada correctamente" `
        -ForegroundColor Green
}

Write-Host "`nFRAGMENTACION CONFIGURADA EN N1, N2 Y N3" `
    -ForegroundColor Green
