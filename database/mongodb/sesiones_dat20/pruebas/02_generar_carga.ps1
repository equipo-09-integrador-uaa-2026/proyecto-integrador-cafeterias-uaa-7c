
# =====================================================
# DAT-20: Generacion de conexiones concurrentes MongoDB
# Ingenieria de Datos I
# Issue #79
# =====================================================

param(
    [ValidateRange(10, 300)]
    [int]$Duracion = 90
)

$ErrorActionPreference = "Stop"
$trabajos = @()

Write-Host "=== INICIO DE CARGA MONGODB DAT-20 ==="
Write-Host "Clientes concurrentes: 2"
Write-Host "Duracion: $Duracion segundos"

try {
    foreach ($i in 1..2) {
        $trabajos += Start-Job -ScriptBlock {
            param($Numero, $Segundos)

            $milisegundos = $Segundos * 1000

            "printjson(db.runCommand({connectionStatus:1})); sleep($milisegundos);" |
                docker exec -i cafeterias-analitica-mongodb-1 sh -c 'mongosh --quiet --username "$MONGO_APP_USER" --password "$MONGO_APP_PASSWORD" --authenticationDatabase cafeterias_uaa_analitica'

            if ($LASTEXITCODE -ne 0) {
                throw "Error en cliente MongoDB $Numero"
            }

        } -ArgumentList $i, $Duracion

        Write-Host "Cliente iniciado: $i"
    }

    Write-Host "Consultar conexiones desde otra terminal."

    $trabajos | Wait-Job | Out-Null
    $trabajos | Receive-Job

    $fallidos = @(
        $trabajos | Where-Object {
            $_.State -ne "Completed"
        }
    )

    if ($fallidos.Count -gt 0) {
        throw "Uno o mas clientes fallaron."
    }

    Write-Host "=== CARGA MONGODB FINALIZADA CORRECTAMENTE ==="
}
finally {
    $trabajos | Remove-Job -Force
}
