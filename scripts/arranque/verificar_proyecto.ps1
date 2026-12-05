# INT-07 / Issue #240. Diagnostico de solo lectura del entorno integrado.
# Ejecutar como script (&), no mediante dot-sourcing.
[CmdletBinding()]
param(
    [string]$Python = '',
    [string]$EnvApi = '',
    [string]$EnvMongo = '',
    [ValidateRange(1,65535)][int]$PuertoMongo = 27018,
    [string]$UrlApi = 'http://127.0.0.1:8000',
    [ValidateRange(1,65535)][int]$PuertoFlutter = 8081,
    [switch]$SinFlutter,
    [switch]$ModoSeguro
)
$ErrorActionPreference = 'Stop'
$script:Int07Seguro = $ModoSeguro -or (-not $PSBoundParameters.ContainsKey('UrlApi'))
if ($script:Int07Seguro) { if ($SinFlutter) { throw 'Modo Seguro requiere Flutter.' }; $UrlApi = 'https://localhost:8443'; $PuertoFlutter = 8082 }
$comun = Join-Path $PSScriptRoot 'comun.ps1'
if (-not (Test-Path -LiteralPath $comun -PathType Leaf)) {
    Write-Host '[ERROR] Falta comun.ps1 junto al verificador.'
    exit 1
}
. $comun

try {
    $uriApi = [uri]$UrlApi
    if (-not $uriApi.IsAbsoluteUri -or $uriApi.Scheme -notin @('http','https') -or
        -not $uriApi.IsLoopback -or $uriApi.UserInfo -or $uriApi.Query -or $uriApi.Fragment -or
        $uriApi.AbsolutePath -ne '/') {
        throw 'URL_API debe ser una URL HTTP(S) local, sin credenciales, ruta ni parametros.'
    }
    $UrlApi = $uriApi.AbsoluteUri.TrimEnd('/')
    $config = Get-Int07Configuracion -Python $Python -EnvApi $EnvApi -EnvMongo $EnvMongo -PuertoMongo $PuertoMongo
} catch {
    Write-Host '[ERROR] Configuracion o URL local invalida.'
    exit 1
}

$resultados = New-Object 'System.Collections.Generic.List[object]'
function Add-Int07Resultado {
    param([string]$Servicio, [string]$Estado, [string]$Detalle)
    $resultados.Add([pscustomobject]@{ Servicio=$Servicio; Estado=$Estado; Detalle=$Detalle })
}
function Invoke-Int07LecturaApi {
    param([string]$Ruta)
    Invoke-RestMethod -Uri ($UrlApi + $Ruta) -Method Get -UseBasicParsing -TimeoutSec 15 -MaximumRedirection 0 -ErrorAction Stop
}

Write-Host '=== CAFETERIAS UAA - INT-07 / VERIFICACION ==='
Write-Host "API configurada: $UrlApi"
Write-Host 'Modo requerido: postgresql_distribuido'
Write-Host ''

# 1. Dependencias; MongoDB se reporta por separado como componente analitico.
$dependencias = @(Get-Int07Dependencias -Config $config)
foreach ($dep in $dependencias) {
    if ($dep.Componente -eq 'flutter' -and $SinFlutter) { continue }
    $estado = if ($dep.Disponible) { 'OK' } elseif ($dep.Componente -eq 'MongoDB .env') { 'DEGRADADO' } else { 'ERROR' }
    $detalle = if ($dep.Disponible) { 'Detectado' } else { 'No encontrado' }
    Add-Int07Resultado $dep.Componente $estado $detalle
}

# 2. Inventario y comprobacion de los contenedores autorizados.
$infra = @()
$dockerOk = $false
try { $dockerOk = Test-Int07Docker } catch { $dockerOk = $false }
if ($dockerOk) {
    Add-Int07Resultado 'Docker Engine' 'OK' 'Motor disponible'
    try { $infra = @(Get-Int07Contenedores -Config $config) }
    catch { Add-Int07Resultado 'Inventario Docker' 'ERROR' 'No se pudo obtener el inventario' }
} else {
    Add-Int07Resultado 'Docker Engine' 'ERROR' 'Motor no disponible'
}
foreach ($nodo in $config.Nodos) {
    $item = $infra | Where-Object { $_.Servicio -eq $nodo.Servicio } | Select-Object -First 1
    if (-not $item) {
        Add-Int07Resultado $nodo.Servicio 'ERROR' 'Inventario no disponible; consulta omitida'
    } elseif ($item.Estado -ne 'running' -or $item.Volumen -ne 'correcto') {
        Add-Int07Resultado $nodo.Servicio 'ERROR' ("Contenedor: {0}; volumen: {1}; consulta omitida" -f $item.Estado,$item.Volumen)
    } else {
        try {
            $prueba = Test-Int07Postgres -Nodo $nodo
            $estado = if ($prueba.Disponible) { 'OK' } else { 'ERROR' }
            Add-Int07Resultado $nodo.Servicio $estado $prueba.Detalle
        } catch { Add-Int07Resultado $nodo.Servicio 'ERROR' 'No se pudo comprobar base y rol' }
    }
}
$mongo = $infra | Where-Object { $_.Servicio -eq 'MongoDB' } | Select-Object -First 1
if (-not $mongo) {
    Add-Int07Resultado 'MongoDB' 'DEGRADADO' 'Inventario no disponible; consulta omitida'
} elseif ($mongo.Estado -ne 'running' -or $mongo.Volumen -ne 'correcto') {
    Add-Int07Resultado 'MongoDB' 'DEGRADADO' ("Contenedor: {0}; volumen: {1}; consulta omitida" -f $mongo.Estado,$mongo.Volumen)
} else {
    try {
        $prueba = Test-Int07Mongo -Config $config
        $estado = if ($prueba.Disponible) { 'OK' } else { 'DEGRADADO' }
        Add-Int07Resultado 'MongoDB' $estado $prueba.Detalle
    } catch { Add-Int07Resultado 'MongoDB' 'DEGRADADO' 'No se pudo comprobar la lectura autenticada' }
}

