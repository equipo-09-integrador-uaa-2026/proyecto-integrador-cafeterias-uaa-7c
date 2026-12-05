# INT-07 / Issue #240. Arranque de infraestructura existente y aplicaciones.
# No crea nodos de datos ni volumenes; Docker solo crea su API dedicada.
[CmdletBinding()]
param(
    [ValidateSet('Uvicorn','Docker','Seguro')][string]$ModoApi = 'Seguro',
    [string]$Python = '',
    [string]$EnvApi = '',
    [string]$EnvMongo = '',
    [ValidateRange(1,65535)][int]$PuertoMongo = 27018,
    [ValidateRange(10,300)][int]$EsperaSegundos = 60,
    [ValidateRange(1,65535)][int]$PuertoApi = 8000,
    [ValidateRange(1,65535)][int]$PuertoFlutter = 8081,
    [ValidateRange(30,600)][int]$EsperaFlutter = 240,
    [switch]$SinFlutter,
    [switch]$SoloDiagnostico
)
if ($ModoApi -eq 'Docker' -and -not $PSBoundParameters.ContainsKey('PuertoApi')) { $PuertoApi = 8002 }
$ErrorActionPreference = 'Stop'
$script:Int07Seguro = $ModoApi -eq 'Seguro'
if ($script:Int07Seguro) {
    if (-not $PSBoundParameters.ContainsKey('PuertoApi')) { $PuertoApi = 8443 }
    if (-not $PSBoundParameters.ContainsKey('PuertoFlutter')) { $PuertoFlutter = 8082 }
    if ($PuertoApi -ne 8443 -or $PuertoFlutter -ne 8082 -or $SinFlutter) { throw 'Modo Seguro requiere API 8443 y Flutter 8082.' }
}
. (Join-Path $PSScriptRoot 'comun.ps1')
. (Join-Path $PSScriptRoot 'aplicaciones.ps1')

. (Join-Path $PSScriptRoot 'estado_int07.ps1')
. (Join-Path $PSScriptRoot 'docker_int07.ps1')
. (Join-Path $PSScriptRoot 'seguridad_int07.ps1')

function Start-Int07ContenedorExistente {
    param($Servicio, $Config, $Estado, [string]$RutaEstado)
    # Revalidar el montaje y estado inmediatamente antes de iniciar.
    $item = Get-Int07Contenedores -Config $Config | Where-Object Servicio -eq $Servicio.Servicio
    if (-not $item -or $item.Volumen -ne 'correcto') { throw "Montaje no confirmado: $($Servicio.Servicio)." }
    $antes = Get-Int07IdentidadContenedor $Servicio.Nombre
    if ($antes.Estado -eq 'running') {
        Write-Host "[REUTILIZADO] $($Servicio.Servicio): ya activo."
        return
    }
    if ($antes.Estado -ne 'exited') { throw "Estado no autorizado: $($Servicio.Servicio) ($($antes.Estado))." }
    # Conservar un registro pendiente antes de ejecutar docker start. Un registro
    # pendiente nunca autoriza por si solo una detencion automatica posterior.
    $Estado.Contenedores = @($Estado.Contenedores | Where-Object { $_.Nombre -ne $Servicio.Nombre })
    $registro = [pscustomobject]@{
        Servicio=$Servicio.Servicio; Nombre=$Servicio.Nombre; Id=$antes.Id
        Inicio=''; Gestion='pendiente'; RegistradoUtc=[DateTime]::UtcNow.ToString('o')
    }
    $Estado.Contenedores += $registro
    Save-Int07Estado $RutaEstado $Estado
    $ErrorActionPreference = 'Continue'
    $null = & docker start $antes.Id 2>$null
    $codigo = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($codigo -ne 0) { throw "Docker no pudo iniciar $($Servicio.Servicio). Revisar registro pendiente." }
    $despues = Get-Int07IdentidadContenedor $Servicio.Nombre
    if ($despues.Id -ne $antes.Id -or $despues.Estado -ne 'running' -or $despues.Inicio -eq $antes.Inicio) {
        throw "No se pudo confirmar el nuevo arranque de $($Servicio.Servicio). Revisar registro pendiente."
    }
    $registro.Inicio = $despues.Inicio
    $registro.Gestion = 'iniciado'
    Save-Int07Estado $RutaEstado $Estado
    Write-Host "[INICIADO] $($Servicio.Servicio)"
}

