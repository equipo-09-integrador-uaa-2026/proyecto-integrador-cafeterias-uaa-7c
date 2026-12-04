param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("M00", "M01", "M02", "M03", "M04", "M05", "M06")]
    [string]$Medicion
)

$ErrorActionPreference = "Stop"

$Raiz = (Resolve-Path "$PSScriptRoot/../../..").Path

$ArchivoSQL = Join-Path $PSScriptRoot "03_medir_almacenamiento.sql"

$CarpetaResultados = Join-Path $Raiz "docs/ingenieria/resultados/dat21"

New-Item -ItemType Directory -Force -Path $CarpetaResultados | Out-Null

$ArchivoCSV = Join-Path $CarpetaResultados "mediciones_postgresql.csv"

$Nodos = @(
    @{ Nombre = "DAT11-N0"; Contenedor = "cafeterias-dat11-n0"; Usuario = "dat11"; BD = "cafeterias_n0" },
    @{ Nombre = "DAT11-N1"; Contenedor = "cafeterias-dat11-n1"; Usuario = "dat11"; BD = "cafeterias_n1" },
    @{ Nombre = "DAT11-N2"; Contenedor = "cafeterias-dat11-n2"; Usuario = "dat11"; BD = "cafeterias_n2" },
    @{ Nombre = "DAT11-N3"; Contenedor = "cafeterias-dat11-n3"; Usuario = "dat11"; BD = "cafeterias_n3" },
    @{ Nombre = "DAT17-N1"; Contenedor = "cafeterias-dat17-n1"; Usuario = "dat17"; BD = "dat17_lab" },
    @{ Nombre = "DAT17-N1R"; Contenedor = "cafeterias-dat17-n1r"; Usuario = "dat17"; BD = "dat17_lab" }
)

if (Test-Path $ArchivoCSV) {
    $Existentes = Import-Csv $ArchivoCSV

    if ($Existentes | Where-Object { $_.medicion -eq $Medicion }) {
        throw "La medicion $Medicion ya existe. No se agregaran duplicados."
    }
}

$Resultados = foreach ($Nodo in $Nodos) {

    Write-Host "Midiendo $($Nodo.Nombre)..." -ForegroundColor Cyan

    $Salida = Get-Content $ArchivoSQL -Raw |
        docker exec -i $Nodo.Contenedor psql `
            -X -q --csv `
            -U $Nodo.Usuario `
            -d $Nodo.BD `
            -v ON_ERROR_STOP=1

    if ($LASTEXITCODE -ne 0) {
        throw "Error de medicion en $($Nodo.Nombre)"
    }

    $Datos = $Salida | ConvertFrom-Csv

    if (@($Datos).Count -ne 1) {
        throw "Resultado inesperado en $($Nodo.Nombre)"
    }

    [PSCustomObject]@{
        medicion             = $Medicion
        fecha_utc            = [DateTime]::UtcNow.ToString("o")
        nodo                 = $Nodo.Nombre
        base_datos           = $Datos.base_datos
        replica              = $Datos.replica
        registros            = [long]$Datos.registros
        bd_bytes             = [long]$Datos.bd_bytes
        tabla_bytes          = [long]$Datos.tabla_bytes
        tabla_completa_bytes = [long]$Datos.tabla_completa_bytes
        indices_bytes        = [long]$Datos.indices_bytes
        total_relacion_bytes = [long]$Datos.total_relacion_bytes
    }
}

$Resultados | Export-Csv `
    -Path $ArchivoCSV `
    -Append `
    -NoTypeInformation `
    -Encoding UTF8

Write-Host "`n===== DAT-21: $Medicion =====" -ForegroundColor Cyan

$Resultados | Format-Table `
    nodo, replica, registros, bd_bytes, tabla_bytes, indices_bytes, total_relacion_bytes `
    -AutoSize

Write-Host "`nMediciones registradas: $(@($Resultados).Count)"
Write-Host "Archivo: $ArchivoCSV"
Write-Host "RESULTADO: APROBADO" -ForegroundColor Green