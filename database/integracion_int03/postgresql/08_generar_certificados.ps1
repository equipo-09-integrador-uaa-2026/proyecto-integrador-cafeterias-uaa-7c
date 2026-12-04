
# ============================================================
# INT-03 - Issue #204
# Generacion de certificados TLS
# Complemento de DAT-25
# ============================================================

$ErrorActionPreference = "Stop"

$caNodo = "cafeterias-dat11-n0"
$caRuta = "/var/lib/postgresql/int03-ca"
$rutaTLS = "/var/lib/postgresql/18/docker/int03-tls"

$nodos = @(
    @{ Contenedor = "cafeterias-dat11-n0"; Alias = "n0" },
    @{ Contenedor = "cafeterias-dat11-n1"; Alias = "n1" },
    @{ Contenedor = "cafeterias-dat11-n2"; Alias = "n2" },
    @{ Contenedor = "cafeterias-dat11-n3"; Alias = "n3" },
    @{ Contenedor = "cafeterias-dat12-n1r"; Alias = "n1r" }
)

function Ejecutar-Docker {
    param([string[]]$Argumentos)

    & docker @Argumentos

    if ($LASTEXITCODE -ne 0) {
        throw "Error durante la operacion Docker"
    }
}

# Verificar que existe la CA.

Ejecutar-Docker -Argumentos @(
    "exec", $caNodo, "test", "-f", "$caRuta/ca.crt"
)

Ejecutar-Docker -Argumentos @(
    "exec", $caNodo, "test", "-f", "$caRuta/ca.key"
)

# Evitar sobrescribir directorios TLS existentes.

foreach ($nodo in $nodos) {

    $contenedor = $nodo.Contenedor

    docker exec $contenedor test -e $rutaTLS

    if ($LASTEXITCODE -ne 1) {
        throw "Directorio existente o no verificable: $contenedor"
    }
}

# Generar certificados individuales.

foreach ($nodo in $nodos) {

    $contenedor = $nodo.Contenedor
    $alias = $nodo.Alias

    Write-Host "`n===== CERTIFICADO $alias =====" `
        -ForegroundColor Cyan

    Ejecutar-Docker -Argumentos @(
        "exec", $contenedor, "mkdir", "-m", "700", $rutaTLS
    )

    Ejecutar-Docker -Argumentos @(
        "exec", $contenedor,
        "chown", "postgres:postgres", $rutaTLS
    )

    # Generar la clave directamente en su nodo.

    Ejecutar-Docker -Argumentos @(
        "exec", "-u", "postgres", $contenedor,
        "openssl", "genrsa",
        "-out", "$rutaTLS/server.key", "2048"
    )

    Ejecutar-Docker -Argumentos @(
        "exec", $contenedor,
        "chmod", "600", "$rutaTLS/server.key"
    )

    $san = "DNS:$alias,DNS:$contenedor,DNS:localhost,IP:127.0.0.1"

    # Generar solicitud de certificado.

    Ejecutar-Docker -Argumentos @(
        "exec", "-u", "postgres", $contenedor,
        "openssl", "req", "-new", "-sha256",
        "-key", "$rutaTLS/server.key",
        "-out", "$rutaTLS/server.csr",
        "-subj", "/C=MX/O=Cafeterias UAA/CN=$alias",
        "-addext", "subjectAltName=$san",
        "-addext", "extendedKeyUsage=serverAuth"
    )

    # Transferir solamente la solicitud publica a la CA.

    $temporal = Join-Path $env:TEMP "int03_tls_$alias"

    New-Item -ItemType Directory -Force `
        -Path $temporal | Out-Null

    try {

        Ejecutar-Docker -Argumentos @(
            "cp",
            "${contenedor}:$rutaTLS/server.csr",
            "$temporal/server.csr"
        )

        Ejecutar-Docker -Argumentos @(
            "cp",
            "$temporal/server.csr",
            "${caNodo}:$caRuta/$alias.csr"
        )

        # Firmar el certificado.

        Ejecutar-Docker -Argumentos @(
            "exec", $caNodo,
            "openssl", "x509", "-req",
            "-in", "$caRuta/$alias.csr",
            "-CA", "$caRuta/ca.crt",
            "-CAkey", "$caRuta/ca.key",
            "-CAcreateserial",
            "-out", "$caRuta/$alias.crt",
            "-days", "365",
            "-sha256",
            "-copy_extensions", "copy"
        )

        # Distribuir certificados publicos.

        Ejecutar-Docker -Argumentos @(
            "cp",
            "${caNodo}:$caRuta/$alias.crt",
            "$temporal/server.crt"
        )

        Ejecutar-Docker -Argumentos @(
            "cp",
            "${caNodo}:$caRuta/ca.crt",
            "$temporal/ca.crt"
        )

        foreach ($archivo in @("server.crt", "ca.crt")) {

            Ejecutar-Docker -Argumentos @(
                "cp",
                "$temporal/$archivo",
                "${contenedor}:$rutaTLS/$archivo"
            )
        }

    } finally {

        Remove-Item $temporal -Recurse -Force
    }

    Ejecutar-Docker -Argumentos @(
        "exec", $contenedor,
        "chown", "postgres:postgres",
        "$rutaTLS/server.crt",
        "$rutaTLS/ca.crt"
    )

    Ejecutar-Docker -Argumentos @(
        "exec", $contenedor,
        "chmod", "644",
        "$rutaTLS/server.crt",
        "$rutaTLS/ca.crt"
    )

    # Validar la firma del certificado.

    Ejecutar-Docker -Argumentos @(
        "exec", $contenedor,
        "openssl", "verify",
        "-CAfile", "$rutaTLS/ca.crt",
        "$rutaTLS/server.crt"
    )

    Write-Host "CERTIFICADO $alias VALIDADO" `
        -ForegroundColor Green
}

Write-Host "`nCERTIFICADOS INT-03 GENERADOS: 5/5" `
    -ForegroundColor Green
