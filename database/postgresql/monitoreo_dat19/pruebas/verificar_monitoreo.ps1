[CmdletBinding()]
param(
    [ValidateSet('Normal','RedInterrumpida','ReplicaDetenida')]
    [string]$Escenario = 'Normal',
    [string]$DirectorioSalida = ''
)
$ErrorActionPreference = 'Stop'
$monitor = Join-Path $PSScriptRoot '..\scripts\monitorear_nodos.ps1'
$script:aprobadas = 0
$script:fallidas = 0
function Verificar {
    param([string]$Nombre, [bool]$Condicion)
    if ($Condicion) { $script:aprobadas++; Write-Host "[OK] $Nombre" -ForegroundColor Green }
    else { $script:fallidas++; Write-Host "[FALLO] $Nombre" -ForegroundColor Red }
}
Write-Host "===== DAT-19: VERIFICACION $Escenario ====="
Write-Host (Get-Date -Format o)
try {
    $parametros = @{ SoloObjetos = $true }
    if ($DirectorioSalida) { $parametros.DirectorioSalida = $DirectorioSalida }
    $resultados = @(& $monitor @parametros)
    Verificar 'Tres nodos registrados' ($resultados.Count -eq 3)
    foreach ($id in @('DAT17-N1','DAT17-N1R','DAT16-N1')) {
        Verificar "Identificador unico: $id" (@($resultados | Where-Object id -eq $id).Count -eq 1)
    }
    $p = $resultados | Where-Object id -eq 'DAT17-N1' | Select-Object -First 1
    $r = $resultados | Where-Object id -eq 'DAT17-N1R' | Select-Object -First 1
    $d = $resultados | Where-Object id -eq 'DAT16-N1' | Select-Object -First 1
    if (-not $p -or -not $r -or -not $d) { throw 'Faltan nodos requeridos.' }
    Verificar 'Fechas registradas' (@($resultados | Where-Object { -not $_.fecha }).Count -eq 0)
    Verificar 'DAT16-N1 no disponible' ($d.estado -eq 'NO DISPONIBLE')
    Verificar 'DAT16-N1 detenido' ($d.docker_estado -eq 'exited')
    Verificar 'Sin consulta SQL en DAT16-N1' (($d.sql -eq $false) -and ($null -eq $d.pg_isready) -and ($null -eq $d.rol))
    Verificar 'Primario en ejecucion' ($p.docker_estado -eq 'running')
    Verificar 'Primario disponible localmente' (($null -ne $p.pg_isready) -and ($p.pg_isready -eq 0) -and ($p.sql -eq $true))
    Verificar 'Rol primario conservado' (($p.rol -eq 'primario') -and ($p.solo_lectura_por_recuperacion -eq $false))
    Verificar 'Sesion de monitoreo primario solo lectura' ($p.sesion_monitoreo_solo_lectura -eq 'on')
    Verificar 'Procesos Docker primario registrados' (-not [string]::IsNullOrWhiteSpace($p.procesos_docker))
    Verificar 'Checkpointer primario registrado' ($p.procesos.backend_type -contains 'checkpointer')
    Verificar 'WAL actual primario registrado' (-not [string]::IsNullOrWhiteSpace($p.wal.actual))
    if ($Escenario -ne 'ReplicaDetenida') {
        Verificar 'Replica en ejecucion' ($r.docker_estado -eq 'running')
        Verificar 'Replica disponible localmente' (($null -ne $r.pg_isready) -and ($r.pg_isready -eq 0) -and ($r.sql -eq $true))
        Verificar 'Rol replica conservado' (($r.rol -eq 'replica') -and ($r.solo_lectura_por_recuperacion -eq $true))
        Verificar 'Sesion de monitoreo replica solo lectura' ($r.sesion_monitoreo_solo_lectura -eq 'on')
        Verificar 'Procesos Docker replica registrados' (-not [string]::IsNullOrWhiteSpace($r.procesos_docker))
        Verificar 'Checkpointer replica registrado' ($r.procesos.backend_type -contains 'checkpointer')
        Verificar 'Proceso startup registrado' ($r.procesos.backend_type -contains 'startup')
    }
    switch ($Escenario) {
        'Normal' {
            Verificar 'Primario saludable' ($p.estado -eq 'SALUDABLE')
            Verificar 'Replica saludable' ($r.estado -eq 'SALUDABLE')
            Verificar 'Healthchecks saludables' (($p.healthcheck -eq 'healthy') -and ($r.healthcheck -eq 'healthy'))
            Verificar 'Conectividad bidireccional' (($null -ne $p.remoto_codigo) -and ($p.remoto_codigo -eq 0) -and ($null -ne $r.remoto_codigo) -and ($r.remoto_codigo -eq 0))
            Verificar 'Proceso walsender presente' ($p.procesos.backend_type -contains 'walsender')
            Verificar 'Proceso walreceiver presente' ($r.procesos.backend_type -contains 'walreceiver')
            Verificar 'Emisor streaming asincrono' (@($p.emisores | Where-Object { $_.state -eq 'streaming' -and $_.sync_state -eq 'async' }).Count -eq 1)
            Verificar 'Receptor streaming desde n1' (@($r.receptores | Where-Object { $_.status -eq 'streaming' -and $_.sender_host -eq 'n1' }).Count -eq 1)
            Verificar 'Retraso total conocido' ($null -ne $p.retraso_total_bytes)
            Verificar 'WAL recibido y aplicado conocidos' (($null -ne $r.wal.recibido) -and ($null -ne $r.wal.aplicado) -and ($null -ne $r.wal.pendiente_aplicacion_bytes))
            Verificar 'Sin advertencias en nodos activos' ((@($p.advertencias).Count -eq 0) -and (@($r.advertencias).Count -eq 0))
        }
        'RedInterrumpida' {
            Verificar 'Primario degradado' ($p.estado -eq 'DEGRADADO')
            Verificar 'Replica degradada' ($r.estado -eq 'DEGRADADO')
            Verificar 'Conectividad remota fallida en ambos' (($null -ne $p.remoto_codigo) -and ($p.remoto_codigo -ne 0) -and ($null -ne $r.remoto_codigo) -and ($r.remoto_codigo -ne 0))
            Verificar 'Sin emisores activos' (@($p.emisores).Count -eq 0)
            Verificar 'Sin receptores activos' (@($r.receptores).Count -eq 0)
            Verificar 'Retraso total desconocido' ($null -eq $p.retraso_total_bytes)
            Verificar 'Advertencias en ambos nodos' ((@($p.advertencias).Count -gt 0) -and (@($r.advertencias).Count -gt 0))
        }
        'ReplicaDetenida' {
            Verificar 'Primario degradado' ($p.estado -eq 'DEGRADADO')
            Verificar 'Replica no disponible' ($r.estado -eq 'NO DISPONIBLE')
            Verificar 'Replica detenida' ($r.docker_estado -eq 'exited')
            Verificar 'Sin consulta SQL en replica' (($r.sql -eq $false) -and ($null -eq $r.pg_isready) -and ($null -eq $r.rol))
            Verificar 'Conectividad hacia replica fallida' (($null -ne $p.remoto_codigo) -and ($p.remoto_codigo -ne 0))
            Verificar 'Sin emisores activos' (@($p.emisores).Count -eq 0)
            Verificar 'Retraso total desconocido' ($null -eq $p.retraso_total_bytes)
        }
    }
} catch {
    $script:fallidas++
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
}
Write-Host "`nAprobadas: $script:aprobadas | Fallidas: $script:fallidas"
if ($script:fallidas -gt 0) { exit 1 }
exit 0
