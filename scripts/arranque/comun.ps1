# INT-07 / Issue #240. Funciones compartidas de diagnostico de solo lectura.
# Cargar mediante dot-sourcing; no inicia ni detiene servicios al importarse.
$script:Int07Raiz = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path

function Get-Int07Configuracion {
    [CmdletBinding()]
    param(
        [string]$Raiz = $script:Int07Raiz,
        [string]$Python = '',
        [string]$EnvApi = '',
        [string]$EnvMongo = '',
        [ValidateRange(1,65535)][int]$PuertoMongo = 27018
    )
    $Raiz = (Resolve-Path -LiteralPath $Raiz -ErrorAction Stop).Path
    if (-not (Test-Path (Join-Path $Raiz 'backend/pyproject.toml') -PathType Leaf) -or
        -not (Test-Path (Join-Path $Raiz 'app_flutter/pubspec.yaml') -PathType Leaf)) {
        throw 'La ruta no corresponde a la raiz del proyecto Cafeterias UAA.'
    }
    if (-not $Python) {
        foreach ($candidato in @('.venv/Scripts/python.exe', 'backend/.venv/Scripts/python.exe')) {
            $ruta = Join-Path $Raiz $candidato
            if (Test-Path -LiteralPath $ruta -PathType Leaf) { $Python = $ruta; break }
        }
    }
    if (-not $EnvApi) { $EnvApi = Join-Path $Raiz 'backend/.env.int04' }
    if (-not $EnvMongo) { $EnvMongo = Join-Path $Raiz 'backend/mongodb/.env' }
    [pscustomobject]@{
        Raiz = $Raiz
        Python = $Python
        EnvApi = $EnvApi
        EnvMongo = $EnvMongo
        PuertoMongo = $PuertoMongo
        UrlApi = 'http://127.0.0.1:8000'
        PuertoFlutter = 8081
        Nodos = @(
            [pscustomobject]@{ Servicio='N0'; Nombre='cafeterias-dat11-n0'; Base='cafeterias_int_n0'; Replica=$false; Volumen='cafeterias-uaa-dat11_dat11_n0' }
            [pscustomobject]@{ Servicio='N1'; Nombre='cafeterias-dat11-n1'; Base='cafeterias_int_n1'; Replica=$false; Volumen='cafeterias-uaa-dat11_dat11_n1' }
            [pscustomobject]@{ Servicio='N2'; Nombre='cafeterias-dat11-n2'; Base='cafeterias_int_n2'; Replica=$false; Volumen='cafeterias-uaa-dat11_dat11_n2' }
            [pscustomobject]@{ Servicio='N3'; Nombre='cafeterias-dat11-n3'; Base='cafeterias_int_n3'; Replica=$false; Volumen='cafeterias-uaa-dat11_dat11_n3' }
            [pscustomobject]@{ Servicio='N1-R'; Nombre='cafeterias-dat12-n1r'; Base='cafeterias_int_n1'; Replica=$true; Volumen='cafeterias_dat12_n1r' }
        )
        Mongo = [pscustomobject]@{ Servicio='MongoDB'; Nombre='cafeterias-analitica-mongodb-1'; Volumen='cafeterias-analitica_mongo_datos_analiticos' }
    }
}

function Get-Int07Dependencias {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Config)
    foreach ($nombre in @('docker','flutter')) {
        $encontrado = $null -ne (Get-Command $nombre -ErrorAction SilentlyContinue)
        [pscustomobject]@{ Componente=$nombre; Disponible=$encontrado }
    }
    foreach ($par in @(
        @{ Nombre='Python virtual'; Ruta=$Config.Python },
        @{ Nombre='.env.int04'; Ruta=$Config.EnvApi },
        @{ Nombre='MongoDB .env'; Ruta=$Config.EnvMongo }
    )) {
        $existe = [bool]($par.Ruta -and (Test-Path -LiteralPath $par.Ruta -PathType Leaf))
        [pscustomobject]@{ Componente=$par.Nombre; Disponible=$existe }
    }
}

function Test-Int07Docker {
    [CmdletBinding()]
    param()
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { return $false }
    $ErrorActionPreference = 'Continue'
    $version = & docker info --format '{{.ServerVersion}}' 2>$null
    return ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace(($version -join '')))
}

function Get-Int07Contenedores {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Config)
    $ErrorActionPreference = 'Continue'
    $lineas = @(& docker ps -a --format '{{.Names}}|{{.State}}|{{.Status}}' 2>$null)
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo consultar Docker Engine.' }
    $inventario = @{}
    foreach ($linea in $lineas) {
        $partes = $linea -split '\|', 3
        if ($partes.Count -eq 3) { $inventario[$partes[0]] = $partes }
    }
    foreach ($servicio in @($Config.Nodos) + @($Config.Mongo)) {
        $estado = 'ausente'
        $detalle = 'No existe; no se creara automaticamente.'
        $montaje = 'no-verificado'
        if ($inventario.ContainsKey($servicio.Nombre)) {
            $estado = $inventario[$servicio.Nombre][1]
            $detalle = $inventario[$servicio.Nombre][2]
            # Evitar comillas dobles internas en argumentos nativos de PowerShell 5.1.
            $volumenes = @(& docker inspect $servicio.Nombre --format '{{range .Mounts}}{{println .Type .Name .Destination}}{{end}}' 2>$null)
            if ($LASTEXITCODE -eq 0) {
                $destino = if ($servicio.Servicio -eq 'MongoDB') { '/data/db' } else { '/var/lib/postgresql' }
                $esperado = "volume $($servicio.Volumen) $destino"
                $montaje = if ($volumenes -contains $esperado) { 'correcto' } else { 'distinto' }
            }
        }
        [pscustomobject]@{
            Servicio=$servicio.Servicio; Contenedor=$servicio.Nombre; Estado=$estado
            Volumen=$montaje; Detalle=$detalle
        }
    }
}

