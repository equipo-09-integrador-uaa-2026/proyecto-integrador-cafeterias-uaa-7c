# DAT-18 - Issue #69. Diagnostico de solo lectura.
$ErrorActionPreference = 'Stop'
$nodes = @('cafeterias-dat18-n1', 'cafeterias-dat18-n1r')
$failed = $false
function Invoke-Dat18Query {
    param([string]$Node, [string]$Sql)
    & docker exec $Node psql -X -w -P pager=off -v ON_ERROR_STOP=1 -U dat18 -d dat18_lab -c $Sql
    if ($LASTEXITCODE -ne 0) { throw "Error SQL en $Node (codigo $LASTEXITCODE)" }
}
foreach ($node in $nodes) {
    Write-Host "`n===== $node =====" -ForegroundColor Cyan
    try {
        $status = & docker inspect --format '{{.State.Status}}' $node
        if ($LASTEXITCODE -ne 0) { throw "No se pudo inspeccionar $node" }
        & docker inspect --format '{{.State.Status}} / {{if .State.Health}}{{.State.Health.Status}}{{else}}sin healthcheck{{end}}' $node
        if ($LASTEXITCODE -ne 0) { throw 'Error al consultar estado' }
        if ($status -ne 'running') { Write-Host 'Nodo no activo: consultas omitidas.'; continue }
        Invoke-Dat18Query $node @'
SELECT current_database(), current_user, pg_is_in_recovery() AS en_recuperacion,
       current_setting('transaction_read_only') AS solo_lectura;
SELECT system_identifier FROM pg_control_system();
SELECT timeline_id, prev_timeline_id FROM pg_control_checkpoint();
SELECT CASE WHEN NOT pg_is_in_recovery() THEN pg_current_wal_lsn() END AS wal_primario,
       pg_last_wal_receive_lsn() AS wal_recibido,
       pg_last_wal_replay_lsn() AS wal_aplicado;
SELECT application_name, client_addr, state, sync_state, sent_lsn, replay_lsn
FROM pg_stat_replication;
SELECT status, sender_host, sender_port, received_tli, written_lsn, flushed_lsn
FROM pg_stat_wal_receiver;
'@
        $exists = & docker exec $node psql -X -w -At -v ON_ERROR_STOP=1 -U dat18 -d dat18_lab -c "SELECT (to_regclass('public.prueba_resincronizacion_dat18') IS NOT NULL)::int;"
        if ($LASTEXITCODE -ne 0) { throw 'Error al consultar existencia de tabla' }
        if ($exists -eq '1') {
            Invoke-Dat18Query $node 'SELECT * FROM public.prueba_resincronizacion_dat18 ORDER BY id;'
        } else { Write-Host 'Tabla de prueba aun no creada.' }
        Invoke-Dat18Query $node "SELECT rolname, rolcanlogin, rolreplication, rolsuper FROM pg_roles WHERE rolname IN ('dat18_replica','dat18_rewind') ORDER BY rolname;"
    } catch { Write-Host "ERROR: $_" -ForegroundColor Red; $failed = $true }
}
if ($failed) { exit 1 }
exit 0
