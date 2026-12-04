# INT-03 - Issue #204
# Exigir TLS para la cuenta de replicacion.

$ErrorActionPreference = "Stop"

$contenedor = "cafeterias-dat11-n1"
$ruta = "/var/lib/postgresql/18/docker/pg_hba.conf"
$respaldoHBA = "$ruta.int03-wal.bak"

docker exec $contenedor test -e $respaldoHBA

if ($LASTEXITCODE -ne 1) {
    throw "Respaldo existente o no verificable"
}

$original = @(docker exec $contenedor cat $ruta)

if ($LASTEXITCODE -ne 0) {
    throw "No se pudo leer HBA"
}

$reglas = @"
# BEGIN INT03 WAL
hostssl replication dat12_replica samenet scram-sha-256
host replication dat12_replica all reject
local replication dat12_replica reject
# END INT03 WAL

"@

$temporal = Join-Path $env:TEMP "int03_wal_hba.conf"

[System.IO.File]::WriteAllText(
    $temporal,
    $reglas + "`n" + ($original -join "`n") + "`n",
    [System.Text.UTF8Encoding]::new($false)
)

function Ejecutar-Docker {
    param([string[]]$Argumentos)

    & docker @Argumentos

    if ($LASTEXITCODE -ne 0) {
        throw "Error en operacion Docker"
    }
}

Ejecutar-Docker @(
    "exec", $contenedor,
    "cp", "-p", $ruta, $respaldoHBA
)

try {

    Ejecutar-Docker @(
        "cp", $temporal,
        "${contenedor}:$ruta.new"
    )

    Ejecutar-Docker @(
        "exec", $contenedor,
        "chown", "postgres:postgres", "$ruta.new"
    )

    Ejecutar-Docker @(
        "exec", $contenedor,
        "chmod", "600", "$ruta.new"
    )

    Ejecutar-Docker @(
        "exec", $contenedor,
        "mv", "$ruta.new", $ruta
    )

    $errores = docker exec $contenedor psql `
        -U dat11 -d postgres -At `
        -c "SELECT COUNT(*) FROM pg_hba_file_rules WHERE error IS NOT NULL;"

    if ($LASTEXITCODE -ne 0 -or $errores -ne "0") {
        throw "Reglas HBA incorrectas"
    }

    Ejecutar-Docker @(
        "exec", $contenedor,
        "psql", "-U", "dat11", "-d", "postgres",
        "-v", "ON_ERROR_STOP=1",
        "-c", "SELECT pg_reload_conf();"
    )

    Write-Host "REGLAS WAL TLS INSTALADAS" `
        -ForegroundColor Green

} catch {

    docker exec $contenedor cp -p $respaldoHBA $ruta

    docker exec $contenedor psql `
        -U dat11 -d postgres `
        -c "SELECT pg_reload_conf();"

    throw

} finally {

    Remove-Item $temporal -Force `
        -ErrorAction SilentlyContinue
}