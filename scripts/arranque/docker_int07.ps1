# INT-07: gestionar exclusivamente el proyecto Compose de FastAPI distribuido.
function Invoke-Int07DockerCmd {
    param([string[]]$Argumentos,[string]$Entrada,[string]$Operacion='Docker')
    $ErrorActionPreference = 'Continue'
    if ($PSBoundParameters.ContainsKey('Entrada')) {
        $salida = @($Entrada | & docker @Argumentos 2>$null)
    } else { $salida = @(& docker @Argumentos 2>$null) }
    if ($LASTEXITCODE -ne 0) { throw "$Operacion fallo. Revisar localmente sin publicar secretos." }
    return $salida
}

function Get-Int07DockerApi {
    # Solo nombre canonico y etiquetas del proyecto dedicado. No consultar Env.
    $nombres = @(Invoke-Int07DockerCmd -Argumentos @('ps','-a','--format','{{.Names}}') -Operacion 'Inventario Docker')
    $propios = @(Invoke-Int07DockerCmd -Argumentos @('ps','-a','--filter','label=com.docker.compose.project=cafeterias-int07','--format','{{.Names}}'))
    $nombre = 'cafeterias-int07-api-1'
    if (@($propios | Where-Object { $_ -ne $nombre }).Count -gt 0) { throw 'Proyecto Docker INT-07 con contenedores inesperados; revisar manualmente.' }
    if ($nombres -notcontains $nombre) { return $null }
    if ($propios -notcontains $nombre) { throw 'Nombre FastAPI Docker ocupado por contenedor ajeno.' }
    $identidad = Get-Int07IdentidadContenedor $nombre
    $etiquetas = (Invoke-Int07DockerCmd -Argumentos @('inspect','--format','{{json .Config.Labels}}',$identidad.Id)) | ConvertFrom-Json
    $puertos = (Invoke-Int07DockerCmd -Argumentos @('inspect','--format','{{json .HostConfig.PortBindings}}',$identidad.Id)) | ConvertFrom-Json
    $redes = (Invoke-Int07DockerCmd -Argumentos @('inspect','--format','{{json .NetworkSettings.Networks}}',$identidad.Id)) | ConvertFrom-Json
    $montajes = (Invoke-Int07DockerCmd -Argumentos @('inspect','--format','{{json .Mounts}}',$identidad.Id)) | ConvertFrom-Json
    $publicados = @($puertos.'8000/tcp' | Where-Object { $null -ne $_ })
    if ($etiquetas.'com.docker.compose.project' -ne 'cafeterias-int07' -or
        $etiquetas.'com.docker.compose.service' -ne 'api' -or
        $etiquetas.'com.docker.compose.oneoff' -ne 'False' -or
        $publicados.Count -ne 1 -or $publicados[0].HostIp -ne '127.0.0.1' -or
        $publicados[0].HostPort -notmatch '^\d{1,5}$' -or
        ([int]$publicados[0].HostPort -lt 1 -or [int]$publicados[0].HostPort -gt 65535) -or
        @($puertos.PSObject.Properties).Count -ne 1 -or
        -not $redes.PSObject.Properties['cafeterias-uaa-dat11_default'] -or
        @($redes.PSObject.Properties).Count -ne 1) { throw 'Identidad, red o puerto de FastAPI Docker no autorizados.' }
    $ca = @($montajes | Where-Object { $_.Type -eq 'bind' -and $_.Destination -eq '/run/int07/ca.crt' -and -not $_.RW })
    $imagenes = @($montajes | Where-Object { $_.Type -eq 'bind' -and $_.Destination -eq '/app/uploads/productos' -and $_.RW })
    if ($ca.Count -ne 1 -or $imagenes.Count -ne 1 -or @($montajes | Where-Object { $_.Destination -notin @('/run/int07/ca.crt','/app/uploads/productos','/tmp') }).Count -gt 0) { throw 'Montajes FastAPI Docker no autorizados.' }
    [pscustomobject]@{ Nombre=$nombre; Id=$identidad.Id; Estado=$identidad.Estado; Inicio=$identidad.Inicio; Puerto=[int]$publicados[0].HostPort; Hash=$etiquetas.'com.docker.compose.config-hash' }
}