function Wait-Int07Servicio {
    param([scriptblock]$Prueba, [int]$Segundos)
    $reloj = [Diagnostics.Stopwatch]::StartNew()
    do {
        $resultado = & $Prueba
        if ($resultado.Disponible) { return $resultado }
        if ($reloj.Elapsed.TotalSeconds -ge $Segundos) { return $resultado }
        Start-Sleep -Seconds 2
    } while ($true)
}

Write-Host '=== CAFETERIAS UAA - INT-07 / ARRANQUE DEL ENTORNO INTEGRADO ==='
Write-Host "Modo API: $ModoApi | Puerto: $PuertoApi"
if ($SoloDiagnostico) { Write-Host 'SOLO DIAGNOSTICO: no se iniciaran servicios.' }
$bloqueos = New-Object 'System.Collections.Generic.List[string]'
$advertencias = New-Object 'System.Collections.Generic.List[string]'
try {
    $config = Get-Int07Configuracion -Python $Python -EnvApi $EnvApi -EnvMongo $EnvMongo -PuertoMongo $PuertoMongo
    foreach ($dep in @(Get-Int07Dependencias -Config $config)) {
        if ($dep.Disponible) { Write-Host "[OK] $($dep.Componente)"; continue }
        if ($dep.Componente -eq 'MongoDB .env') { $advertencias.Add('Falta configuracion MongoDB.') }
        elseif ($dep.Componente -eq 'flutter' -and $SinFlutter) { continue }
        else { $bloqueos.Add("Falta $($dep.Componente).") }
    }
    if (-not (Test-Int07Docker)) { throw 'Docker Engine no disponible; abrir Docker Desktop.' }
    $infra = @(Get-Int07Contenedores -Config $config)
    $infra | Format-Table Servicio,Contenedor,Estado,Volumen -AutoSize | Out-Host
    foreach ($nodo in $config.Nodos) {
        $item = $infra | Where-Object Servicio -eq $nodo.Servicio
        if (-not $item -or $item.Estado -notin @('running','exited') -or $item.Volumen -ne 'correcto') {
            $bloqueos.Add("$($nodo.Servicio): contenedor o volumen no autorizado; no se creara ni recreara.")
        }
    }
    $mongo = $infra | Where-Object Servicio -eq 'MongoDB'
    $mongoApto = $mongo -and $mongo.Estado -in @('running','exited') -and $mongo.Volumen -eq 'correcto' -and (Test-Path -LiteralPath $config.EnvMongo -PathType Leaf)
    if (-not $mongoApto) { $advertencias.Add('MongoDB no preparado; se omitira su arranque.') }
    # Verificar requisitos de aplicaciones antes de tocar contenedores.
    $urlApi = if ($script:Int07Seguro) { "https://localhost:$PuertoApi" } else { "http://127.0.0.1:$PuertoApi" }
    if ($script:Int07Seguro) {
        if (-not $mongoApto) { $bloqueos.Add('MongoDB seguro obligatorio.') }
        try { Test-Int07SeguridadPrevia -Config $config } catch { $bloqueos.Add($_.Exception.Message) }
    }
    if ($PuertoApi -eq $PuertoFlutter -and -not $SinFlutter) { $bloqueos.Add('Los puertos API y Flutter deben ser distintos.') }
    if ($bloqueos.Count -eq 0) {
        if ($ModoApi -eq 'Docker') {
            try {
                if ($PuertoApi -ne 8000 -and @(Get-Int07Escuchas 8000).Count -gt 0) { throw 'Puerto Uvicorn 8000 ocupado; cerrar la aplicacion propia antes de cambiar a Docker.' }
                $planDocker = Get-Int07PlanDocker -Config $config -Puerto $PuertoApi -PuertoFlutter $PuertoFlutter -SinFlutter:$SinFlutter
                $null = Invoke-Int07Compose -Plan $planDocker -Argumentos @('config','--no-env-resolution','--quiet')
                Write-Host '[OK] Requisitos Docker distribuido; sin iniciar servicios.'
            } catch { $bloqueos.Add($_.Exception.Message) }
        } else {
            $apiDockerExistente = Get-Int07DockerApi
            if ($apiDockerExistente -and $apiDockerExistente.Estado -eq 'running') { $bloqueos.Add('FastAPI Docker esta activa; cerrar de forma coordinada antes de cambiar a Uvicorn.') }
            $apiScript = Join-Path $PSScriptRoot 'iniciar_api_int07.py'
            if (-not (Test-Path -LiteralPath $apiScript -PathType Leaf)) { $bloqueos.Add('Falta iniciar_api_int07.py.') }
            else {
                $argsApi = @('--env-file', $config.EnvApi, '--port', "$PuertoApi")
                if ($script:Int07Seguro) { $argsApi += '--seguro' }
                if (-not $SinFlutter) { $argsApi += @('--flutter-port', "$PuertoFlutter") }
                $pythonExe = $config.Python
                $ErrorActionPreference = 'Continue'
                $salida = @(& $pythonExe $apiScript @argsApi --comprobar 2>&1)
                $codigo = $LASTEXITCODE
                $ErrorActionPreference = 'Stop'
                if ($codigo -ne 0) {
                    $bloqueos.Add('Configuracion privada o importacion FastAPI incorrecta. Ejecutar el comprobador Python localmente.')
                } else { Write-Host '[OK] Configuracion distribuida, CA e importacion FastAPI.' }
            }
        }
        if (-not (Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue)) { $bloqueos.Add('Get-NetTCPConnection no disponible.') }
        else {
            if ($ModoApi -ne 'Docker' -and @(Get-Int07Escuchas $PuertoApi).Count -gt 0) {
                $apiExistente = Test-Int07ApiDistribuida -Url $urlApi -PuertoFlutter $PuertoFlutter -SinFlutter:$SinFlutter
                if (-not $apiExistente.Disponible) { $bloqueos.Add("Puerto API $PuertoApi ocupado por servicio no validado; no se detendra.") }
            }
            # Un puerto Flutter previamente ocupado se verifica bajo el bloqueo
            # y contra el registro local, antes de iniciar contenedores.
        }
    }
    foreach ($mensaje in $advertencias) { Write-Host "[AVISO] $mensaje" }
    if ($bloqueos.Count -gt 0) {
        foreach ($mensaje in $bloqueos) { Write-Host "[ERROR] $mensaje" }
        Write-Host 'ARRANQUE CANCELADO ANTES DE INICIAR SERVICIOS.'
        exit 1
    }
    if ($SoloDiagnostico) {
        Write-Host 'DIAGNOSTICO PREVIO SUPERADO. No acredita disponibilidad de bases.'
        if ($advertencias.Count -gt 0) { exit 2 }
        exit 0
    }
    # Estado fuera del repositorio, independiente por raiz y sin credenciales.
    $directorio = Get-Int07RutaEstado $config.Raiz
    $null = New-Item -ItemType Directory -Path $directorio -Force
    $rutaEstado = Join-Path $directorio 'estado.json'
    $lock = $null
    try {
        $lock = [IO.File]::Open((Join-Path $directorio 'gestion.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
        if (Test-Path -LiteralPath $rutaEstado) {
            $estado = Read-Int07Estado $rutaEstado
            if ($estado.Version -ne 1 -or $estado.Raiz -ne $config.Raiz -or -not $estado.PSObject.Properties['Contenedores']) { throw 'Registro local incompatible; revisar manualmente.' }
            $estado.Contenedores = @($estado.Contenedores | Where-Object { $null -ne $_ })
            if (-not $estado.PSObject.Properties['Procesos']) { $estado | Add-Member -NotePropertyName Procesos -NotePropertyValue @() }
            $estado.Procesos = @($estado.Procesos | Where-Object { $null -ne $_ })
            if (@($estado.Procesos | Where-Object Gestion -eq 'pendiente').Count -gt 0) { throw 'Existe un proceso pendiente de conciliacion; revisar estado.json.' }
            if (@($estado.Contenedores | Where-Object Gestion -eq 'pendiente').Count -gt 0) { throw 'Existe un arranque anterior pendiente de conciliacion; revisar estado.json y Docker.' }
        } else {
            $estado = [pscustomobject]@{ Version=1; Raiz=$config.Raiz; Contenedores=@(); Procesos=@() }
            Save-Int07Estado $rutaEstado $estado
        }
        # Guardar tambien los puertos de aplicaciones reutilizadas, aunque no sean propios.
        if (-not $estado.PSObject.Properties['PuertosObservados']) {
            $estado | Add-Member -NotePropertyName PuertosObservados -NotePropertyValue @()
        }
        $estado.PuertosObservados = @(@($estado.PuertosObservados) + @($PuertoApi) + @($estado.Procesos | ForEach-Object { $_.Puerto }) | Where-Object { $_ } | Sort-Object -Unique)
        if (-not $SinFlutter) { $estado.PuertosObservados = @($estado.PuertosObservados + $PuertoFlutter | Sort-Object -Unique) }
        if ($script:Int07Seguro) { $estado.PuertosObservados = @($estado.PuertosObservados + 8000 | Sort-Object -Unique) }
        Save-Int07Estado $rutaEstado $estado
        Write-Host "Registro local: $rutaEstado"
        if (-not $SinFlutter -and @(Get-Int07Escuchas $PuertoFlutter).Count -gt 0) {
            $flutterPrevio = $estado.Procesos | Where-Object { $_.Servicio -eq 'Flutter' -and $_.Puerto -eq $PuertoFlutter -and $_.UrlApi -eq $urlApi } | Select-Object -First 1
            if (-not (Test-Int07PuertoGestionado $PuertoFlutter $flutterPrevio)) { throw "Puerto Flutter $PuertoFlutter ocupado por un proceso no gestionado. Use otro puerto autorizado o cierre manualmente la aplicacion propia." }
        }

        if ($ModoApi -eq 'Docker') {
            # Revalidar bajo el bloqueo; solo ahora se permite crear el env privado.
            $planDocker = Get-Int07PlanDocker -Config $config -Puerto $PuertoApi -PuertoFlutter $PuertoFlutter -SinFlutter:$SinFlutter -Generar
            $null = Invoke-Int07Compose -Plan $planDocker -Argumentos @('config','--quiet')
        }
        foreach ($nodo in $config.Nodos) {
            Start-Int07ContenedorExistente -Servicio $nodo -Config $config -Estado $estado -RutaEstado $rutaEstado
            $prueba = Wait-Int07Servicio -Segundos $EsperaSegundos -Prueba { Test-Int07Postgres -Nodo $nodo }
            if (-not $prueba.Disponible) { throw "$($nodo.Servicio): $($prueba.Detalle). No se iniciaran mas servicios." }
            Write-Host "[OK] $($nodo.Servicio): $($prueba.Detalle)"
        }
        if ($mongoApto) {
            try {
                Start-Int07ContenedorExistente -Servicio $config.Mongo -Config $config -Estado $estado -RutaEstado $rutaEstado
                $prueba = Wait-Int07Servicio -Segundos $EsperaSegundos -Prueba { Test-Int07Mongo -Config $config }
                if ($prueba.Disponible) { Write-Host "[OK] MongoDB: $($prueba.Detalle)" }
                else { $advertencias.Add("MongoDB: $($prueba.Detalle)"); Write-Host "[AVISO] $($prueba.Detalle)" }
            } catch { $advertencias.Add('MongoDB no pudo iniciarse o verificarse.'); Write-Host '[AVISO] Revisar MongoDB y registro local.' }
        }
        # Iniciar o reutilizar la API sin cambiar el .env ni las bases.
        if ($ModoApi -eq 'Docker') {
            Start-Int07DockerApi -Plan $planDocker -Estado $estado -RutaEstado $rutaEstado
            $prueba = Wait-Int07Servicio -Segundos $EsperaSegundos -Prueba {
                $apiActual = Get-Int07DockerApi
                if (-not $apiActual -or $apiActual.Estado -ne 'running' -or $apiActual.Puerto -ne $PuertoApi) { throw 'FastAPI Docker no esta activo.' }
                Test-Int07ApiDistribuida -Url $urlApi -PuertoFlutter $PuertoFlutter -SinFlutter:$SinFlutter
            }
            if (-not $prueba.Disponible) { throw "FastAPI Docker: $($prueba.Detalle)." }
            Write-Host "[OK] FastAPI Docker: $($prueba.Detalle)"
        } else {
            if (@(Get-Int07Escuchas $PuertoApi).Count -gt 0) {
                $prueba = Test-Int07ApiDistribuida -Url $urlApi -PuertoFlutter $PuertoFlutter -SinFlutter:$SinFlutter
                if (-not $prueba.Disponible) { throw "Puerto API $PuertoApi ocupado o API no disponible." }
                Write-Host '[REUTILIZADO] FastAPI distribuida previamente disponible.'
            } else {
                $argsProceso = @(('"' + $apiScript + '"'), '--env-file', ('"' + (Resolve-Path -LiteralPath $config.EnvApi).Path + '"'), '--port', "$PuertoApi")
                if ($script:Int07Seguro) { $argsProceso += '--seguro' }
                if (-not $SinFlutter) { $argsProceso += @('--flutter-port', "$PuertoFlutter") }
                $registroApi = Start-Int07Proceso -Servicio 'FastAPI' -Ejecutable $config.Python -Argumentos $argsProceso -Carpeta $config.Raiz -Puerto $PuertoApi -UrlApi $urlApi -Estado $estado -RutaEstado $rutaEstado
                $prueba = Wait-Int07Servicio -Segundos $EsperaSegundos -Prueba {
                    if (-not (Test-Int07ProcesoRegistrado $registroApi)) { throw 'FastAPI termino; revisar su consola.' }
                    if (-not (Test-Int07PuertoGestionado $PuertoApi $registroApi)) { return [pscustomobject]@{ Disponible=$false; Detalle='Esperando puerto FastAPI' } }
                    Test-Int07ApiDistribuida -Url $urlApi -PuertoFlutter $PuertoFlutter -SinFlutter:$SinFlutter
                }
                if (-not $prueba.Disponible) { throw "FastAPI: $($prueba.Detalle)." }
                Write-Host "[OK] FastAPI: $($prueba.Detalle)"
            }
        }
        if ($script:Int07Seguro) {
            if ($advertencias.Count -gt 0) { throw 'MongoDB seguro no confirmado; revisar antes de iniciar Flutter.' }
            if (@(Get-Int07Escuchas 8443 | Where-Object LocalAddress -notin @('127.0.0.1','::1')).Count -gt 0) { throw 'HTTPS escucha fuera de loopback.' }
            Start-Int07PuenteApi -Config $config -Estado $estado -RutaEstado $rutaEstado -Espera $EsperaSegundos
            Test-Int07PuenteSsh
        }
        if (-not $SinFlutter) {
            if (@(Get-Int07Escuchas $PuertoFlutter).Count -gt 0) {
                $registroFlutter = $estado.Procesos | Where-Object { $_.Servicio -eq 'Flutter' -and $_.Puerto -eq $PuertoFlutter -and $_.UrlApi -eq $urlApi } | Select-Object -First 1
                if (-not (Test-Int07PuertoGestionado $PuertoFlutter $registroFlutter)) { throw 'Puerto Flutter ocupado por un proceso no gestionado.' }
                Write-Host '[REUTILIZADO] Flutter gestionado.'
            } else {
                # Flutter.bat se ejecuta en cmd; argumentos limitados a valores locales numericos.
                $hostFlutter = if ($script:Int07Seguro) { 'localhost' } else { '127.0.0.1' }
                if ($script:Int07Seguro) {
                    $comando = "flutter run -d web-server --release --web-hostname=$hostFlutter --web-port=$PuertoFlutter --dart-define=URL_API=$urlApi"
                } else {
                    $comando = "flutter run -d chrome --web-hostname=$hostFlutter --web-port=$PuertoFlutter --dart-define=URL_API=$urlApi"
                }
                $registroFlutter = Start-Int07Proceso -Servicio 'Flutter' -Ejecutable $env:ComSpec -Argumentos @('/d','/c',$comando) -Carpeta (Join-Path $config.Raiz 'app_flutter') -Puerto $PuertoFlutter -UrlApi $urlApi -Estado $estado -RutaEstado $rutaEstado
            }
            $prueba = Wait-Int07Servicio -Segundos $EsperaFlutter -Prueba {
                if (-not (Test-Int07ProcesoRegistrado $registroFlutter)) { throw 'Flutter termino; revisar su consola.' }
                Test-Int07FlutterWeb -Puerto $PuertoFlutter -Registro $registroFlutter
            }
            if (-not $prueba.Disponible) { throw "Flutter: $($prueba.Detalle)." }
            Write-Host "[OK] Flutter: $($prueba.Detalle)"
        } else { Write-Host '[OMITIDO] Flutter por solicitud expresa.' }
        if ($script:Int07Seguro) {
            & $config.Python (Join-Path $PSScriptRoot 'verificar_seguridad_int07.py')
            if ($LASTEXITCODE -ne 0) { throw 'Validacion segura complementaria no superada.' }
        }
        Write-Host "API: $urlApi"
        if (-not $SinFlutter) { $hFlutter = if ($script:Int07Seguro) { "localhost" } else { "127.0.0.1" }; Write-Host "Flutter: http://${hFlutter}:$PuertoFlutter/" }
        Write-Host 'ARRANQUE COMPLETADO DENTRO DEL ALCANCE AUTOMATICO.'

        if ($advertencias.Count -gt 0) { Write-Host 'ANALITICA DEGRADADA'; exit 2 }
        exit 0
    } finally {
        if ($null -ne $lock) { $lock.Dispose() }
    }
} catch {
    Write-Host "[ERROR] $($_.Exception.Message)"
    Write-Host 'ARRANQUE INTERRUMPIDO. Los servicios ya iniciados se conservan; no se realiza rollback destructivo.'
    exit 1
}
