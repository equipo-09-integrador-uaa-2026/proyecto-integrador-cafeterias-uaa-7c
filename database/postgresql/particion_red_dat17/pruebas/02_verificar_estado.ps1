
# =====================================================
# DAT-17: Verificacion del estado de los nodos
# Ingenieria de Datos I
# Segunda entrega
#
# Solo realiza consultas. No modifica datos.
# =====================================================

$ErrorActionPreference = "Stop"

function Invoke-Consulta {
    param(
        [string]$Contenedor,
        [string]$Consulta
    )

    docker exec $Contenedor `
        psql -X -v ON_ERROR_STOP=1 `
        -U dat17 -d dat17_lab `
        -c $Consulta

    if ($LASTEXITCODE -ne 0) {
        throw "Error al consultar $Contenedor."
    }
}

Write-Host "`n=== DAT-17: ESTADO DE LOS NODOS ==="

docker compose ps -a

if ($LASTEXITCODE -ne 0) {
    throw "Error al consultar los contenedores."
}

Write-Host "`n=== N1: ROL DEL PRIMARIO ==="

Invoke-Consulta `
    "cafeterias-dat17-n1" `
    "SELECT pg_is_in_recovery();"

Write-Host "`n=== N1: MODO DE ESCRITURA ==="

Invoke-Consulta `
    "cafeterias-dat17-n1" `
    "SHOW transaction_read_only;"

Write-Host "`n=== N1: ESTADO DE REPLICACION ==="

Invoke-Consulta `
    "cafeterias-dat17-n1" `
    "SELECT application_name, state, sync_state FROM pg_stat_replication;"

Write-Host "`n=== N1: REGISTROS ==="

Invoke-Consulta `
    "cafeterias-dat17-n1" `
    "SELECT * FROM prueba_particion_dat17 ORDER BY id;"

Write-Host "`n=== N1: POSICION WAL ==="

Invoke-Consulta `
    "cafeterias-dat17-n1" `
    "SELECT pg_current_wal_lsn();"

Write-Host "`n=== N1-R: ROL DE LA REPLICA ==="

Invoke-Consulta `
    "cafeterias-dat17-n1r" `
    "SELECT pg_is_in_recovery();"

Write-Host "`n=== N1-R: MODO DE LECTURA ==="

Invoke-Consulta `
    "cafeterias-dat17-n1r" `
    "SHOW transaction_read_only;"

Write-Host "`n=== N1-R: RECEPCION WAL ==="

Invoke-Consulta `
    "cafeterias-dat17-n1r" `
    "SELECT status, sender_host, sender_port FROM pg_stat_wal_receiver;"

Write-Host "`n=== N1-R: REGISTROS ==="

Invoke-Consulta `
    "cafeterias-dat17-n1r" `
    "SELECT * FROM prueba_particion_dat17 ORDER BY id;"

Write-Host "`n=== N1-R: POSICIONES WAL ==="

Invoke-Consulta `
    "cafeterias-dat17-n1r" `
    "SELECT pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn();"

Write-Host "`n=== VERIFICACION FINALIZADA ==="
