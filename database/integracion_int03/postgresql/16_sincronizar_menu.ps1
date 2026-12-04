
# INT-03 - Issue #204
# Sincronizacion controlada de menus desde N0.

$ErrorActionPreference = "Stop"

$origen = "cafeterias-dat11-n0"

$consulta = @'
SELECT format(
    'INSERT INTO public.menu
    (id_establecimiento, id_producto, precio,
     disponible, actualizado_en)
    VALUES (%L, %L, %L, %L, %L)
    ON CONFLICT (id_establecimiento, id_producto)
    DO UPDATE SET
        precio = EXCLUDED.precio,
        disponible = EXCLUDED.disponible,
        actualizado_en = EXCLUDED.actualizado_en;',
    id_establecimiento,
    id_producto,
    precio,
    disponible,
    actualizado_en
)
FROM public.menu
ORDER BY id_establecimiento, id_producto;
'@

$sentencias = @(
    docker exec $origen psql `
        -U dat11 `
        -d cafeterias_int_n0 `
        -At `
        -v ON_ERROR_STOP=1 `
        -c $consulta
)

if ($LASTEXITCODE -ne 0 -or $sentencias.Count -eq 0) {
    throw "No se pudieron obtener los menus de N0"
}

$sql = "BEGIN;`n" +
    ($sentencias -join "`n") +
    "`nCOMMIT;"

foreach ($n in 1..3) {

    $contenedor = "cafeterias-dat11-n$n"

    Write-Host "`n===== SINCRONIZACION N$n =====" `
        -ForegroundColor Cyan

    $sql | docker exec -i $contenedor psql `
        -U dat11 `
        -d "cafeterias_int_n$n" `
        -v ON_ERROR_STOP=1

    if ($LASTEXITCODE -ne 0) {
        throw "Sincronizacion incorrecta en N$n"
    }

    Write-Host "MENU N$n SINCRONIZADO" `
        -ForegroundColor Green
}

Write-Host "`nSINCRONIZACION COMPLETADA: 3/3" `
    -ForegroundColor Green
