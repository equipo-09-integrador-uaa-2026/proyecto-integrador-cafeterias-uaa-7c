[CmdletBinding()]
param(
    [string]$Configuracion = "",
    [string]$DirectorioSalida = '',
    [switch]$SoloObjetos
)
if ([string]::IsNullOrWhiteSpace($Configuracion)) {
    $Configuracion = Join-Path -Path $PSScriptRoot -ChildPath "..\configuracion\nodos.example.json"
}
$ErrorActionPreference = 'Stop'

function Invoke-Docker {
    param([string[]]$Argumentos)
    $ErrorActionPreference = 'Continue'
    $salida = @(& docker @Argumentos 2>&1)
    $codigo = $LASTEXITCODE
    [pscustomobject]@{ Codigo = $codigo; Texto = (($salida | ForEach-Object { [string]$_ }) -join "`n").Trim() }
}

function Invoke-Consulta {
    param($Nodo, [string]$Sql, [int]$Timeout)
    # No solicita contrasenas ni modifica configuraciones persistentes.
    $r = Invoke-Docker -Argumentos @('exec','-e',"PGCONNECT_TIMEOUT=$Timeout",'-e','PGOPTIONS=-c default_transaction_read_only=on -c statement_timeout=5000', $Nodo.contenedor,'psql','-X','-w','-q','-A','-t','-v','ON_ERROR_STOP=1','-p',[string]$Nodo.puerto,'-U',$Nodo.usuario,'-d',$Nodo.base_datos,'-c',$Sql)
    if ($r.Codigo -ne 0) { throw "Consulta SQL fallida (codigo $($r.Codigo)): $($r.Texto)" }
    if (-not $r.Texto) { throw 'Consulta SQL sin resultado JSON.' }
    $r.Texto | ConvertFrom-Json
}

