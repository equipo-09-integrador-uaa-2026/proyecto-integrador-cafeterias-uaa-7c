# INT-07 / Issue #240. Registro compartido de arranque y detencion.
function Get-Int07IdentidadContenedor {
    param([string]$Nombre)
    $ErrorActionPreference = 'Continue'
    $salida = @(& docker inspect --type container $Nombre --format '{{.Id}}|{{.State.Status}}|{{.State.StartedAt}}' 2>$null)
    if ($LASTEXITCODE -ne 0 -or $salida.Count -ne 1) { throw "No se pudo identificar $Nombre." }
    $p = $salida[0] -split '\|', 3
    if ($p.Count -ne 3 -or $p[0] -notmatch '^[a-f0-9]{64}$') { throw "Identidad Docker inesperada: $Nombre." }
    [pscustomobject]@{ Id=$p[0]; Estado=$p[1]; Inicio=$p[2] }
}

function Get-Int07RutaEstado {
    param([string]$Raiz)
    if (-not $env:LOCALAPPDATA) { throw 'LOCALAPPDATA no disponible.' }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($Raiz.TrimEnd('\','/').ToLowerInvariant())
        $hash = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','').ToLowerInvariant()
    } finally { $sha.Dispose() }
    Join-Path $env:LOCALAPPDATA "CafeteriasUAA/INT07/$hash"
}

function Save-Int07Estado {
    param([string]$Ruta, $Estado)
    $temporal = "$Ruta.tmp.$PID"
    try {
        $Estado | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $temporal -Encoding UTF8
        if (Test-Path -LiteralPath $Ruta) {
            [IO.File]::Replace($temporal, $Ruta, [NullString]::Value)
        } else {
            [IO.File]::Move($temporal, $Ruta)
        }
    } finally {
        if (Test-Path -LiteralPath $temporal) { Remove-Item -LiteralPath $temporal -Force }
    }
}


function Read-Int07Estado {
    param([string]$Ruta)
    $json = Get-Content -LiteralPath $Ruta -Raw
    if ((Get-Command ConvertFrom-Json).Parameters.ContainsKey('DateKind')) {
        return ($json | ConvertFrom-Json -DateKind String)
    }
    return ($json | ConvertFrom-Json)
}
