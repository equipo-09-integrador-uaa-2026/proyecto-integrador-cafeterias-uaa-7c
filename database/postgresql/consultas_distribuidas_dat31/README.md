# DAT-31 — Consultas distribuidas PostgreSQL

Issue #128. Ejecutar desde la raíz del repositorio en Windows PowerShell, con los laboratorios existentes y sus volúmenes originales. No ejecutar scripts de creación o carga inicial sobre datos existentes.

## Verificaciones de lectura

```powershell
foreach ($n in 1..3) {
    Get-Content database/postgresql/consultas_distribuidas_dat31/01_verificar_integridad.sql -Raw | docker exec -i "cafeterias-dat11-n$n" psql -X -U dat11 -d "cafeterias_n$n" -v ON_ERROR_STOP=1 -v "campus=$n"
    if ($LASTEXITCODE -ne 0) { throw "Error en N$n" }
}
powershell -ExecutionPolicy Bypass -File database/postgresql/consultas_distribuidas_dat31/02_verificar_conciliacion.ps1
$LASTEXITCODE
powershell -ExecutionPolicy Bypass -File database/postgresql/consultas_distribuidas_dat31/03_verificar_disponibilidad.ps1 -Escenario Normal
$LASTEXITCODE
```

La primera consulta muestra indicadores para revisión humana; las otras dos verifican condiciones y devuelven 0 si se cumplen, 1 si no. Los hashes corresponden al conjunto sintético observado en DAT-31; no son una prueba genérica para datos modificados.

## Interrupción controlada (reproducción opcional)

Solo en el laboratorio DAT-11, con N0–N3 saludables, después de verificar montajes y datos, y sin clientes que dependan del laboratorio. No es necesario repetir la interrupción ya ejecutada en el Issue #128. El escenario N2Detenido del nuevo script 03 es una reproducción opcional no ejecutada independientemente durante DAT-31; la prueba original utilizó los scripts DAT-32 directamente. Si se decide reproducirla, detener únicamente N2 y restaurarlo incluso si falla la prueba:

```powershell
docker stop cafeterias-dat11-n2
if ($LASTEXITCODE -ne 0) { throw 'No se pudo detener N2' }
try {
    powershell -ExecutionPolicy Bypass -File database/postgresql/consultas_distribuidas_dat31/03_verificar_disponibilidad.ps1 -Escenario N2Detenido
    if ($LASTEXITCODE -ne 0) { throw 'Fallo la verificacion de disponibilidad' }
} finally {
    docker start cafeterias-dat11-n2
    if ($LASTEXITCODE -ne 0) { throw 'Revisar inmediatamente la recuperacion de N2' }
}
```

Comprobar `docker ps` hasta que N2 esté healthy; repetir las verificaciones de lectura. No eliminar contenedores ni volúmenes. El script de disponibilidad reutiliza los verificadores DAT-32; no implementa failover ni devuelve resultados parciales.

## Réplicas y antecedentes

Con ambos nodos DAT-18 activos y roles previamente comprobados:

```powershell
powershell -ExecutionPolicy Bypass -File database/postgresql/resincronizacion_dat18/pruebas/03_verificar_resincronizacion.ps1
$LASTEXITCODE
```

DAT-17 se documenta mediante evidencia histórica (Issue #66); no requiere reiniciar dicho laboratorio. Ver [documentación técnica](../../../docs/ingenieria/consultas_distribuidas_dat31.md).

Los tres archivos complementarios consolidan comandos y verificaciones después de las pruebas originales; su ejecución independiente se registró el 01/12/2026: script 01 satisfactorio en N1–N3; script 02 inicialmente devolvió 1 por un falso negativo de PowerShell y, tras corregir el arreglo de campus con @(...), devolvió 0; script 03 en escenario Normal devolvió 0. Evidencias 32–38. El script 01 muestra indicadores para revisión humana, no una aserción automática de cada valor.
