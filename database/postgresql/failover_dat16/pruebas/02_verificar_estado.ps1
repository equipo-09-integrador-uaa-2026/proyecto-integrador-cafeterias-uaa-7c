
# =====================================================
# DAT-16: Verificacion del estado de los nodos
# Issue #54 - Ingenieria de Datos I
#
# Solo realiza consultas. No modifica datos.
# =====================================================

$ErrorActionPreference = "Stop"

Write-Host "`n=== DAT-16: ESTADO DE LOS NODOS ==="

# Consultar el estado de los contenedores.
docker compose ps -a

Write-Host "`n=== ESTADO DE N1-R ==="

# Comprobar si N1-R esta en recuperacion.
docker exec cafeterias-dat16-n1r `
    psql -X -v ON_ERROR_STOP=1 `
    -U dat16 -d dat16_lab `
    -c "SELECT pg_is_in_recovery();"

if ($LASTEXITCODE -ne 0) {
    throw "Error al consultar N1-R."
}

# Consultar los datos sinteticos.
docker exec cafeterias-dat16-n1r `
    psql -X -v ON_ERROR_STOP=1 `
    -U dat16 -d dat16_lab `
    -c "SELECT * FROM prueba_failover_dat16 ORDER BY id;"

if ($LASTEXITCODE -ne 0) {
    throw "Error al consultar los datos de prueba."
}

Write-Host "`nVerificacion finalizada."
