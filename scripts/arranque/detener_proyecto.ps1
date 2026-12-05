# INT-07 / Issue #240. Detencion controlada, sin eliminar recursos.
[CmdletBinding()]
param(
    [switch]$SoloDiagnostico,
    [ValidateRange(0,300)][int]$EsperaAplicaciones = 30,
    [ValidateRange(10,180)][int]$EsperaDocker = 60
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'comun.ps1')
. (Join-Path $PSScriptRoot 'aplicaciones.ps1')
. (Join-Path $PSScriptRoot 'estado_int07.ps1')
. (Join-Path $PSScriptRoot 'docker_int07.ps1')

function Get-Int07AplicacionesActivas {
    param($Estado,[int]$PuertoDockerGestionado=0)
    foreach ($registro in @($Estado.Procesos)) {
        if (Test-Int07ProcesoRegistrado $registro) {
            "Proceso gestionado: $($registro.Servicio), PID $($registro.Pid). Cerrar su consola con Ctrl+C."
        }
    }
    foreach ($puerto in @($Estado.PuertosObservados | Sort-Object -Unique)) {
        if ([int]$puerto -eq $PuertoDockerGestionado) { continue }
        if (@(Get-Int07Escuchas -Puerto ([int]$puerto)).Count -gt 0) {
            "Puerto $puerto ocupado. No se detendra su proceso automaticamente."
        }
    }
}

