# DAT-21: Cargas progresivas y mediciones MongoDB.
# Reutiliza la instancia analitica existente.
# No elimina ni modifica colecciones historicas.

$ErrorActionPreference = "Stop"

$Raiz = (Resolve-Path "$PSScriptRoot/../../..").Path
$Contenedor = "cafeterias-analitica-mongodb-1"

$Resultados = Join-Path $Raiz "docs/ingenieria/resultados/dat21"

$ArchivoCSV = Join-Path $Resultados "mediciones_mongodb.csv"
$ArchivoLog = Join-Path $Resultados "cargas_mongodb.txt"

$Etapas = @(
    @{ Medicion = "M00"; Total = 0; Carga = $false },
    @{ Medicion = "M01"; Total = 10000; Carga = $true },
    @{ Medicion = "M02"; Total = 25000; Carga = $true },
    @{ Medicion = "M03"; Total = 50000; Carga = $true },
    @{ Medicion = "M04"; Total = 75000; Carga = $true },
    @{ Medicion = "M05"; Total = 100000; Carga = $true },
    @{ Medicion = "M06"; Total = 100000; Carga = $false }
)

if ((Test-Path $ArchivoCSV) -or (Test-Path $ArchivoLog)) {
    throw "Ya existen resultados MongoDB DAT-21. No repetir la serie."
}

function Ejecutar-Mongo {
    param(
        [string]$Medicion,
        [string]$Archivo
    )

    $Temporal = Join-Path ([System.IO.Path]::GetTempPath()) "dat21_ejecutar.js"

    $CodigoJS = @"
const medicion = '$Medicion';
load('$Archivo');
"@

    try {
        Set-Content -Path $Temporal -Value $CodigoJS -Encoding ASCII

        docker cp $Temporal "${Contenedor}:/tmp/dat21_ejecutar.js" | Out-Null

        if ($LASTEXITCODE -ne 0) {
            throw "Error copiando el script temporal."
        }

        $Comando = 'mongosh --quiet --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --file /tmp/dat21_ejecutar.js'

        $Salida = docker exec $Contenedor sh -c $Comando

        if ($LASTEXITCODE -ne 0) {
            throw "Error MongoDB: $Medicion - $Archivo"
        }

        $Salida = @($Salida | ForEach-Object { $_.Trim() })

        if ($Archivo -eq "/tmp/dat21_medir.js") {
            $Json = @($Salida | Where-Object {
                $_.StartsWith("{") -and $_.EndsWith("}")
            })

            if ($Json.Count -ne 1) {
                throw "No se obtuvo exactamente un JSON: $Salida"
            }

            return $Json[0]
        }

        return ($Salida | Where-Object {
            $_ -ne "true" -and $_ -ne ""
        })
    }
    finally {
        Remove-Item $Temporal -ErrorAction SilentlyContinue
    }
}

foreach ($Etapa in $Etapas) {

    $Medicion = $Etapa.Medicion
    $Total = $Etapa.Total

    Write-Host "`n====================================" -ForegroundColor Cyan
    Write-Host "DAT-21 MONGODB: $Medicion"
    Write-Host "Documentos esperados: $Total"
    Write-Host "===================================="

    if ($Etapa.Carga) {

        $Carga = Ejecutar-Mongo `
            -Medicion $Medicion `
            -Archivo "/tmp/dat21_carga.js"

        $Carga | Tee-Object -FilePath $ArchivoLog -Append

        if ($Carga -notcontains "RESULTADO: APROBADO") {
            throw "La carga no fue aprobada."
        }
    }

    $Salida = Ejecutar-Mongo `
        -Medicion $Medicion `
        -Archivo "/tmp/dat21_medir.js"

    $Datos = ($Salida -join "`n") | ConvertFrom-Json

    if ([long]$Datos.documentos -ne $Total) {
        throw "Conteo incorrecto en $Medicion"
    }

    if ([int]$Datos.numero_indices -ne 3) {
        throw "Cantidad de indices incorrecta."
    }

    if ($Datos.replica) {
        throw "La topologia no corresponde al laboratorio standalone."
    }

    if (
        [long]$Datos.almacenamiento_bytes +
        [long]$Datos.indices_bytes -ne
        [long]$Datos.total_bytes
    ) {
        throw "Metricas de almacenamiento inconsistentes."
    }

    $Datos | Export-Csv `
        -Path $ArchivoCSV `
        -Append `
        -NoTypeInformation `
        -Encoding UTF8

    $Datos | Format-List

    Write-Host "RESULTADO: APROBADO" -ForegroundColor Green

    if ($Medicion -ne "M06") {
        Read-Host "Guarda las evidencias y presiona Enter para continuar"
    }
}

Write-Host "`nSERIE MONGODB COMPLETADA" -ForegroundColor Green
Write-Host "Archivo de mediciones: $ArchivoCSV"
Write-Host "Registro de cargas: $ArchivoLog"