# DAT-21: Ejecucion de cargas progresivas M02-M05.
# Verifica la sincronizacion antes de cada medicion.

$ErrorActionPreference = "Stop"

$Etapas = @(
    @{ Medicion = "M02"; Total = 25000 },
    @{ Medicion = "M03"; Total = 50000 },
    @{ Medicion = "M04"; Total = 75000 },
    @{ Medicion = "M05"; Total = 100000 }
)

foreach ($Etapa in $Etapas) {

    $Medicion = $Etapa.Medicion
    $Total = $Etapa.Total

    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "DAT-21: ETAPA $Medicion" -ForegroundColor Cyan
    Write-Host "Total esperado: $Total registros"
    Write-Host "========================================"

    # Ejecutar carga progresiva.
    & "$PSScriptRoot/06_ejecutar_carga.ps1" -Medicion $Medicion

    Write-Host "`nVerificando replicacion..." -ForegroundColor Cyan

    $Sincronizado = $false

    for ($Intento = 1; $Intento -le 30; $Intento++) {

        $Estado = docker exec cafeterias-dat17-n1 psql `
            -X -q -t -A `
            -U dat17 -d dat17_lab `
            -v ON_ERROR_STOP=1 `
            -c "SELECT COUNT(*) FROM pg_stat_replication WHERE state = 'streaming' AND sync_state = 'async' AND pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) = 0;"

        if ($LASTEXITCODE -ne 0) {
            throw "Error consultando estado de replicacion."
        }

        $RegistrosReplica = docker exec cafeterias-dat17-n1r psql `
            -X -q -t -A `
            -U dat17 -d dat17_lab `
            -v ON_ERROR_STOP=1 `
            -c "SELECT COUNT(*) FROM dat21_lab.eventos_sinteticos;"

        if ($LASTEXITCODE -ne 0) {
            throw "Error consultando registros de replica."
        }

        if ([long]$Estado -eq 1 -and
            [long]$RegistrosReplica -eq $Total) {

            $Sincronizado = $true
            break
        }

        Start-Sleep -Seconds 2
    }

    if (-not $Sincronizado) {
        throw "No se confirmo la sincronizacion de $Medicion."
    }

    Write-Host "Replica sincronizada: $RegistrosReplica registros" -ForegroundColor Green

    docker exec cafeterias-dat17-n1 psql `
        -U dat17 -d dat17_lab `
        -v ON_ERROR_STOP=1 `
        -c "SELECT state, sync_state, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS retraso_bytes FROM pg_stat_replication;"

    if ($LASTEXITCODE -ne 0) {
        throw "Error verificando WAL."
    }

    # Ejecutar mediciones de almacenamiento.
    & "$PSScriptRoot/05_ejecutar_mediciones.ps1" -Medicion $Medicion

    Write-Host "`nETAPA $Medicion COMPLETADA" -ForegroundColor Green

    if ($Medicion -ne "M05") {
        Read-Host "Guarda las evidencias de esta etapa y presiona Enter para continuar"
    }
}

Write-Host "`nSERIE EXPERIMENTAL COMPLETADA" -ForegroundColor Green