# 3. API. No se acepta una respuesta saludable en modo local o DEMO.
$apiModoOk = $false
$apiReadyOk = $false
try {
    $health = Invoke-Int07LecturaApi '/health'
    $apiModoOk = $health.estado -eq 'ok' -and $health.modo -eq 'postgresql_distribuido' -and $health.persistencia -eq 'configurada'
    if ($apiModoOk) { Add-Int07Resultado 'FastAPI /health' 'OK' 'Modo distribuido y persistencia configurada' }
    else { Add-Int07Resultado 'FastAPI /health' 'ERROR' 'Respuesta recibida, pero modo o persistencia incorrectos' }
} catch { Add-Int07Resultado 'FastAPI /health' 'ERROR' 'Sin respuesta valida en la URL configurada' }
try {
    $ready = Invoke-Int07LecturaApi '/ready'
    $apiReadyOk = $ready.estado -eq 'listo' -and $ready.modo -eq 'postgresql_distribuido' -and $ready.postgresql -eq 'disponible'
    if ($apiReadyOk) { Add-Int07Resultado 'FastAPI /ready' 'OK' 'Conexiones de readiness disponibles' }
    else { Add-Int07Resultado 'FastAPI /ready' 'ERROR' 'Respuesta recibida, pero no confirma disponibilidad distribuida' }
} catch { Add-Int07Resultado 'FastAPI /ready' 'ERROR' 'Sin respuesta valida o persistencia no disponible' }
if ($apiModoOk -and $apiReadyOk) {
    foreach ($ruta in @('campus','cafeterias','establecimientos')) {
        try {
            $datos = @(Invoke-Int07LecturaApi ("/api/v1/$ruta") | Where-Object { $null -ne $_ })
            if ($datos.Count -gt 0) { Add-Int07Resultado "Catalogo $ruta" 'OK' ("Lectura: {0} registros" -f $datos.Count) }
            else { Add-Int07Resultado "Catalogo $ruta" 'ERROR' 'Catalogo vacio' }
        } catch { Add-Int07Resultado "Catalogo $ruta" 'ERROR' 'Lectura no disponible' }
    }
} else { Add-Int07Resultado 'Catalogo' 'OMITIDO' 'No se confirmo el modo distribuido disponible' }

# 4. Flutter Web: solo disponibilidad HTTP, no confirma la URL usada por el cliente.
if ($SinFlutter) {
    Add-Int07Resultado 'Flutter Web' 'OMITIDO' 'Exclusion solicitada expresamente'
} else {
    try {
        $hFlutter = if ($script:Int07Seguro) { "localhost" } else { "127.0.0.1" }
        $web = Invoke-WebRequest -Uri "http://${hFlutter}:$PuertoFlutter/" -UseBasicParsing -TimeoutSec 8 -MaximumRedirection 0 -ErrorAction Stop
        if ($web.StatusCode -eq 200) { Add-Int07Resultado 'Flutter Web' 'OK' 'HTTP 200; falta confirmar identidad e integracion en navegador' }
        else { Add-Int07Resultado 'Flutter Web' 'ERROR' 'Respuesta HTTP inesperada' }
    } catch { Add-Int07Resultado 'Flutter Web' 'ERROR' 'Sin respuesta HTTP en el puerto configurado' }
}

if ($infra.Count -gt 0) {
    Write-Host "`n--- Inventario Docker ---"
    $infra | Format-Table Servicio,Contenedor,Estado,Volumen -AutoSize | Out-Host
}
Write-Host "`n--- Resultado de comprobaciones ---"
$resultados | Format-Table Servicio,Estado,Detalle -AutoSize -Wrap | Out-Host
if ($script:Int07Seguro) {
    . (Join-Path $PSScriptRoot 'seguridad_int07.ps1')
    try { Test-Int07PuenteSsh -SoloLectura } catch { Write-Host $_.Exception.Message; exit 1 }
    & $config.Python (Join-Path $PSScriptRoot 'verificar_seguridad_int07.py')
    if ($LASTEXITCODE -ne 0) { exit 1 }
}
$errores = @($resultados | Where-Object Estado -eq 'ERROR').Count
$degradados = @($resultados | Where-Object Estado -eq 'DEGRADADO').Count
Write-Host "Errores: $errores | Advertencias de analitica: $degradados"
if ($errores -gt 0) { Write-Host 'ENTORNO NO LISTO'; exit 1 }
if ($degradados -gt 0) { Write-Host 'ENTORNO PRINCIPAL DISPONIBLE; ANALITICA DEGRADADA'; exit 2 }
Write-Host 'COMPROBACIONES AUTOMATICAS SATISFACTORIAS DENTRO DEL ALCANCE'
exit 0
