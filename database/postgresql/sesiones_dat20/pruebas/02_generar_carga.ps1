
# =====================================================
# DAT-20: Generacion de carga concurrente PostgreSQL
# Ingenieria de Datos I
# Issue #79
# =====================================================

param(
    [ValidateRange(10, 300)]
    [int]$Duracion = 90
)

$ErrorActionPreference = "Stop"

$sesiones = @(
    @{ Nodo = "cafeterias-dat17-n1";  Aplicacion = "DAT20_N1_01" },
    @{ Nodo = "cafeterias-dat17-n1";  Aplicacion = "DAT20_N1_02" },
    @{ Nodo = "cafeterias-dat17-n1r"; Aplicacion = "DAT20_N1R_01" },
    @{ Nodo = "cafeterias-dat17-n1r"; Aplicacion = "DAT20_N1R_02" }
)

$trabajos = @()

Write-Host "=== INICIO DE CARGA DAT-20 ==="
Write-Host "Sesiones concurrentes: 4"
Write-Host "Duracion: $Duracion segundos"

try {
    foreach ($sesion in $sesiones) {

        $trabajos += Start-Job -ScriptBlock {

            param($Nodo, $Aplicacion, $Segundos)

            docker exec `
                -e "PGAPPNAME=$Aplicacion" `
                $Nodo `
                psql -X -U dat17 -d dat17_lab `
                -v ON_ERROR_STOP=1 `
                -c "SELECT current_user, pg_backend_pid(), pg_sleep($Segundos);"

            if ($LASTEXITCODE -ne 0) {
                throw "Error en la sesion $Aplicacion"
            }

        } -ArgumentList $sesion.Nodo, $sesion.Aplicacion, $Duracion

        Write-Host "Trabajo iniciado: $($sesion.Aplicacion)"
    }

    Write-Host ""
    Write-Host "Consultar las sesiones desde otra terminal."

    $trabajos | Wait-Job | Out-Null
    $trabajos | Receive-Job

    $fallidos = @(
        $trabajos | Where-Object {
            $_.State -ne "Completed"
        }
    )

    if ($fallidos.Count -gt 0) {
        throw "Una o mas sesiones fallaron."
    }

    Write-Host "=== CARGA FINALIZADA CORRECTAMENTE ==="

}
finally {
    $trabajos | Remove-Job -Force
}
