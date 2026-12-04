
# INT-03 - Issue #204
# Propagacion y reversion de cambios de disponibilidad.

$ErrorActionPreference = "Stop"

$origen = "cafeterias-dat11-n0"

$idEstablecimiento = "20400002-0000-4000-8000-000000000001"
$idProducto = "20400004-0000-4000-8000-000000000001"

$filtro = "id_establecimiento = '$idEstablecimiento' AND id_producto = '$idProducto'"

$scriptSync = Join-Path $PSScriptRoot `
    "../postgresql/16_sincronizar_menu.ps1"

function Ejecutar-SQL {

    param(
        [string]$Contenedor,
        [string]$Base,
        [string]$Consulta
    )

    $resultado = docker exec $Contenedor psql `
        -U dat11 -d $Base -At `
        -v ON_ERROR_STOP=1 `
        -c $Consulta

    if ($LASTEXITCODE -ne 0) {
        throw "Error SQL en $Contenedor"
    }

    return $resultado
}

function Sincronizar {

    powershell -ExecutionPolicy Bypass -File $scriptSync

    if ($LASTEXITCODE -ne 0) {
        throw "Error de sincronizacion"
    }
}

function Verificar-Disponibilidad {

    param([string]$Esperado)

    foreach ($n in 0..3) {

        $estado = Ejecutar-SQL `
            "cafeterias-dat11-n$n" `
            "cafeterias_int_n$n" `
            "SELECT disponible FROM public.menu WHERE $filtro;"

        Write-Host "N${n}: disponible = $estado"

        if ($estado -ne $Esperado) {
            throw "Disponibilidad incorrecta en N$n"
        }
    }

    $estadoReplica = $null

    foreach ($intento in 1..15) {

        $estadoReplica = Ejecutar-SQL `
            "cafeterias-dat12-n1r" `
            "cafeterias_int_n1" `
            "SELECT disponible FROM public.menu WHERE $filtro;"

        if ($estadoReplica -eq $Esperado) {
            break
        }

        Start-Sleep -Seconds 1
    }

    Write-Host "N1-R: disponible = $estadoReplica"

    if ($estadoReplica -ne $Esperado) {
        throw "Disponibilidad incorrecta en replica"
    }
}

# Conservar los valores originales.

$estadoOriginal = Ejecutar-SQL `
    $origen "cafeterias_int_n0" `
    "SELECT disponible FROM public.menu WHERE $filtro;"

$fechaOriginal = Ejecutar-SQL `
    $origen "cafeterias_int_n0" `
    "SELECT actualizado_en FROM public.menu WHERE $filtro;"

if ($estadoOriginal -notin @("t", "f") -or -not $fechaOriginal) {
    throw "No se encontro el producto de prueba"
}

$nuevoEstado = if ($estadoOriginal -eq "t") {
    "f"
} else {
    "t"
}

Write-Host "`n===== ESTADO INICIAL =====" `
    -ForegroundColor Cyan

Verificar-Disponibilidad $estadoOriginal

try {

    Write-Host "`n===== CAMBIO EN N0 =====" `
        -ForegroundColor Cyan

    Ejecutar-SQL $origen "cafeterias_int_n0" `
        "UPDATE public.menu SET disponible = NOT disponible, actualizado_en = CURRENT_TIMESTAMP WHERE $filtro;"

    Write-Host "`n===== PROPAGACION =====" `
        -ForegroundColor Cyan

    Sincronizar

    Verificar-Disponibilidad $nuevoEstado

    Write-Host "PROPAGACION CORRECTA: 5/5" `
        -ForegroundColor Green

} finally {

    Write-Host "`n===== RESTAURACION DEL ESTADO ORIGINAL =====" `
        -ForegroundColor Cyan

    Ejecutar-SQL $origen "cafeterias_int_n0" `
        "UPDATE public.menu SET disponible = '$estadoOriginal'::boolean, actualizado_en = '$fechaOriginal'::timestamptz WHERE $filtro;"

    Sincronizar

    Verificar-Disponibilidad $estadoOriginal
}

Write-Host "`nSINCRONIZACION Y REVERSION: OK" `
    -ForegroundColor Green
