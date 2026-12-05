# INT-07 / Issue #240. Funciones de arranque de aplicaciones Windows.
# Importar junto con comun.ps1 y las funciones de registro del iniciador.

function Get-Int07Escuchas {
    param([int]$Puerto)
    @(Get-NetTCPConnection -State Listen -ErrorAction Stop | Where-Object LocalPort -eq $Puerto)
}

function Test-Int07ProcesoRegistrado {
    param($Registro)
    if (-not $Registro -or $Registro.Gestion -ne 'iniciado') { return $false }
    try {
        $proc = Get-Process -Id ([int]$Registro.Pid) -ErrorAction Stop
        return ($proc.StartTime.ToUniversalTime().ToString('o') -eq $Registro.InicioUtc)
    } catch { return $false }
}

function Test-Int07PuertoGestionado {
    param([int]$Puerto, $Registro)
    if (-not (Test-Int07ProcesoRegistrado $Registro)) { return $false }
    foreach ($escucha in @(Get-Int07Escuchas $Puerto)) {
        $actual = [int]$escucha.OwningProcess
        for ($i=0; $i -lt 20 -and $actual -gt 0; $i++) {
            if ($actual -eq [int]$Registro.Pid) { return $true }
            $info = Get-CimInstance Win32_Process -Filter "ProcessId=$actual" -ErrorAction Stop
            if (-not $info -or $info.ParentProcessId -eq $actual) { break }
            $actual = [int]$info.ParentProcessId
        }
    }
    return $false
}

function Test-Int07ApiDistribuida {
    param([string]$Url, [int]$PuertoFlutter, [switch]$SinFlutter)
    try {
        $h = Invoke-RestMethod -Uri "$Url/health" -UseBasicParsing -TimeoutSec 8 -MaximumRedirection 0 -ErrorAction Stop
        if ($h.estado -ne 'ok' -or $h.modo -ne 'postgresql_distribuido' -or $h.persistencia -ne 'configurada') {
            return [pscustomobject]@{ Disponible=$false; Detalle='Modo o persistencia incorrectos' }
        }
        $r = Invoke-RestMethod -Uri "$Url/ready" -UseBasicParsing -TimeoutSec 15 -MaximumRedirection 0 -ErrorAction Stop
        if ($r.estado -ne 'listo' -or $r.modo -ne 'postgresql_distribuido' -or $r.postgresql -ne 'disponible') {
            return [pscustomobject]@{ Disponible=$false; Detalle='Readiness distribuida no confirmada' }
        }
        $campus = Invoke-RestMethod -Uri "$Url/api/v1/campus" -UseBasicParsing -TimeoutSec 10 -MaximumRedirection 0 -ErrorAction Stop
        if (-not $campus -or @($campus).Count -eq 0) { return [pscustomobject]@{ Disponible=$false; Detalle='Catalogo vacio' } }
        if (-not $SinFlutter) {
            $origen = if ($script:Int07Seguro) { "http://localhost:$PuertoFlutter" } else { "http://127.0.0.1:$PuertoFlutter" }
            $cors = Invoke-WebRequest -Uri "$Url/api/v1/campus" -Headers @{ Origin=$origen } -UseBasicParsing -TimeoutSec 10 -MaximumRedirection 0 -ErrorAction Stop
            if ($cors.Headers['Access-Control-Allow-Origin'] -ne $origen) {
                return [pscustomobject]@{ Disponible=$false; Detalle='Origen Flutter no autorizado por CORS' }
            }
        }
        [pscustomobject]@{ Disponible=$true; Detalle='Health, ready, catalogo y CORS solicitado correctos' }
    } catch { [pscustomobject]@{ Disponible=$false; Detalle='API sin respuesta valida o consulta no disponible' } }
}

function Test-Int07FlutterWeb {
    param([int]$Puerto, $Registro)
    try {
        if (-not (Test-Int07PuertoGestionado $Puerto $Registro)) { return [pscustomobject]@{ Disponible=$false; Detalle='Puerto Flutter no asociado al proceso gestionado' } }
        $hostFlutter = if ($script:Int07Seguro) { 'localhost' } else { '127.0.0.1' }
        $r = Invoke-WebRequest -Uri "http://${hostFlutter}:$Puerto/" -UseBasicParsing -TimeoutSec 8 -MaximumRedirection 0 -ErrorAction Stop
        $ok = $r.StatusCode -eq 200
        [pscustomobject]@{ Disponible=$ok; Detalle='Disponibilidad HTTP del proceso Flutter; integracion funcional pendiente de navegador' }
    } catch { [pscustomobject]@{ Disponible=$false; Detalle='Flutter Web no disponible' } }
}

function Start-Int07Proceso {
    param([string]$Servicio,[string]$Ejecutable,[string[]]$Argumentos,[string]$Carpeta,[int]$Puerto,[string]$UrlApi,$Estado,[string]$RutaEstado)
    if (@(Get-Int07Escuchas $Puerto).Count -gt 0) { throw "Puerto $Puerto ocupado; no se detendra ningun proceso." }
    $previo = @($Estado.Procesos | Where-Object Servicio -eq $Servicio)
    foreach ($registroPrevio in $previo) {
        if ($registroPrevio.Gestion -eq 'pendiente' -or (Test-Int07ProcesoRegistrado $registroPrevio)) {
            throw "Existe registro activo o pendiente de $Servicio; revisar antes de iniciar."
        }
    }
    $Estado.Procesos = @($Estado.Procesos | Where-Object Servicio -ne $Servicio)
    $registro = [pscustomobject]@{ Servicio=$Servicio; Pid=0; InicioUtc=''; Puerto=$Puerto; UrlApi=$UrlApi; Gestion='pendiente' }
    $Estado.Procesos += $registro
    Save-Int07Estado $RutaEstado $Estado
    # Consola separada y visible: permite diagnosticar y cerrar con Ctrl+C.
    $proceso = Start-Process -FilePath $Ejecutable -ArgumentList $Argumentos -WorkingDirectory $Carpeta -PassThru -ErrorAction Stop
    $registro.Pid = $proceso.Id
    $registro.InicioUtc = $proceso.StartTime.ToUniversalTime().ToString('o')
    $registro.Gestion = 'iniciado'
    Save-Int07Estado $RutaEstado $Estado
    Write-Host "[INICIADO] $Servicio (PID $($registro.Pid))"
    return $registro
}
