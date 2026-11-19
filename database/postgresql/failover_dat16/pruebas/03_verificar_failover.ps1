
# =====================================================
# DAT-16: Verificacion del failover manual
# Issue #54 - Ingenieria de Datos I
# Ejecutar DESPUES de promover N1-R.
# Solo realiza consultas. No modifica datos.
# =====================================================

$ErrorActionPreference = "Stop"

Write-Host "`n=== DAT-16: VERIFICACION DE FAILOVER ==="

# 1. Comprobar que el primario anterior esta detenido.
$estadoAnterior = docker inspect `
    --format '{{.State.Running}}' `
    cafeterias-dat16-n1

if ($LASTEXITCODE -ne 0 -or $estadoAnterior.Trim() -ne "false") {
    throw "ERROR: N1 debe permanecer detenido."
}

Write-Host "Primario anterior detenido: Correcto"

# 2. Comprobar que N1-R ya es primario.
$recuperacion = docker exec cafeterias-dat16-n1r `
    psql -X -v ON_ERROR_STOP=1 -U dat16 -d dat16_lab `
    -t -A -c "SELECT pg_is_in_recovery();"

if ($LASTEXITCODE -ne 0 -or $recuperacion.Trim() -ne "f") {
    throw "ERROR: N1-R no fue promovido."
}

Write-Host "N1-R promovido a primario: Correcto"

# 3. Comprobar los registros de prueba.
$registros = docker exec cafeterias-dat16-n1r `
    psql -X -v ON_ERROR_STOP=1 -U dat16 -d dat16_lab `
    -t -A -c "SELECT COUNT(*) FROM prueba_failover_dat16 WHERE (id = 1 AND descripcion = 'Registro original antes del failover') OR (id = 2 AND descripcion = 'Registro creado despues del failover');"

if ($LASTEXITCODE -ne 0 -or $registros.Trim() -ne "2") {
    throw "ERROR: No se encontraron los dos registros esperados."
}

Write-Host "Conservacion y continuidad de datos: Correcto"

Write-Host "`nRESULTADO FINAL:"
Write-Host "PRUEBA APROBADA: failover manual DAT-16 verificado."