function Get-Int07PlanDocker {
    param($Config,[int]$Puerto,[int]$PuertoFlutter,[switch]$SinFlutter,[switch]$Generar)
    if (-not $SinFlutter -and $PuertoFlutter -ne 8081) { throw 'Docker INT-07 requiere Flutter 8081 en esta version.' }
    $backend = Join-Path $Config.Raiz 'backend'
    $generador = Join-Path $PSScriptRoot 'preparar_docker_int07.py'
    $verificador = Join-Path $backend 'scripts/verificar_conexiones_int04.py'
    foreach ($f in @($generador,$verificador,(Join-Path $backend 'compose.yaml'),(Join-Path $backend 'compose.int07.yaml'),(Join-Path $backend '.env.example'))) {
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { throw 'Falta archivo de configuracion o verificacion Docker INT-07.' }
    }
    $argsPy = @($generador,'--env-file',$Config.EnvApi,'--rutas-json')
    if ($Generar) { $argsPy += '--asegurar' }
    $ErrorActionPreference = 'Continue'
    $salida = @(& $Config.Python @argsPy 2>$null)
    if ($LASTEXITCODE -ne 0) { throw 'Configuracion Docker privada no valida o desactualizada. Ejecutar preparar_docker_int07.py --comprobar localmente.' }
    $rutas = ($salida -join "`n") | ConvertFrom-Json
    $version = (Invoke-Int07DockerCmd -Argumentos @('compose','version','--short')) -join ''
    $v = [regex]::Match($version,'^v?(\d+)\.(\d+)')
    if (-not $v.Success) { throw 'Version Compose no reconocida.' }
    if ([int]$v.Groups[1].Value -lt 2 -or ([int]$v.Groups[1].Value -eq 2 -and [int]$v.Groups[2].Value -lt 30)) { throw 'Se requiere Docker Compose 2.30 o posterior.' }
    $null = Invoke-Int07DockerCmd -Argumentos @('network','inspect','cafeterias-uaa-dat11_default','--format','{{.Id}}') -Operacion 'Red PostgreSQL existente'
    foreach ($nodo in @($Config.Nodos | Where-Object { -not $_.Replica })) {
        $redes = (Invoke-Int07DockerCmd -Argumentos @('inspect','--format','{{json .NetworkSettings.Networks}}',$nodo.Nombre)) | ConvertFrom-Json
        if (-not $redes.PSObject.Properties['cafeterias-uaa-dat11_default']) { throw "Nodo $($nodo.Servicio) fuera de la red esperada." }
    }
    $api = Get-Int07DockerApi
    if ($api -and ($api.Puerto -ne $Puerto -or $api.Estado -notin @('running','exited','created'))) { throw 'FastAPI Docker existente con puerto o estado incompatible.' }
    if (@(Get-Int07Escuchas $Puerto).Count -gt 0 -and (-not $api -or $api.Estado -ne 'running')) { throw "Puerto API $Puerto ocupado por otro servicio." }
    [pscustomobject]@{ Backend=$backend; CA=[string]$rutas.ca; Imagenes=[string]$rutas.imagenes; Puerto=$Puerto; Verificador=$verificador; Api=$api }
}

function Invoke-Int07Compose {
    param($Plan,[string[]]$Argumentos,[string]$Entrada,[string]$Operacion='Compose INT-07')
    # Restaurar entorno aun si Compose falla. No publicar el modelo resuelto.
    $variables = @{INT07_CA_FILE=$Plan.CA; INT07_UPLOAD_DIR=$Plan.Imagenes; INT07_API_PORT=[string]$Plan.Puerto}
    $previos = @{}
    try {
        foreach ($k in $variables.Keys) { $previos[$k] = [Environment]::GetEnvironmentVariable($k,'Process'); [Environment]::SetEnvironmentVariable($k,$variables[$k],'Process') }
        $base = @('compose','--project-name','cafeterias-int07','--project-directory',$Plan.Backend,'--env-file',(Join-Path $Plan.Backend '.env.example'),'-f',(Join-Path $Plan.Backend 'compose.yaml'),'-f',(Join-Path $Plan.Backend 'compose.int07.yaml'))
        $p = @{Argumentos=($base + $Argumentos); Operacion=$Operacion}
        if ($PSBoundParameters.ContainsKey('Entrada')) { $p.Entrada=$Entrada }
        Invoke-Int07DockerCmd @p
    } finally { foreach ($k in $previos.Keys) { [Environment]::SetEnvironmentVariable($k,$previos[$k],'Process') } }
}

