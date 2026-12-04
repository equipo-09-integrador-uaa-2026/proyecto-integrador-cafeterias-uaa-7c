
# ============================================================
# INT-03 - Issue #204
# Aislamiento de conexiones y autenticacion SCRAM/TLS
# ============================================================

$ErrorActionPreference = "Stop"

$rutaPG = "/var/lib/postgresql/18/docker"

$roles = "cafeterias_api,cafeterias_auth,cafeterias_pedidos,cafeterias_writer,cafeterias_analitica"

$nodos = @(
    @{ Contenedor = "cafeterias-dat11-n0"; Nodo = 0 },
    @{ Contenedor = "cafeterias-dat11-n1"; Nodo = 1 },
    @{ Contenedor = "cafeterias-dat11-n2"; Nodo = 2 },
    @{ Contenedor = "cafeterias-dat11-n3"; Nodo = 3 },
    @{ Contenedor = "cafeterias-dat12-n1r"; Nodo = 1 }
)

function Invoke-DockerChecked {
    param([string[]]$Argumentos)

    & docker @Argumentos

    if ($LASTEXITCODE -ne 0) {
        throw "Operacion Docker no satisfactoria"
    }
}

# Verificar disponibilidad, TLS y respaldos inexistentes.

foreach ($item in $nodos) {

    $contenedor = $item.Contenedor

    $ssl = docker exec $contenedor psql `
        -U dat11 -d postgres -At -c "SHOW ssl;"

    if ($LASTEXITCODE -ne 0 -or $ssl -ne "on") {
        throw "TLS no disponible en $contenedor"
    }

    docker exec $contenedor test -e `
        "$rutaPG/pg_hba.conf.int03.bak"

    if ($LASTEXITCODE -ne 1) {
        throw "Respaldo existente o no verificable: $contenedor"
    }
}

foreach ($item in $nodos) {

    $contenedor = $item.Contenedor
    $n = $item.Nodo
    $base = "cafeterias_int_n$n"

    Write-Host "`n===== AISLAMIENTO $contenedor =====" `
        -ForegroundColor Cyan

    if ($n -eq 0) {
        $permitidos = "cafeterias_api,cafeterias_auth,cafeterias_writer,cafeterias_analitica"
    } else {
        $permitidos = "cafeterias_api,cafeterias_pedidos,cafeterias_writer,cafeterias_analitica"
    }

    $reglas = @"
# BEGIN INT03
hostssl $base $permitidos all scram-sha-256
host all $roles all reject
local all $roles reject
# END INT03

"@

    $original = @(
        docker exec $contenedor cat "$rutaPG/pg_hba.conf"
    )

    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo leer pg_hba.conf"
    }

    if (($original -join "`n") -match "BEGIN INT03") {
        throw "INT03 ya configurado en $contenedor"
    }

    $temporal = Join-Path $env:TEMP `
        "int03_hba_$([guid]::NewGuid()).conf"

    $contenido = $reglas + "`n" +
        ($original -join "`n") + "`n"

    [System.IO.File]::WriteAllText(
        $temporal,
        $contenido,
        [System.Text.UTF8Encoding]::new($false)
    )

    Invoke-DockerChecked -Argumentos @(
        "exec", $contenedor, "cp", "-p",
        "$rutaPG/pg_hba.conf",
        "$rutaPG/pg_hba.conf.int03.bak"
    )

    try {

        Invoke-DockerChecked -Argumentos @(
            "cp", $temporal,
            "${contenedor}:$rutaPG/pg_hba.conf.int03.new"
        )

        Invoke-DockerChecked -Argumentos @(
            "exec", $contenedor, "chown",
            "postgres:postgres",
            "$rutaPG/pg_hba.conf.int03.new"
        )

        Invoke-DockerChecked -Argumentos @(
            "exec", $contenedor, "chmod", "600",
            "$rutaPG/pg_hba.conf.int03.new"
        )

        Invoke-DockerChecked -Argumentos @(
            "exec", $contenedor, "mv",
            "$rutaPG/pg_hba.conf.int03.new",
            "$rutaPG/pg_hba.conf"
        )

        $errores = docker exec $contenedor psql `
            -U dat11 -d postgres -At `
            -v ON_ERROR_STOP=1 `
            -c "SELECT COUNT(*) FROM pg_hba_file_rules WHERE error IS NOT NULL;"

        if ($LASTEXITCODE -ne 0 -or $errores -ne "0") {
            throw "Reglas HBA incorrectas"
        }

        $recarga = docker exec $contenedor psql `
            -U dat11 -d postgres -At `
            -c "SELECT pg_reload_conf();"

        if ($LASTEXITCODE -ne 0 -or $recarga -ne "t") {
            throw "No se pudo recargar la configuracion"
        }

        Start-Sleep -Seconds 1

        Write-Host "HBA CONFIGURADO CORRECTAMENTE" `
            -ForegroundColor Green

    } catch {

        docker exec $contenedor cp -p `
            "$rutaPG/pg_hba.conf.int03.bak" `
            "$rutaPG/pg_hba.conf"

        docker exec $contenedor psql `
            -U dat11 -d postgres `
            -c "SELECT pg_reload_conf();"

        throw

    } finally {

        Remove-Item $temporal `
            -Force -ErrorAction SilentlyContinue
    }
}

Write-Host "`nAISLAMIENTO CONFIGURADO EN 5/5 INSTANCIAS" `
    -ForegroundColor Green
