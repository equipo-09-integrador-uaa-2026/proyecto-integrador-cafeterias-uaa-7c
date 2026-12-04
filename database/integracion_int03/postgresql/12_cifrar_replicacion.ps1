# ============================================================
# INT-03 - Issue #204
# Cifrado TLS de replicacion fisica N1 -> N1-R
# ============================================================

$ErrorActionPreference = "Stop"

$primario = "cafeterias-dat11-n1"
$replica = "cafeterias-dat12-n1r"

$rutaPG = "/var/lib/postgresql/18/docker"
$rutaCA = "$rutaPG/int03-tls/ca.crt"

function Ejecutar-SQL {
    param(
        [string]$Contenedor,
        [string]$Consulta
    )

    docker exec $Contenedor psql `
        -U dat11 `
        -d postgres `
        -v ON_ERROR_STOP=1 `
        -c $Consulta

    if ($LASTEXITCODE -ne 0) {
        throw "Error SQL en $Contenedor"
    }
}

# Verificar que N1-R sigue siendo replica.

$recuperacion = docker exec $replica psql `
    -U dat11 -d postgres -At `
    -c "SELECT pg_is_in_recovery();"

if ($LASTEXITCODE -ne 0 -or $recuperacion -ne "t") {
    throw "N1-R no se encuentra en recuperacion"
}

# Verificar disponibilidad del certificado CA.

docker exec -u postgres $replica test -r $rutaCA

if ($LASTEXITCODE -ne 0) {
    throw "Certificado CA no disponible"
}

# Crear respaldo adicional sin mostrar su contenido.

docker exec $replica test -e `
    "$rutaPG/postgresql.auto.conf.int03-wal.bak"

if ($LASTEXITCODE -ne 1) {
    throw "El respaldo WAL ya existe o no pudo verificarse"
}

docker exec $replica cp -p `
    "$rutaPG/postgresql.auto.conf" `
    "$rutaPG/postgresql.auto.conf.int03-wal.bak"

if ($LASTEXITCODE -ne 0) {
    throw "No se pudo respaldar la configuracion"
}

# Usar psql para generar y ejecutar ALTER SYSTEM.
# El contenido de primary_conninfo no se imprime.

$sql = @'
SELECT format(
    'ALTER SYSTEM SET primary_conninfo = %L',
    current_setting('primary_conninfo')
    || ' sslmode=verify-full'
    || ' sslrootcert=/var/lib/postgresql/18/docker/int03-tls/ca.crt'
    || ' gssencmode=disable'
)
\gexec

SELECT pg_reload_conf();
'@

$temporal = Join-Path $env:TEMP `
    "int03_wal_$([guid]::NewGuid()).sql"

[System.IO.File]::WriteAllText(
    $temporal,
    $sql,
    [System.Text.UTF8Encoding]::new($false)
)

try {

    docker cp $temporal `
        "${replica}:/tmp/int03_cifrar_wal.sql"

    if ($LASTEXITCODE -ne 0) {
        throw "Error al copiar script"
    }

    docker exec $replica psql `
        -U dat11 `
        -d postgres `
        -v ON_ERROR_STOP=1 `
        -f /tmp/int03_cifrar_wal.sql

    if ($LASTEXITCODE -ne 0) {
        throw "Error al configurar TLS de replicacion"
    }

    # Esperar la reconexion del receptor WAL.

    $cifrado = $false

    foreach ($intento in 1..15) {

        Start-Sleep -Seconds 2

        $estado = docker exec $primario psql `
            -U dat11 -d postgres -At `
            -c "SELECT COUNT(*) FROM pg_stat_replication r JOIN pg_stat_ssl s ON s.pid = r.pid WHERE r.usename = 'dat12_replica' AND r.state = 'streaming' AND s.ssl;"

        if ($LASTEXITCODE -eq 0 -and $estado -eq "1") {
            $cifrado = $true
            break
        }
    }

    if (-not $cifrado) {
        throw "No se confirmo replicacion cifrada"
    }

    Write-Host "`nREPLICACION WAL CIFRADA" `
        -ForegroundColor Green

} catch {

    Write-Host "Restaurando configuracion anterior" `
        -ForegroundColor Yellow

    docker exec $replica cp -p `
        "$rutaPG/postgresql.auto.conf.int03-wal.bak" `
        "$rutaPG/postgresql.auto.conf"

    Ejecutar-SQL -Contenedor $replica `
        -Consulta "SELECT pg_reload_conf();"

    throw "Revisar estado de replicacion antes de continuar"

} finally {

    Remove-Item $temporal `
        -Force -ErrorAction SilentlyContinue

    docker exec $replica rm -f `
        /tmp/int03_cifrar_wal.sql
}