function Get-EstadoNodo {
    param($Nodo, [int]$Timeout, [long]$Umbral, [string[]]$Contenedores)
    $r = [ordered]@{
        fecha = (Get-Date).ToString('o'); id = $Nodo.id; laboratorio = $Nodo.laboratorio; contenedor = $Nodo.contenedor
        estado = 'NO CONFIGURADO'; docker_estado = $null; healthcheck = $null; pg_isready = $null; sql = $false
        rol_esperado = $Nodo.rol_esperado; rol = $null; solo_lectura_por_recuperacion = $null; sesion_monitoreo_solo_lectura = $null; inicio_postgresql = $null; tiempo_activo = $null
        procesos_docker = $null; procesos = @(); procesos_resumen = @(); remoto = $Nodo.nodo_remoto; remoto_codigo = $null
        emisores = @(); receptores = @(); wal = $null; retraso_total_bytes = $null; advertencias = @()
    }
    if ($Contenedores -notcontains $Nodo.contenedor) { $r.advertencias += 'Contenedor no encontrado.'; return [pscustomobject]$r }
    $r.estado = 'DEGRADADO'
    $d = Invoke-Docker -Argumentos @('inspect','--format','{{json .State}}',$Nodo.contenedor)
    if ($d.Codigo -ne 0) { $r.advertencias += 'No se pudo inspeccionar el contenedor.'; return [pscustomobject]$r }
    $s = $d.Texto | ConvertFrom-Json
    $r.docker_estado = $s.Status
    $r.healthcheck = if ($s.Health) { $s.Health.Status } else { 'sin-healthcheck' }
    if ($s.Status -ne 'running') { $r.estado = 'NO DISPONIBLE'; $r.advertencias += 'Contenedor no esta en ejecucion.'; return [pscustomobject]$r }
    if ($r.healthcheck -ne 'healthy') { $r.advertencias += "Healthcheck: $($r.healthcheck)" }
    $top = Invoke-Docker -Argumentos @('top',$Nodo.contenedor)
    if ($top.Codigo -eq 0) { $r.procesos_docker = $top.Texto } else { $r.advertencias += 'No se pudo consultar docker top.' }
    $p = Invoke-Docker -Argumentos @('exec',$Nodo.contenedor,'pg_isready','-p',[string]$Nodo.puerto,'-U',$Nodo.usuario,'-d',$Nodo.base_datos,'-t',[string]$Timeout)
    $r.pg_isready = $p.Codigo
    if ($p.Codigo -ne 0) { $r.estado = if ($p.Codigo -in @(1,2)) { 'NO DISPONIBLE' } else { 'DEGRADADO' }; $r.advertencias += "pg_isready local: $($p.Codigo)"; return [pscustomobject]$r }
    if ($Nodo.nodo_remoto) {
        $p = Invoke-Docker -Argumentos @('exec',$Nodo.contenedor,'pg_isready','-h',$Nodo.nodo_remoto,'-p',[string]$Nodo.puerto,'-U',$Nodo.usuario,'-d',$Nodo.base_datos,'-t',[string]$Timeout)
        $r.remoto_codigo = $p.Codigo
        if ($p.Codigo -ne 0) { $r.advertencias += "Conectividad remota: codigo $($p.Codigo)" }
    }
    try {
        # default_transaction_read_only=on protege la sesion de monitoreo.
        # Por ello, el rol efectivo se obtiene de pg_is_in_recovery(), no del modo de esta sesion.
        $sql = @'
SELECT json_build_object('rol',CASE WHEN pg_is_in_recovery() THEN 'replica' ELSE 'primario' END,'solo_lectura_por_recuperacion',pg_is_in_recovery(),'sesion_monitoreo_solo_lectura',current_setting('transaction_read_only'),'inicio',pg_postmaster_start_time(),'activo',(now()-pg_postmaster_start_time())::text);
'@
        $q = Invoke-Consulta -Nodo $Nodo -Sql $sql -Timeout $Timeout
        $r.sql = $true; $r.rol = $q.rol; $r.solo_lectura_por_recuperacion = $q.solo_lectura_por_recuperacion; $r.sesion_monitoreo_solo_lectura = $q.sesion_monitoreo_solo_lectura; $r.inicio_postgresql = $q.inicio; $r.tiempo_activo = $q.activo
        if ($r.rol -ne $Nodo.rol_esperado) { $r.advertencias += "Rol esperado: $($Nodo.rol_esperado); observado: $($r.rol)" }
        $sql = @'
SELECT json_build_object('procesos',COALESCE((SELECT json_agg(p) FROM (SELECT pid,backend_type,state,wait_event_type,wait_event FROM pg_stat_activity WHERE backend_type <> 'client backend' ORDER BY backend_type,pid) p),'[]'::json),'resumen',COALESCE((SELECT json_agg(p) FROM (SELECT backend_type,count(*) AS cantidad FROM pg_stat_activity WHERE backend_type <> 'client backend' GROUP BY backend_type ORDER BY backend_type) p),'[]'::json));
'@
        $q = Invoke-Consulta -Nodo $Nodo -Sql $sql -Timeout $Timeout
        $r.procesos = @($q.procesos); $r.procesos_resumen = @($q.resumen)
        if (-not ($r.procesos.backend_type -contains 'checkpointer')) { $r.advertencias += 'No se observo checkpointer.' }
        if ($r.rol -eq 'primario') {
            $sql = @'
SELECT json_build_object('wal_actual',pg_current_wal_lsn(),'emisores',COALESCE((SELECT json_agg(p) FROM (SELECT pid,application_name,client_addr::text,state,sync_state,sent_lsn,write_lsn,flush_lsn,replay_lsn,pg_wal_lsn_diff(pg_current_wal_lsn(),sent_lsn) AS pendiente_envio_bytes,pg_wal_lsn_diff(sent_lsn,replay_lsn) AS pendiente_aplicacion_bytes,pg_wal_lsn_diff(pg_current_wal_lsn(),replay_lsn) AS retraso_total_bytes FROM pg_stat_replication) p),'[]'::json));
'@
        $q = Invoke-Consulta -Nodo $Nodo -Sql $sql -Timeout $Timeout
            $r.wal = [pscustomobject]@{ actual = $q.wal_actual }; $r.emisores = @($q.emisores)
            $lags = @($r.emisores | Where-Object { $null -ne $_.retraso_total_bytes } | ForEach-Object { [long]$_.retraso_total_bytes })
            if ($lags.Count -gt 0) { $r.retraso_total_bytes = ($lags | Measure-Object -Maximum).Maximum }
            if ($Nodo.replicacion_esperada) {
                if (-not ($r.procesos.backend_type -contains 'walsender')) { $r.advertencias += 'No se observo walsender.' }
                if ($r.emisores.Count -eq 0 -or @($r.emisores | Where-Object { $_.state -ne 'streaming' }).Count -gt 0) { $r.advertencias += 'Emisor WAL ausente o fuera de streaming.' }
                if ($null -eq $r.retraso_total_bytes -or $lags.Count -ne $r.emisores.Count) { $r.advertencias += 'Retraso total WAL no disponible.' }
                elseif ($r.retraso_total_bytes -gt $Umbral) { $r.advertencias += 'Retraso total WAL supera el umbral.' }
            }
        } else {
            $sql = @'
SELECT json_build_object('recibido',pg_last_wal_receive_lsn(),'aplicado',pg_last_wal_replay_lsn(),'pendiente_aplicacion_bytes',pg_wal_lsn_diff(pg_last_wal_receive_lsn(),pg_last_wal_replay_lsn()),'receptores',COALESCE((SELECT json_agg(p) FROM (SELECT pid,status,sender_host,sender_port,received_tli,written_lsn,flushed_lsn,last_msg_receipt_time FROM pg_stat_wal_receiver) p),'[]'::json));
'@
        $q = Invoke-Consulta -Nodo $Nodo -Sql $sql -Timeout $Timeout
            $r.wal = [pscustomobject]@{ recibido = $q.recibido; aplicado = $q.aplicado; pendiente_aplicacion_bytes = $q.pendiente_aplicacion_bytes }; $r.receptores = @($q.receptores)
            if ($Nodo.replicacion_esperada) {
                if (-not ($r.procesos.backend_type -contains 'walreceiver')) { $r.advertencias += 'No se observo walreceiver.' }
                if ($r.receptores.Count -eq 0 -or @($r.receptores | Where-Object { $_.status -ne 'streaming' -or ($Nodo.nodo_remoto -and $_.sender_host -ne $Nodo.nodo_remoto) }).Count -gt 0) { $r.advertencias += 'Receptor WAL ausente, fuera de streaming o con origen inesperado.' }
                if ($null -eq $q.pendiente_aplicacion_bytes) { $r.advertencias += 'Pendiente de aplicacion WAL no disponible.' }
                elseif ([long]$q.pendiente_aplicacion_bytes -gt $Umbral) { $r.advertencias += 'Pendiente de aplicacion WAL supera el umbral.' }
            }
        }
    } catch { $r.advertencias += $_.Exception.Message }
    if ($r.advertencias.Count -eq 0) { $r.estado = 'SALUDABLE' }
    [pscustomobject]$r
}

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw 'Docker CLI no disponible.' }
$config = Get-Content -LiteralPath $Configuracion -Raw | ConvertFrom-Json
if (@($config.nodos).Count -eq 0) { throw 'No hay nodos configurados.' }
$timeout = [int]$config.configuracion.timeout_conexion_segundos
$umbral = [long]$config.configuracion.umbral_retraso_wal_bytes
if ($timeout -lt 1 -or $umbral -lt 0) { throw 'Timeout o umbral invalido.' }
$lista = Invoke-Docker -Argumentos @('ps','-a','--format','{{.Names}}')
if ($lista.Codigo -ne 0) { throw 'Docker no responde; no se puede determinar el estado de los nodos.' }
$nombres = @($lista.Texto -split '\r?\n')
$resultados = @(foreach ($nodo in $config.nodos) { Get-EstadoNodo $nodo $timeout $umbral $nombres })
if ($DirectorioSalida) {
    New-Item -ItemType Directory -Force -Path $DirectorioSalida | Out-Null
    $marca = Get-Date -Format 'yyyyMMdd_HHmmss_fff'
    ConvertTo-Json -InputObject $resultados -Depth 12 | Set-Content -LiteralPath (Join-Path $DirectorioSalida "monitoreo_$marca.json") -Encoding UTF8
    $resultados | Select-Object fecha,id,laboratorio,contenedor,estado,docker_estado,healthcheck,pg_isready,sql,rol_esperado,rol,solo_lectura_por_recuperacion,remoto,remoto_codigo,retraso_total_bytes,@{n='advertencias';e={$_.advertencias -join '; '}} | Export-Csv -LiteralPath (Join-Path $DirectorioSalida "monitoreo_$marca.csv") -NoTypeInformation -Encoding UTF8
}
if ($SoloObjetos) { $resultados; return }
Write-Host '===== DAT-19: MONITOREO POSTGRESQL ====='
$resultados | Format-Table id,estado,docker_estado,healthcheck,rol,remoto_codigo -AutoSize
foreach ($r in $resultados) {
    Write-Host "`n===== $($r.id) | $($r.fecha) ====="
    $r | Select-Object estado,pg_isready,sql,rol,solo_lectura_por_recuperacion,inicio_postgresql,tiempo_activo,remoto,remoto_codigo,retraso_total_bytes | Format-List
    if ($r.procesos_docker) { Write-Host $r.procesos_docker }
    $r.procesos | Format-Table -AutoSize
    $r.procesos_resumen | Format-Table -AutoSize
    $r.emisores | Format-Table -AutoSize
    $r.receptores | Format-Table -AutoSize
    if ($r.wal) { $r.wal | Format-List }
    foreach ($a in $r.advertencias) { Write-Host "[AVISO] $a" }
}
if ($DirectorioSalida) { Write-Host "Reportes guardados en: $DirectorioSalida" }
