# DAT-18 - Issue #69. Validacion final de solo lectura.
# Ejecutar despues de la recuperacion, registro 4 y revocacion de permisos.
$ErrorActionPreference = 'Stop'
$primary = 'cafeterias-dat18-n1r'
$standby = 'cafeterias-dat18-n1'
$script:passed = 0
$script:failed = 0
function Get-Sql {
    param([string]$Node, [string]$Sql)
    $result = & docker exec $Node psql -X -w -q -A -t -v ON_ERROR_STOP=1 -U dat18 -d dat18_lab -c $Sql
    if ($LASTEXITCODE -ne 0) { throw "Error SQL en $Node (codigo $LASTEXITCODE)" }
    return (($result -join "`n").Trim())
}
function Get-Health {
    param([string]$Node)
    $result = & docker inspect --format '{{.State.Status}}/{{if .State.Health}}{{.State.Health.Status}}{{else}}sin healthcheck{{end}}' $Node
    if ($LASTEXITCODE -ne 0) { throw "Error al inspeccionar $Node" }
    return (($result -join "`n").Trim())
}
function Test-Value {
    param([string]$Name, [string]$Expected, [scriptblock]$Query)
    try {
        $actual = & $Query
        if ([string]$actual -ceq $Expected) {
            $script:passed++
            Write-Host "[OK] $Name" -ForegroundColor Green
        } else {
            $script:failed++
            Write-Host "[FALLO] $Name | esperado: $Expected | obtenido: $actual" -ForegroundColor Red
        }
    } catch {
        $script:failed++
        Write-Host "[FALLO] $Name | $_" -ForegroundColor Red
    }
}
$expectedRows = "1:Registro inicial A|2:Registro inicial B|3:Registro creado despues del failover|4:Registro creado despues de la recuperacion"
$rowsSql = "SELECT COALESCE(string_agg(id::text || ':' || descripcion, '|' ORDER BY id),'') FROM public.prueba_resincronizacion_dat18;"
$fullRowsSql = "SELECT COALESCE(jsonb_agg(jsonb_build_array(id,descripcion,extract(epoch FROM creado_en)) ORDER BY id)::text,'[]') FROM public.prueba_resincronizacion_dat18;"
$roleSql = @'
SELECT (count(*) = 2 AND COALESCE(bool_and(CASE
 WHEN rolname = 'dat18_replica' THEN rolcanlogin AND rolreplication AND NOT rolsuper
 WHEN rolname = 'dat18_rewind' THEN NOT rolcanlogin AND NOT rolreplication AND NOT rolsuper
 ELSE false END),false))::int
FROM pg_roles WHERE rolname IN ('dat18_replica','dat18_rewind');
'@
$privSql = @'
SELECT (count(*) = 4 AND count(*) FILTER (WHERE has_function_privilege('dat18_rewind',p.oid,'EXECUTE')) = 0)::int
FROM pg_proc p WHERE p.oid IN (
 'pg_catalog.pg_ls_dir(text,boolean,boolean)'::regprocedure,
 'pg_catalog.pg_stat_file(text,boolean)'::regprocedure,
 'pg_catalog.pg_read_binary_file(text)'::regprocedure,
 'pg_catalog.pg_read_binary_file(text,bigint,bigint,boolean)'::regprocedure);
'@
Write-Host '===== DAT-18: VERIFICACION DE RESINCRONIZACION =====' -ForegroundColor Cyan
Test-Value 'N1-R activo y saludable' 'running/healthy' { Get-Health $primary }
Test-Value 'N1 activo y saludable' 'running/healthy' { Get-Health $standby }
Test-Value 'N1-R es primario' '0' { Get-Sql $primary 'SELECT pg_is_in_recovery()::int;' }
Test-Value 'N1 esta en recuperacion' '1' { Get-Sql $standby 'SELECT pg_is_in_recovery()::int;' }
Test-Value 'N1-R permite escritura' 'off' { Get-Sql $primary 'SHOW transaction_read_only;' }
Test-Value 'N1 es de solo lectura' 'on' { Get-Sql $standby 'SHOW transaction_read_only;' }
Test-Value 'Identificador de cluster coincide' '1' {
    $a = Get-Sql $primary 'SELECT system_identifier FROM pg_control_system();'
    $b = Get-Sql $standby 'SELECT system_identifier FROM pg_control_system();'
    if ($a -match '^\d+$' -and $a -ceq $b) { '1' } else { '0' }
}
Test-Value 'Primario en timeline 2' '2' { Get-Sql $primary 'SELECT timeline_id FROM pg_control_checkpoint();' }
Test-Value 'Emisor N1-R: streaming asincrono hacia N1' '1' { Get-Sql $primary "SELECT (count(*) = 1)::int FROM pg_stat_replication WHERE application_name='n1' AND state='streaming' AND sync_state='async';" }
Test-Value 'Receptor N1: streaming desde n1r, timeline 2' '1' { Get-Sql $standby "SELECT (count(*) = 1)::int FROM pg_stat_wal_receiver WHERE status='streaming' AND sender_host='n1r' AND sender_port=5432 AND received_tli=2;" }
Test-Value 'N1-R contiene los cuatro registros esperados' $expectedRows { Get-Sql $primary $rowsSql }
Test-Value 'N1 contiene los cuatro registros esperados' $expectedRows { Get-Sql $standby $rowsSql }
Test-Value 'Registros completos y fechas coinciden' '1' {
    $a = Get-Sql $primary $fullRowsSql
    $b = Get-Sql $standby $fullRowsSql
    if ($a -ne '[]' -and $a -ceq $b) { '1' } else { '0' }
}
Test-Value 'Registro 5 ausente en N1-R' '0' { Get-Sql $primary 'SELECT count(*) FROM public.prueba_resincronizacion_dat18 WHERE id=5;' }
Test-Value 'Registro 5 ausente en N1' '0' { Get-Sql $standby 'SELECT count(*) FROM public.prueba_resincronizacion_dat18 WHERE id=5;' }
Test-Value 'Atributos de usuarios correctos en N1-R' '1' { Get-Sql $primary $roleSql }
Test-Value 'Atributos de usuarios correctos en N1' '1' { Get-Sql $standby $roleSql }
Test-Value 'Cuatro permisos especiales revocados en N1-R' '1' { Get-Sql $primary $privSql }
Test-Value 'Cuatro permisos especiales revocados en N1' '1' { Get-Sql $standby $privSql }
Test-Value 'Replica alcanza WAL de referencia del primario' '1' {
    $target = Get-Sql $primary 'SELECT pg_current_wal_lsn();'
    if ($target -notmatch '^[0-9A-Fa-f]+/[0-9A-Fa-f]+$') { throw 'LSN de referencia invalido' }
    $reached = '0'
    for ($i = 0; $i -lt 10; $i++) {
        $reached = Get-Sql $standby "SELECT COALESCE(pg_last_wal_replay_lsn() >= '$target'::pg_lsn,false)::int;"
        if ($reached -eq '1') { break }
        if ($i -lt 9) { Start-Sleep -Seconds 1 }
    }
    $reached
}
Write-Host "`n===== RESULTADO ====="
Write-Host "Verificaciones aprobadas: $script:passed"
Write-Host "Verificaciones fallidas: $script:failed"
if ($script:failed -eq 0 -and $script:passed -eq 20) {
    Write-Host 'PRUEBA APROBADA: resincronizacion DAT-18 verificada.' -ForegroundColor Green
    exit 0
}
Write-Host 'PRUEBA FALLIDA: revisar verificaciones DAT-18.' -ForegroundColor Red
exit 1
