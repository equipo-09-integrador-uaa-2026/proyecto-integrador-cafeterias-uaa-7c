# DAT-31, Issue #128. No detiene ni inicia contenedores.
param([ValidateSet('Normal','N2Detenido')][string]$Escenario='Normal')
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '../fragmentacion/pruebas'
try {
    foreach ($n in 0..3) {
        $state = & docker inspect --format '{{.State.Status}}' "cafeterias-dat11-n$n"
        if ($LASTEXITCODE -ne 0) { throw "No se pudo inspeccionar N$n" }
        $expectedState = if ($Escenario -eq 'N2Detenido' -and $n -eq 2) { 'exited' } else { 'running' }
        if ($state -ne $expectedState) { throw "N$n estado $state; esperado $expectedState" }
    }
    foreach ($n in 1..3) {
        & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root '04_consultas_dirigidas.ps1') -Campus $n
        $code = $LASTEXITCODE
        $expected = if ($Escenario -eq 'N2Detenido' -and $n -eq 2) { 1 } else { 0 }
        if ($code -ne $expected) { throw "Campus $n codigo $code; esperado $expected" }
        Write-Host "[OK] Campus $n codigo $code"
    }
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root '02_verificar_reconstruccion.ps1')
    $code = $LASTEXITCODE
    $expected = if ($Escenario -eq 'N2Detenido') { 1 } else { 0 }
    if ($code -ne $expected) { throw "Reconstruccion codigo $code; esperado $expected" }
    if ($Escenario -eq 'N2Detenido') { Write-Host 'GLOBAL NO DISPONIBLE: N2 detenido; no se entrega un resultado global parcial.' }
    else { Write-Host 'GLOBAL DISPONIBLE: reconstruccion aprobada.' }
    Write-Host "[OK] Escenario $Escenario"
    exit 0
} catch { Write-Host "[FALLO] $_"; exit 1 }
