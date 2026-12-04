# INT-03 - Issue #204
# Configuracion de autenticacion SCRAM
# Las contrasenas se solicitan interactivamente.

$ErrorActionPreference = "Stop"

$cuentas = @(
    @{ Nodo = 0; Rol = "cafeterias_api" },
    @{ Nodo = 0; Rol = "cafeterias_auth" },
    @{ Nodo = 1; Rol = "cafeterias_pedidos" },
    @{ Nodo = 2; Rol = "cafeterias_writer" },
    @{ Nodo = 3; Rol = "cafeterias_analitica" }
)

foreach ($cuenta in $cuentas) {

    $n = $cuenta.Nodo
    $rol = $cuenta.Rol

    $contenedor = "cafeterias-dat11-n$n"
    $base = "cafeterias_int_n$n"

    Write-Host "`n===== $rol - N$n =====" `
        -ForegroundColor Cyan

    # Solicitar contrasena sin mostrarla.

    docker exec -it $contenedor psql `
        -U dat11 `
        -d $base `
        -v ON_ERROR_STOP=1 `
        -c "\password $rol"

    if ($LASTEXITCODE -ne 0) {
        throw "Error al configurar contrasena de $rol"
    }

    # Verificar almacenamiento SCRAM sin mostrar el hash.

    $scram = docker exec $contenedor psql `
        -U dat11 -d $base -At `
        -c "SELECT COALESCE(rolpassword LIKE 'SCRAM-SHA-256%', false) FROM pg_authid WHERE rolname = '$rol';"

    if ($LASTEXITCODE -ne 0 -or $scram -ne "t") {
        throw "La contrasena no utiliza SCRAM"
    }

    # Habilitar autenticacion.

    docker exec $contenedor psql `
        -U dat11 -d $base `
        -v ON_ERROR_STOP=1 `
        -c "ALTER ROLE $rol LOGIN;"

    if ($LASTEXITCODE -ne 0) {
        throw "No se pudo habilitar $rol"
    }

    Write-Host "LOGIN Y SCRAM CONFIGURADOS" `
        -ForegroundColor Green
}

Write-Host "`nAUTENTICACION SCRAM CONFIGURADA: 5/5" `
    -ForegroundColor Green