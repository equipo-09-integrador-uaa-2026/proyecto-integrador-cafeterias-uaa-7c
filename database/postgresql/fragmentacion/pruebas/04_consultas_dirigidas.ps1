# ============================================================
# DAT-32: Consultas dirigidas mediante directorio de fragmentos
# Issue #113
# No modifica los datos operativos.
# ============================================================

param(
    [Parameter(Mandatory = $true)]
    [int]$Campus
)

$ErrorActionPreference = "Stop"

Write-Host "`nCONSULTAS DIRIGIDAS DAT-32" -ForegroundColor Cyan
Write-Host "Campus solicitado: $Campus"

# 1. Consultar el directorio almacenado en N0.

$sqlDirectorio = @"
SELECT
    nombre_fragmento,
    tabla_logica,
    nodo,
    contenedor,
    base_datos,
    esquema,
    puerto_local
FROM public.directorio_fragmentos
WHERE id_campus = $Campus
ORDER BY tabla_logica;
"@

$resultado = @(
    docker exec cafeterias-dat11-n0 `
        psql -X -U dat11 -d cafeterias_n0 `
        -v ON_ERROR_STOP=1 -t -A -F "|" `
        -c $sqlDirectorio
)

if ($LASTEXITCODE -ne 0) {
    throw "Error al consultar el directorio de fragmentos."
}

$resultado = @(
    $resultado | Where-Object {
        -not [string]::IsNullOrWhiteSpace($_)
    }
)

# 2. Validar la existencia del campus.

if ($resultado.Count -eq 0) {
    Write-Host "ERROR CONTROLADO: campus $Campus sin fragmentos registrados." -ForegroundColor Yellow
    Write-Host "No se realizaron consultas a los nodos de campus."
    exit 2
}

if ($resultado.Count -ne 2) {
    throw "El campus no tiene los dos fragmentos esperados."
}

# 3. Interpretar los metadatos obtenidos.

$fragmentos = @(
    foreach ($linea in $resultado) {
        $campos = $linea.Split("|")

        if ($campos.Count -ne 7) {
            throw "Formato incorrecto en el directorio."
        }

        [PSCustomObject]@{
            Fragmento  = $campos[0]
            Tabla      = $campos[1]
            Nodo       = $campos[2]
            Contenedor = $campos[3]
            BaseDatos  = $campos[4]
            Esquema    = $campos[5]
            Puerto     = $campos[6]
        }
    }
)

Write-Host "`nFRAGMENTOS LOCALIZADOS EN N0:" -ForegroundColor Cyan

$fragmentos | Format-Table -AutoSize

# 4. Validar los metadatos antes de utilizarlos.

foreach ($f in $fragmentos) {

    if ($f.Nodo -notmatch '^N[1-3]$' -or
        $f.Contenedor -notmatch '^cafeterias-dat11-n[1-3]$' -or
        $f.BaseDatos -notmatch '^cafeterias_n[1-3]$' -or
        $f.Esquema -ne 'public' -or
        $f.Tabla -notin @('pedido', 'detalle_pedido')) {

        throw "Metadatos de fragmentacion invalidos."
    }
}

if (@($fragmentos.Nodo | Select-Object -Unique).Count -ne 1 -or
    @($fragmentos.Contenedor | Select-Object -Unique).Count -ne 1 -or
    @($fragmentos.BaseDatos | Select-Object -Unique).Count -ne 1) {

    throw "Los pedidos y detalles no apuntan al mismo nodo."
}

# 5. Ejecutar consultas dirigidas.

foreach ($fragmento in $fragmentos) {

    Write-Host "`n========================================"
    Write-Host "Fragmento: $($fragmento.Fragmento)"
    Write-Host "Nodo destino: $($fragmento.Nodo)"
    Write-Host "Contenedor: $($fragmento.Contenedor)"
    Write-Host "Base de datos: $($fragmento.BaseDatos)"
    Write-Host "========================================"

    if ($fragmento.Tabla -eq 'pedido') {

        $consulta = @"
SELECT
    current_database() AS base_origen,
    id_pedido,
    id_campus,
    estado,
    total
FROM public.pedido
WHERE id_campus = $Campus
ORDER BY id_pedido;
"@

    }
    elseif ($fragmento.Tabla -eq 'detalle_pedido') {

        $consulta = @"
SELECT
    current_database() AS base_origen,
    p.id_campus,
    d.id_pedido,
    d.id_producto,
    d.cantidad,
    d.precio_unitario,
    d.cantidad * d.precio_unitario AS subtotal
FROM public.detalle_pedido d
JOIN public.pedido p
    ON p.id_pedido = d.id_pedido
WHERE p.id_campus = $Campus
ORDER BY d.id_pedido, d.id_producto;
"@

    }

    docker exec $fragmento.Contenedor `
        psql -X -U dat11 -d $fragmento.BaseDatos `
        -v ON_ERROR_STOP=1 `
        -c "BEGIN READ ONLY; $consulta COMMIT;"

    if ($LASTEXITCODE -ne 0) {
        throw "Error al consultar $($fragmento.Fragmento)."
    }
}

Write-Host "`nCONSULTAS DIRIGIDAS FINALIZADAS CORRECTAMENTE." -ForegroundColor Green
exit 0