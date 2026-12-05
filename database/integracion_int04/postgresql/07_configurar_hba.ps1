# INT-04 - Ampliacion de reglas HBA
$ErrorActionPreference = "Stop"

$ruta = "/var/lib/postgresql/18/docker/pg_hba.conf"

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
        throw "Error durante la operacion Docker"
    }
}

$roles = "cafeterias_sync,cafeterias_indicadores,cafeterias_registro,cafeterias_responsables,cafeterias_foros,cafeterias_foros_writer"

foreach ($item in $nodos) {

    $contenedor = $item.Contenedor
    $n = $item.Nodo
    $base = "cafeterias_int_n$n"

    Write-Host "`n===== $contenedor =====" -ForegroundColor Cyan

    if ($n -eq 0) {
        $permitidos = "cafeterias_sync,cafeterias_registro,cafeterias_responsables,cafeterias_foros,cafeterias_foros_writer"
    } else {
        $permitidos = "cafeterias_sync,cafeterias_indicadores"
    }

    $reglas = @"
# BEGIN INT04
hostssl $base $permitidos all scram-sha-256
host all $roles all reject
local all $roles reject
# END INT04

"@

    $original = @(docker exec $contenedor cat $ruta)

    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo leer HBA"
    }

    if (($original -join "`n") -match "BEGIN INT04") {
        Write-Host "INT04 ya configurado"
        continue
    }

    $temporal = Join-Path $env:TEMP `
        "int04_hba_$([guid]::NewGuid()).conf"

    [System.IO.File]::WriteAllText(
        $temporal,
        ($reglas + "`n" + ($original -join "`n") + "`n"),
        [System.Text.UTF8Encoding]::new($false)
    )

    Invoke-DockerChecked -Argumentos @(
        "exec", $contenedor,
        "cp", "-p", $ruta, "$ruta.int04.bak"
    )

    try {

        Invoke-DockerChecked -Argumentos @(
            "cp", $temporal,
            "${contenedor}:$ruta.int04.new"
        )

        Invoke-DockerChecked -Argumentos @(
            "exec", $contenedor,
            "chown", "postgres:postgres",
            "$ruta.int04.new"
        )

        Invoke-DockerChecked -Argumentos @(
            "exec", $contenedor,
            "chmod", "600", "$ruta.int04.new"
        )

        Invoke-DockerChecked -Argumentos @(
            "exec", $contenedor,
            "mv", "$ruta.int04.new", $ruta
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
            -v ON_ERROR_STOP=1 `
            -c "SELECT pg_reload_conf();"

        if ($LASTEXITCODE -ne 0 -or $recarga -ne "t") {
            throw "No se pudo recargar HBA"
        }

        Write-Host "HBA INT04 CONFIGURADO" `
            -ForegroundColor Green

    } catch {

        docker exec $contenedor cp -p `
            "$ruta.int04.bak" $ruta

        docker exec $contenedor psql `
            -U dat11 -d postgres `
            -c "SELECT pg_reload_conf();"

        throw

    } finally {

        Remove-Item $temporal `
            -Force -ErrorAction SilentlyContinue
    }
}

Write-Host "`nCONFIGURACION INT04 FINALIZADA" `
    -ForegroundColor Green