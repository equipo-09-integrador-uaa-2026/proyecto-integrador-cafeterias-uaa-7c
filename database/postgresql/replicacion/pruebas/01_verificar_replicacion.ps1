
# ============================================================
# DAT-12: Verificar replicacion PostgreSQL N1 -> N1-R
# Solo realiza consultas. No modifica datos.
# ============================================================

$ErrorActionPreference = "Stop"

function Consultar-Postgres {
    param(
        [string]$Contenedor,
        [string]$Consulta
    )

    $resultado = @(
        docker exec $Contenedor `
            psql -X -v ON_ERROR_STOP=1 -U dat11 `
            -d cafeterias_n1 -t -A `
            -c $Consulta
    )

    if ($LASTEXITCODE -ne 0) {
        throw "Error consultando $Contenedor"
    }

    return $resultado
}

Write-Host "`n1. Verificando el primario N1"

$primario = @(
    Consultar-Postgres `
        "cafeterias-dat11-n1" `
        "SELECT pg_is_in_recovery();"
)

if ($primario.Count -ne 1 -or $primario[0] -ne "f") {
    throw "ERROR: N1 no se encuentra como primario."
}

Write-Host "N1 funciona como primario: Correcto"

Write-Host "`n2. Verificando la replica N1-R"

$replica = @(
    Consultar-Postgres `
        "cafeterias-dat12-n1r" `
        "SELECT pg_is_in_recovery();"
)

if ($replica.Count -ne 1 -or $replica[0] -ne "t") {
    throw "ERROR: N1-R no esta en modo recuperacion."
}

Write-Host "N1-R funciona como replica: Correcto"

Write-Host "`n3. Verificando streaming WAL"

$estadoPrimario = @(
    Consultar-Postgres `
        "cafeterias-dat11-n1" `
        "SELECT COUNT(*) FROM pg_stat_replication WHERE state = 'streaming' AND sync_state = 'async';"
)

$estadoReplica = @(
    Consultar-Postgres `
        "cafeterias-dat12-n1r" `
        "SELECT COUNT(*) FROM pg_stat_wal_receiver WHERE status = 'streaming' AND sender_host = 'n1';"
)

if ([int]$estadoPrimario[0] -lt 1) {
    throw "ERROR: no hay replicacion asincrona activa en N1."
}

if ([int]$estadoReplica[0] -lt 1) {
    throw "ERROR: N1-R no recibe WAL desde N1."
}

Write-Host "Streaming asincrono: Correcto"

Write-Host "`n4. Comparando registro de prueba"

$consulta = "SELECT descripcion FROM prueba_replicacion_dat12 WHERE id = 1;"

$datoPrimario = @(
    Consultar-Postgres "cafeterias-dat11-n1" $consulta
)

$datoReplica = @(
    Consultar-Postgres "cafeterias-dat12-n1r" $consulta
)

if (
    $datoPrimario.Count -ne 1 -or
    $datoReplica.Count -ne 1 -or
    $datoPrimario[0] -ne $datoReplica[0]
) {
    throw "ERROR: los registros de prueba no coinciden."
}

Write-Host "Dato en primario: $($datoPrimario[0])"
Write-Host "Dato en replica:  $($datoReplica[0])"
Write-Host "Coincidencia de datos: Correcto"

Write-Host "`nRESULTADO FINAL:"
Write-Host "PRUEBA APROBADA: replicacion PostgreSQL activa."
