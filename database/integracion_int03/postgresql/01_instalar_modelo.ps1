
# ============================================================
# INT-03 - Issue #204
# Instalacion del modelo relacional vigente
# Proyecto: Cafeterias UAA
# Ingenieria de Datos I
# ============================================================

param(
    [Parameter(Mandatory = $true)]
    [ValidateRange(0, 3)]
    [int]$Nodo
)

$ErrorActionPreference = "Stop"

$raiz = (Resolve-Path "$PSScriptRoot\..\..\..").Path

$contenedor = "cafeterias-dat11-n$Nodo"
$base = "cafeterias_int_n$Nodo"

$scripts = @(
    "database/postgresql/crear_bd.sql",
    "database/postgresql/funciones/calcular_total_pedido.sql",
    "database/postgresql/procedimientos/actualizar_total_pedido.sql",
    "database/postgresql/triggers/actualizar_total_pedido_trigger.sql"
)

Write-Host "===== INSTALACION INT-03: N$Nodo =====" -ForegroundColor Cyan

# Verificar los archivos antes de modificar la instancia.
foreach ($script in $scripts) {
    if (-not (Test-Path (Join-Path $raiz $script))) {
        throw "Script no encontrado: $script"
    }
}

# Verificar disponibilidad del contenedor.
docker exec $contenedor pg_isready -U dat11 -d postgres

if ($LASTEXITCODE -ne 0) {
    throw "El nodo N$Nodo no esta disponible"
}

# Comprobar si la base de integracion existe.
$existe = docker exec $contenedor psql `
    -U dat11 -d postgres -Atc `
    "SELECT COUNT(*) FROM pg_database WHERE datname = '$base';"

if ($LASTEXITCODE -ne 0) {
    throw "Error al consultar las bases existentes"
}

if ($existe -eq "1") {
    throw "La base $base ya existe. No se sobrescribira."
}

# Crear una base independiente.
docker exec $contenedor psql `
    -U dat11 -d postgres `
    -v ON_ERROR_STOP=1 `
    -c "CREATE DATABASE $base TEMPLATE template0;"

if ($LASTEXITCODE -ne 0) {
    throw "No se pudo crear $base"
}

# Instalar los scripts existentes en el orden requerido.
foreach ($script in $scripts) {

    $ruta = Join-Path $raiz $script
    $nombre = Split-Path $ruta -Leaf

    Write-Host "`nInstalando: $nombre" -ForegroundColor Cyan

    docker cp $ruta "${contenedor}:/tmp/$nombre"

    if ($LASTEXITCODE -ne 0) {
        throw "Error al copiar $nombre"
    }

    docker exec $contenedor psql `
        -U dat11 `
        -d $base `
        -v ON_ERROR_STOP=1 `
        -f "/tmp/$nombre"

    if ($LASTEXITCODE -ne 0) {
        throw "Error al instalar $nombre"
    }

    Write-Host "Instalacion correcta" -ForegroundColor Green
}

# Verificar las tablas instaladas.
$total = docker exec $contenedor psql `
    -U dat11 -d $base -Atc `
    "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE';"

if ($LASTEXITCODE -ne 0 -or $total -ne "20") {
    throw "El modelo relacional no coincide con las 20 tablas esperadas"
}

Write-Host "`n===== RESULTADO =====" -ForegroundColor Cyan
Write-Host "Nodo: N$Nodo"
Write-Host "Contenedor: $contenedor"
Write-Host "Base: $base"
Write-Host "Tablas instaladas: $total/20"
Write-Host "INSTALACION SATISFACTORIA" -ForegroundColor Green
