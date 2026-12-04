
# ============================================================
# INT-03 - Issue #204
# Habilitacion de TLS en PostgreSQL
# Complemento de DAT-25
# ============================================================

$ErrorActionPreference = "Stop"

$rutaTLS = "/var/lib/postgresql/18/docker/int03-tls"

$nodos = @(
    "cafeterias-dat11-n0",
    "cafeterias-dat11-n1",
    "cafeterias-dat11-n2",
    "cafeterias-dat11-n3",
    "cafeterias-dat12-n1r"
)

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
        throw "Error de configuracion en $Contenedor"
    }
}

# Verificar disponibilidad y certificados antes de modificar.

foreach ($contenedor in $nodos) {

    docker exec $contenedor pg_isready -U dat11

    if ($LASTEXITCODE -ne 0) {
        throw "Instancia no disponible: $contenedor"
    }

    foreach ($archivo in @(
        "server.crt",
        "server.key",
        "ca.crt"
    )) {

        docker exec -u postgres $contenedor `
            test -r "$rutaTLS/$archivo"

        if ($LASTEXITCODE -ne 0) {
            throw "Archivo no disponible: $contenedor/$archivo"
        }
    }

    docker exec $contenedor openssl verify `
        -CAfile "$rutaTLS/ca.crt" `
        "$rutaTLS/server.crt"

    if ($LASTEXITCODE -ne 0) {
        throw "Certificado no valido: $contenedor"
    }
}

# Configurar TLS en cada instancia.

foreach ($contenedor in $nodos) {

    Write-Host "`n===== CONFIGURACION TLS $contenedor =====" `
        -ForegroundColor Cyan

    Ejecutar-SQL -Contenedor $contenedor `
        -Consulta "ALTER SYSTEM SET ssl_cert_file = '$rutaTLS/server.crt';"

    Ejecutar-SQL -Contenedor $contenedor `
        -Consulta "ALTER SYSTEM SET ssl_key_file = '$rutaTLS/server.key';"

    Ejecutar-SQL -Contenedor $contenedor `
        -Consulta "ALTER SYSTEM SET ssl_ca_file = '$rutaTLS/ca.crt';"

    Ejecutar-SQL -Contenedor $contenedor `
        -Consulta "ALTER SYSTEM SET ssl_min_protocol_version = 'TLSv1.2';"

    Ejecutar-SQL -Contenedor $contenedor `
        -Consulta "ALTER SYSTEM SET ssl = 'on';"

    Ejecutar-SQL -Contenedor $contenedor `
        -Consulta "SELECT pg_reload_conf();"

    Start-Sleep -Seconds 2

    $estado = docker exec $contenedor psql `
        -U dat11 `
        -d postgres `
        -At `
        -v ON_ERROR_STOP=1 `
        -c "SHOW ssl;"

    if ($LASTEXITCODE -ne 0 -or $estado -ne "on") {
        throw "TLS no se habilito correctamente en $contenedor"
    }

    Write-Host "TLS HABILITADO: $contenedor" `
        -ForegroundColor Green
}

Write-Host "`nTLS HABILITADO EN 5/5 INSTANCIAS" `
    -ForegroundColor Green
