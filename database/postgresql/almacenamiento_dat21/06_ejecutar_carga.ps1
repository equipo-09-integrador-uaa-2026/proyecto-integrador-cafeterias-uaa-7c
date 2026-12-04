param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("M01", "M02", "M03", "M04", "M05")]
    [string]$Medicion
)

$ErrorActionPreference = "Stop"

$Raiz = (Resolve-Path "$PSScriptRoot/../../..").Path
$ArchivoSQL = Join-Path $PSScriptRoot "02_generar_carga.sql"
$CarpetaResultados = Join-Path $Raiz "docs/ingenieria/resultados/dat21"
$ArchivoCSV = Join-Path $CarpetaResultados "cargas_postgresql.csv"
$ArchivoMediciones = Join-Path $CarpetaResultados "mediciones_postgresql.csv"

$Etapas = @{
    M01 = @{ Inicio = 1;     Fin = 10000;  Anterior = "M00" }
    M02 = @{ Inicio = 10001; Fin = 25000;  Anterior = "M01" }
    M03 = @{ Inicio = 25001; Fin = 50000;  Anterior = "M02" }
    M04 = @{ Inicio = 50001; Fin = 75000;  Anterior = "M03" }
    M05 = @{ Inicio = 75001; Fin = 100000; Anterior = "M04" }
}

$Inicio = $Etapas[$Medicion].Inicio
$Fin = $Etapas[$Medicion].Fin
$Anterior = $Etapas[$Medicion].Anterior

$Nodos = @(
    @{ Nombre = "DAT11-N0"; Contenedor = "cafeterias-dat11-n0"; Usuario = "dat11"; BD = "cafeterias_n0"; Campus = 0 },
    @{ Nombre = "DAT11-N1"; Contenedor = "cafeterias-dat11-n1"; Usuario = "dat11"; BD = "cafeterias_n1"; Campus = 1 },
    @{ Nombre = "DAT11-N2"; Contenedor = "cafeterias-dat11-n2"; Usuario = "dat11"; BD = "cafeterias_n2"; Campus = 2 },
    @{ Nombre = "DAT11-N3"; Contenedor = "cafeterias-dat11-n3"; Usuario = "dat11"; BD = "cafeterias_n3"; Campus = 3 },
    @{ Nombre = "DAT17-N1"; Contenedor = "cafeterias-dat17-n1"; Usuario = "dat17"; BD = "dat17_lab"; Campus = 0 }
)

function Obtener-Esperados {
    param(
        [long]$Limite,
        [int]$Campus
    )

    if ($Campus -eq 0) {
        return $Limite
    }

    if ($Limite -lt $Campus) {
        return 0
    }

    return [long]([Math]::Floor(($Limite - $Campus) / 3) + 1)
}

if (-not (Test-Path $ArchivoMediciones)) {
    throw "No existe el archivo de mediciones."
}

$Mediciones = Import-Csv $ArchivoMediciones

if (@($Mediciones | Where-Object {
    $_.medicion -eq $Anterior
}).Count -ne 6) {
    throw "No existe una medicion anterior completa: $Anterior"
}

if (Test-Path $ArchivoCSV) {
    if (Import-Csv $ArchivoCSV | Where-Object {
        $_.medicion -eq $Medicion
    }) {
        throw "La carga $Medicion ya fue registrada."
    }
}

Write-Host "`n===== VALIDACION PREVIA =====" -ForegroundColor Cyan

foreach ($Nodo in $Nodos) {

    $Actual = docker exec $Nodo.Contenedor psql `
        -X -q -t -A `
        -U $Nodo.Usuario `
        -d $Nodo.BD `
        -v ON_ERROR_STOP=1 `
        -c "SELECT COUNT(*) FROM dat21_lab.eventos_sinteticos;"

    if ($LASTEXITCODE -ne 0) {
        throw "Error consultando $($Nodo.Nombre)"
    }

    $Esperado = Obtener-Esperados `
        -Limite ($Inicio - 1) `
        -Campus $Nodo.Campus

    if ([long]$Actual -ne $Esperado) {
        throw "Conteo previo incorrecto en $($Nodo.Nombre)"
    }

    Write-Host "$($Nodo.Nombre): $Actual registros. CORRECTO"
}

$RolPrimario = docker exec cafeterias-dat17-n1 psql `
    -X -q -t -A -U dat17 -d dat17_lab `
    -v ON_ERROR_STOP=1 `
    -c "SELECT pg_is_in_recovery();"

if ($LASTEXITCODE -ne 0 -or $RolPrimario -ne "f") {
    throw "DAT17-N1 no esta disponible como primario."
}

Write-Host "`n===== CARGA $Medicion =====" -ForegroundColor Cyan
Write-Host "Intervalo: $Inicio - $Fin"

foreach ($Nodo in $Nodos) {

    Write-Host "`nCargando $($Nodo.Nombre)..." -ForegroundColor Cyan

    $Reloj = [System.Diagnostics.Stopwatch]::StartNew()

    Get-Content $ArchivoSQL -Raw |
        docker exec -i $Nodo.Contenedor psql `
            -X `
            -U $Nodo.Usuario `
            -d $Nodo.BD `
            -v ON_ERROR_STOP=1 `
            -v "inicio=$Inicio" `
            -v "fin=$Fin" `
            -v "campus=$($Nodo.Campus)" `
            -1

    $CodigoSalida = $LASTEXITCODE
    $Reloj.Stop()

    if ($CodigoSalida -ne 0) {
        throw "Error de carga en $($Nodo.Nombre)"
    }

    $Esperado = Obtener-Esperados `
        -Limite $Fin `
        -Campus $Nodo.Campus

    $Previo = Obtener-Esperados `
        -Limite ($Inicio - 1) `
        -Campus $Nodo.Campus

    $Actual = docker exec $Nodo.Contenedor psql `
        -X -q -t -A `
        -U $Nodo.Usuario `
        -d $Nodo.BD `
        -v ON_ERROR_STOP=1 `
        -c "SELECT COUNT(*) FROM dat21_lab.eventos_sinteticos;"

    if ($LASTEXITCODE -ne 0) {
        throw "Error verificando $($Nodo.Nombre)"
    }

    if ([long]$Actual -ne $Esperado) {
        throw "Conteo final incorrecto en $($Nodo.Nombre)"
    }

    $Registro = [PSCustomObject]@{
        medicion = $Medicion
        fecha_utc = [DateTime]::UtcNow.ToString("o")
        nodo = $Nodo.Nombre
        campus = $Nodo.Campus
        inicio_lote = $Inicio
        fin_lote = $Fin
        registros_insertados = $Esperado - $Previo
        registros_acumulados = [long]$Actual
        tiempo_segundos = $Reloj.Elapsed.TotalSeconds.ToString(
            "F6",
            [System.Globalization.CultureInfo]::InvariantCulture
        )
        resultado = "APROBADO"
    }

    $Registro | Export-Csv `
        -Path $ArchivoCSV `
        -Append `
        -NoTypeInformation `
        -Encoding UTF8

    Write-Host "Registros acumulados: $Actual"
    Write-Host "Tiempo: $($Reloj.Elapsed.TotalSeconds) segundos"
    Write-Host "RESULTADO: APROBADO" -ForegroundColor Green
}

Write-Host "`nCARGA $Medicion COMPLETADA" -ForegroundColor Green
Write-Host "Archivo: $ArchivoCSV"