Write-Host '=== CAFETERIAS UAA - INT-07 / DETENCION CONTROLADA ==='
$lock = $null
try {
    $config = Get-Int07Configuracion
    $directorio = Get-Int07RutaEstado $config.Raiz
    $rutaEstado = Join-Path $directorio 'estado.json'
    if (-not (Test-Path -LiteralPath $directorio -PathType Container)) {
        Write-Host 'No existe registro de servicios gestionados. No se detendra ningun servicio.'
        exit 0
    }
    $lock = [IO.File]::Open((Join-Path $directorio 'gestion.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    if (-not (Test-Path -LiteralPath $rutaEstado -PathType Leaf)) {
        Write-Host 'No existe estado.json. No se detendra ningun servicio.'
        exit 0
    }
    $estado = Read-Int07Estado $rutaEstado
    if ($estado.Version -ne 1 -or $estado.Raiz -ne $config.Raiz -or
        -not $estado.PSObject.Properties['Contenedores'] -or -not $estado.PSObject.Properties['Procesos']) {
        throw 'Registro local incompatible. No se detendra ningun servicio.'
    }
    $estado.Contenedores = @($estado.Contenedores | Where-Object { $null -ne $_ })
    $estado.Procesos = @($estado.Procesos | Where-Object { $null -ne $_ })
    if ($estado.Contenedores.Count -eq 0 -and $estado.Procesos.Count -eq 0) {
        Write-Host 'No hay servicios gestionados. Se conservaran los servicios preexistentes.'
        exit 0
    }
    if (@(@($estado.Contenedores) + @($estado.Procesos) | Where-Object Gestion -ne 'iniciado').Count -gt 0) {
        throw 'Hay registros pendientes o desconocidos. Conciliar manualmente antes de detener.'
    }
    if (-not $estado.PSObject.Properties['PuertosObservados']) {
        throw 'Registro anterior sin puertos observados. Revisar manualmente; no se detendran servicios.'
    }
    foreach ($puerto in @($estado.PuertosObservados) + @($estado.Procesos | ForEach-Object { $_.Puerto })) {
        if ("$puerto" -notmatch '^\d{1,5}$' -or [int]$puerto -lt 1 -or [int]$puerto -gt 65535) { throw 'Puerto invalido en registro.' }
    }
    if (@($estado.PuertosObservados).Count -eq 0) { throw 'Registro sin puertos de aplicaciones.' }
    foreach ($proc in $estado.Procesos) {
        if ($proc.Servicio -notin @('FastAPI','Flutter','FastAPI-Puente') -or "$($proc.Pid)" -notmatch '^\d+$' -or [int]$proc.Pid -le 0 -or -not $proc.InicioUtc -or $proc.Puerto -notin $estado.PuertosObservados) { throw 'Registro de proceso invalido.' }
    }
    if (-not (Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue)) { throw 'No se pueden verificar los puertos.' }
    if ($estado.Contenedores.Count -gt 0 -and -not (Test-Int07Docker)) { throw 'Docker Engine no disponible.' }
    $autorizados = @($config.Nodos) + @($config.Mongo)
    $orden = @('FastAPI-Docker','MongoDB','N1-R','N3','N2','N1','N0')
    $plan = @()
    $infra = if ($estado.Contenedores.Count -gt 0) { @(Get-Int07Contenedores -Config $config) } else { @() }
    $puertoDockerGestionado = 0
    foreach ($registro in $estado.Contenedores) {
        if ($registro.Servicio -eq 'FastAPI-Docker') {
            $api = Get-Int07DockerApi
            if (-not $api -or $registro.Nombre -ne $api.Nombre -or $registro.Id -ne $api.Id -or
                $registro.Inicio -ne $api.Inicio -or $registro.Puerto -ne $api.Puerto -or
                $api.Puerto -notin $estado.PuertosObservados -or $api.Estado -notin @('running','exited')) {
                throw 'Identidad Docker API no confirmada; no se detendran servicios.'
            }
            if ($api.Estado -eq 'running') { $puertoDockerGestionado = $api.Puerto }
            $plan += [pscustomobject]@{ Servicio=$registro.Servicio; Estado=$api.Estado; Registro=$registro }
            continue
        }
        $def = @($autorizados | Where-Object { $_.Servicio -eq $registro.Servicio -and $_.Nombre -eq $registro.Nombre })
        if ($def.Count -ne 1 -or $registro.Id -notmatch '^[a-f0-9]{64}$' -or -not $registro.Inicio) { throw 'Registro de contenedor no autorizado.' }
        $item = $infra | Where-Object Servicio -eq $registro.Servicio
        if (-not $item -or $item.Volumen -ne 'correcto') { throw "Montaje no confirmado: $($registro.Servicio)." }
        $identidad = Get-Int07IdentidadContenedor $registro.Nombre
        if ($identidad.Id -ne $registro.Id -or $identidad.Inicio -ne $registro.Inicio -or $identidad.Estado -notin @('running','exited')) {
            throw "Identidad o inicio cambiaron: $($registro.Servicio). No se detendra automaticamente."
        }
        $plan += [pscustomobject]@{ Servicio=$registro.Servicio; Estado=$identidad.Estado; Registro=$registro }
    }
    if (@($plan | Group-Object Servicio | Where-Object Count -gt 1).Count -gt 0) { throw 'Registros duplicados; revisar manualmente.' }
    # Una API Docker preexistente puede usar las bases aunque su puerto no responda.
    if (@($plan | Where-Object { $_.Servicio -in @('N0','N1','N2','N3') -and $_.Estado -eq 'running' }).Count -gt 0) {
        $apiExterna = Get-Int07DockerApi
        if ($apiExterna -and $apiExterna.Estado -eq 'running' -and @($plan | Where-Object Servicio -eq 'FastAPI-Docker').Count -eq 0) {
            throw 'FastAPI Docker preexistente activa. No se detendran sus bases.'
        }
    }
    # No cortar el primario de una replica activa que no gestionamos.
    if (@($plan | Where-Object { $_.Servicio -eq 'N1' -and $_.Estado -eq 'running' }).Count -gt 0 -and
        @($infra | Where-Object { $_.Servicio -eq 'N1-R' -and $_.Estado -eq 'running' }).Count -gt 0 -and
        @($plan | Where-Object Servicio -eq 'N1-R').Count -eq 0) {
        throw 'N1-R esta activa y es preexistente. No se detendra su primario N1.'
    }
    if (@($plan | Where-Object { $_.Servicio -ne 'FastAPI-Docker' -and $_.Estado -eq 'running' }).Count -gt 0) {
        $estado.PuertosObservados = @($estado.PuertosObservados + @(8000,8443,8081,8082) | Sort-Object -Unique)
    }
    $plan | Select-Object Servicio,Estado | Format-Table -AutoSize | Out-Host
    $activas = @(Get-Int07AplicacionesActivas $estado -PuertoDockerGestionado $puertoDockerGestionado)
    foreach ($mensaje in $activas) { Write-Host "[AVISO] $mensaje" }
    if ($SoloDiagnostico) {
        Write-Host 'SOLO DIAGNOSTICO: no se detuvieron servicios ni se modifico estado.json.'
        if ($activas.Count -gt 0) { exit 1 }
        exit 0
    }
    if ($activas.Count -gt 0) {
        Write-Host 'Cerrar primero Flutter y despues Uvicorn mediante Ctrl+C. La API Docker gestionada se detendra automaticamente. Los servicios ajenos no se cerraran.'
        $reloj = [Diagnostics.Stopwatch]::StartNew()
        while ($activas.Count -gt 0 -and $reloj.Elapsed.TotalSeconds -lt $EsperaAplicaciones) {
            Start-Sleep -Seconds 2
            $activas = @(Get-Int07AplicacionesActivas $estado -PuertoDockerGestionado $puertoDockerGestionado)
        }
    }
    if ($activas.Count -gt 0) { throw 'Aun hay aplicaciones o puertos activos. Se conservaran los contenedores.' }
    # Conservar registros si hay cualquier fallo; no borrar contenedores ni volumenes.
    foreach ($servicio in $orden) {
        $item = $plan | Where-Object Servicio -eq $servicio
        if (-not $item) { continue }
        $registro = $item.Registro
        if (@(Get-Int07AplicacionesActivas $estado -PuertoDockerGestionado $puertoDockerGestionado).Count -gt 0) { throw 'Se detecto una aplicacion activa durante la detencion.' }
        if ($servicio -eq 'FastAPI-Docker') {
            $api = Get-Int07DockerApi
            if (-not $api -or $api.Id -ne $registro.Id -or $api.Inicio -ne $registro.Inicio -or $api.Puerto -ne $registro.Puerto) { throw 'Cambio de identidad FastAPI Docker.' }
        }
        $identidad = Get-Int07IdentidadContenedor $registro.Nombre
        if ($identidad.Id -ne $registro.Id -or $identidad.Inicio -ne $registro.Inicio -or $identidad.Estado -notin @('running','exited')) { throw "Cambio de identidad o estado: $servicio." }
        if ($identidad.Estado -eq 'running') {
            $ErrorActionPreference = 'Continue'
            $null = & docker stop --time $EsperaDocker $registro.Id 2>$null
            $codigo = $LASTEXITCODE
            $ErrorActionPreference = 'Stop'
            if ($codigo -ne 0) { throw "Docker stop fallo: $servicio." }
            $final = Get-Int07IdentidadContenedor $registro.Nombre
            if ($final.Id -ne $registro.Id -or $final.Inicio -ne $registro.Inicio -or $final.Estado -ne 'exited') { throw "No se confirmo la detencion de $servicio." }
            Write-Host "[DETENIDO] $servicio"
        } else { Write-Host "[YA DETENIDO] $servicio" }
        if ($servicio -eq 'FastAPI-Docker') {
            $puertoDockerGestionado = 0
            # Docker Desktop puede tardar en liberar el puerto publicado.
            $limite = [DateTime]::UtcNow.AddSeconds(10)
            while (@(Get-Int07Escuchas $registro.Puerto).Count -gt 0 -and [DateTime]::UtcNow -lt $limite) { Start-Sleep -Seconds 1 }
            if (@(Get-Int07Escuchas $registro.Puerto).Count -gt 0) { throw 'Puerto Docker aun ocupado; bases conservadas.' }
        }
        $estado.Contenedores = @($estado.Contenedores | Where-Object Id -ne $registro.Id)
        Save-Int07Estado $rutaEstado $estado
    }
    $estado.Procesos = @()
    $estado.PuertosObservados = @()
    Save-Int07Estado $rutaEstado $estado
    Write-Host 'DETENCION COMPLETADA. No se eliminaron contenedores, volumenes ni configuraciones.'
    exit 0
} catch {
    Write-Host "[ERROR] $($_.Exception.Message)"
    Write-Host 'DETENCION NO COMPLETADA. Revisar registro; no se forzara el cierre de aplicaciones.'
    exit 1
} finally {
    if ($null -ne $lock) { $lock.Dispose() }
}