function Test-Int07DockerConexiones {
    param($Plan,$Api)
    $codigo = Get-Content -LiteralPath $Plan.Verificador -Raw -Encoding UTF8
    # Comprobar permisos desde el mismo UID, sin crear archivos de prueba.
    $permisos = @'
import os
if os.geteuid() != 10001 or not os.access('/run/int07/ca.crt', os.R_OK) or not os.access('/app/uploads/productos', os.R_OK | os.W_OK | os.X_OK):
    raise SystemExit('ERROR: UID o permisos de CA/imagenes incorrectos')
'@
    $codigo = $permisos + "`n" + $codigo
    if ($Api -and $Api.Estado -eq 'running') {
        $salida = @(Invoke-Int07DockerCmd -Argumentos @('exec','-i',$Api.Id,'python','-','--entorno') -Entrada $codigo -Operacion 'Verificacion TLS de API existente')
    } else {
        # No publica puertos ni inicia dependencias. Solo elimina su propio contenedor temporal.
        $salida = @(Invoke-Int07Compose -Plan $Plan -Argumentos @('run','--rm','--no-deps','-T','api','python','-','--entorno') -Entrada $codigo -Operacion 'Verificacion TLS temporal')
    }
    if ($salida -notcontains 'CONEXIONES CORRECTAS: 20/20' -or $salida -notcontains 'ALIAS CENTRAL: OK') { throw 'No se confirmaron las 20 conexiones y el alias.' }
    $salida | Out-Host
}

function Start-Int07DockerApi {
    param($Plan,$Estado,[string]$RutaEstado)
    $null = Invoke-Int07Compose -Plan $Plan -Argumentos @('config','--quiet') -Operacion 'Validacion Compose privada'
    $linea = (Invoke-Int07Compose -Plan $Plan -Argumentos @('config','--hash','api')) -join ''
    if ($linea -notmatch '^api\s+([a-f0-9]{64})\s*$') { throw 'No se pudo comprobar la huella Compose.' }
    $hash = $Matches[1]
    $api = Get-Int07DockerApi
    if ($api -and ($api.Hash -ne $hash -or $api.Puerto -ne $Plan.Puerto)) { throw 'Configuracion del contenedor diferente; no se recreara automaticamente.' }
    if ($api -and $api.Estado -eq 'running') {
        Test-Int07DockerConexiones -Plan $Plan -Api $api
        Write-Host '[REUTILIZADO] FastAPI Docker distribuido.'
        return
    }
    if (@(Get-Int07Escuchas $Plan.Puerto).Count -gt 0) { throw 'Puerto API ocupado; no se iniciara Docker.' }
    if (-not $api) {
        Write-Host 'Construyendo imagen exclusiva INT-07...'
        $null = Invoke-Int07Compose -Plan $Plan -Argumentos @('build','api') -Operacion 'Construccion de imagen INT-07'
    } else {
        # Evitar probar una imagen diferente de la que se reutilizara.
        $idImagen = (Invoke-Int07DockerCmd -Argumentos @('inspect','--format','{{.Image}}',$api.Id)) -join ''
        $idEtiqueta = (Invoke-Int07DockerCmd -Argumentos @('image','inspect','--format','{{.Id}}','cafeterias-uaa-api:int07')) -join ''
        if ($idImagen -ne $idEtiqueta) { throw 'Imagen existente diferente de la etiqueta INT-07; revisar manualmente.' }
    }
    Test-Int07DockerConexiones -Plan $Plan
    $registro = [pscustomobject]@{Servicio='FastAPI-Docker';Nombre='cafeterias-int07-api-1';Id='';Inicio='';Gestion='pendiente';RegistradoUtc=[DateTime]::UtcNow.ToString('o');Puerto=$Plan.Puerto}
    $Estado.Contenedores = @($Estado.Contenedores | Where-Object Servicio -ne 'FastAPI-Docker') + @($registro)
    Save-Int07Estado $RutaEstado $Estado
    if (-not $api) {
        $null = Invoke-Int07Compose -Plan $Plan -Argumentos @('create','--no-build','--no-recreate','api') -Operacion 'Creacion exclusiva FastAPI Docker'
        $api = Get-Int07DockerApi
    }
    if (-not $api -or $api.Hash -ne $hash -or $api.Puerto -ne $Plan.Puerto -or $api.Estado -notin @('created','exited')) { throw 'No se confirmo el contenedor Docker preparado; registro pendiente.' }
    $registro.Id = $api.Id
    Save-Int07Estado $RutaEstado $Estado
    $null = Invoke-Int07DockerCmd -Argumentos @('start',$api.Id) -Operacion 'Arranque FastAPI Docker'
    $nuevo = Get-Int07DockerApi
    if ($nuevo.Id -ne $api.Id -or $nuevo.Estado -ne 'running' -or $nuevo.Inicio -eq $api.Inicio) { throw 'Inicio Docker no confirmado; registro pendiente.' }
    $registro.Inicio=$nuevo.Inicio; $registro.Gestion='iniciado'
    Save-Int07Estado $RutaEstado $Estado
    Write-Host '[INICIADO] FastAPI Docker distribuido.'
}