function Test-Int07Postgres {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Nodo, [string]$Usuario='dat11')
    # Se usa la conexion local del contenedor, no se comprueba aqui TLS de la API.
    # No inicia nodos, no escribe datos y no solicita contrasenas.
    $ErrorActionPreference = 'Continue'
    $sql = "SELECT current_database(), pg_is_in_recovery(), COALESCE((SELECT status FROM pg_stat_wal_receiver LIMIT 1), 'sin-receptor');"
    $salida = @(& docker exec -e PGCONNECT_TIMEOUT=5 -e PGOPTIONS=-cstatement_timeout=5000 $Nodo.Nombre psql -X -w -U $Usuario -d $Nodo.Base -A -t -F '|' -v ON_ERROR_STOP=1 -c $sql 2>$null)
    $codigo = $LASTEXITCODE
    $esperado = if ($Nodo.Replica) { "$($Nodo.Base)|t|streaming" } else { "$($Nodo.Base)|f|sin-receptor" }
    $ok = $codigo -eq 0 -and $salida.Count -eq 1 -and $salida[0] -eq $esperado
    $detalle = if ($ok) { 'Base y rol correctos' } elseif ($codigo -ne 0) { 'Consulta no disponible (contenedor, autenticacion o base)' } else { 'Base, rol o recepcion WAL no coinciden' }
    [pscustomobject]@{ Servicio=$Nodo.Servicio; Disponible=$ok; Detalle=$detalle }
}

function Test-Int07Mongo {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Config)
    if (-not $Config.Python -or -not (Test-Path -LiteralPath $Config.Python -PathType Leaf) -or
        -not (Test-Path -LiteralPath $Config.EnvMongo -PathType Leaf)) {
        return [pscustomobject]@{ Servicio='MongoDB'; Disponible=$false; Detalle='Falta Python virtual o configuracion privada MongoDB' }
    }
    # Las credenciales se leen dentro del proceso Python, nunca se pasan en argumentos.
    # Se verifica ping autenticado y la existencia de al menos un evento; no crea indices.
    $codigoPython = @'
import sys
from pathlib import Path
try:
    from dotenv import dotenv_values
    from pymongo import MongoClient
    config = dotenv_values(Path(sys.argv[1]), encoding="utf-8-sig", interpolate=False)
    usuario, clave = config.get("MONGO_APP_USER"), config.get("MONGO_APP_PASSWORD")
    if not usuario or not clave:
        print("CONFIG_INCOMPLETA")
        sys.exit(2)
    ca = Path(sys.argv[3])
    seguro = sys.argv[4] == "1"
    if seguro and not ca.is_file():
        print("CA_FALTANTE")
        sys.exit(6)
    tls = {"tls": True, "tlsCAFile": str(ca)} if ca.is_file() else {}
    with MongoClient("127.0.0.1", int(sys.argv[2]), username=usuario,
                     password=clave, authSource="cafeterias_uaa_analitica",
                     serverSelectionTimeoutMS=5000, connectTimeoutMS=5000,
                     socketTimeoutMS=5000, timeoutMS=10000, **tls) as cliente:
        cliente.admin.command("ping")
        evento = cliente.cafeterias_uaa_analitica.eventos_consulta.find_one({}, {"_id": 1})
        print("OK_CON_DATOS" if evento is not None else "COLECCION_VACIA")
        sys.exit(0 if evento is not None else 3)
except ImportError:
    print("DEPENDENCIA_FALTANTE")
    sys.exit(4)
except Exception:
    print("CONEXION_O_LECTURA_FALLIDA")
    sys.exit(5)
'@
    $ErrorActionPreference = 'Continue'
    $pythonExe = $Config.Python
    $ca = Join-Path $Config.Raiz 'backend/generated/int08/mongodb/ca.crt'
    $seguro = if ($script:Int07Seguro) { '1' } else { '0' }
    $salida = @($codigoPython | & $pythonExe - $Config.EnvMongo $Config.PuertoMongo $ca $seguro 2>$null)
    $codigo = $LASTEXITCODE
    $ok = $codigo -eq 0 -and $salida -contains 'OK_CON_DATOS'
    $detalle = switch ($codigo) {
        0 { if ($ok) { 'Conexion autenticada y lectura de evento correctas' } else { 'Respuesta inesperada' } }
        2 { 'Configuracion privada incompleta' }
        3 { 'MongoDB responde, pero la coleccion esta vacia' }
        4 { 'Falta python-dotenv o pymongo en el entorno virtual' }
        6 { 'CA MongoDB obligatoria no encontrada' }
        default { 'No se pudo comprobar conexion o lectura' }
    }
    [pscustomobject]@{ Servicio='MongoDB'; Disponible=$ok; Detalle=$detalle }
}
