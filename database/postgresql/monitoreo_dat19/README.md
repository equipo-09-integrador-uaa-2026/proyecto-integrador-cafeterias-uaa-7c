
# Monitoreo de nodos PostgreSQL — DAT-19

**Proyecto:** Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda  
**Rúbrica:** DAT-19  
**Issue:** #72  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Fecha de implementación y pruebas:** 26/11/2026

## 1. Objetivo

Implementar un mecanismo de monitoreo que permita registrar el estado primario/réplica, los procesos internos de PostgreSQL y la conectividad entre los nodos de la arquitectura distribuida.

## 2. Requisitos

- Windows PowerShell.
- Docker Desktop en ejecución.
- Docker Compose.
- PostgreSQL 18.
- Laboratorio de partición de red DAT-17 configurado.
- Contenedor del antiguo primario de DAT-16 disponible en Docker, aunque permanezca detenido.

No es necesario crear nuevos contenedores, redes o volúmenes para utilizar el monitor con la configuración de ejemplo.

## 3. Estructura de archivos

    monitoreo_dat19/
    ├── README.md
    ├── configuracion/
    │   └── nodos.example.json
    ├── scripts/
    │   └── monitorear_nodos.ps1
    └── pruebas/
        └── verificar_monitoreo.ps1

## 4. Nodos monitoreados

| Identificador | Contenedor | Rol esperado |
|---|---|---|
| DAT17-N1 | cafeterias-dat17-n1 | Primario |
| DAT17-N1R | cafeterias-dat17-n1r | Réplica |
| DAT16-N1 | cafeterias-dat16-n1 | Primario previamente detenido |

Los nodos se definen en `configuracion/nodos.example.json`.

El archivo contiene los nombres de los contenedores, bases de datos, usuarios, puertos, roles esperados y hosts remotos.

No contiene contraseñas.

La configuración utiliza un tiempo de espera de conexión de cinco segundos y un umbral experimental de retraso WAL de 1 048 576 bytes.

## 5. Ejecución del monitor

Desde la raíz del repositorio:

```powershell
cd database/postgresql/monitoreo_dat19
```

Ejecutar:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\monitorear_nodos.ps1
```

El script consulta los indicadores de Docker y PostgreSQL, clasifica los nodos y presenta los resultados en la terminal.

### 5.1. Estados de monitoreo

| Estado | Descripción |
|---|---|
| SALUDABLE | Nodo disponible y condiciones operativas esperadas satisfechas. |
| DEGRADADO | Nodo disponible con problemas de conectividad, replicación u otros indicadores. |
| NO DISPONIBLE | Contenedor detenido o servicio PostgreSQL inaccesible. |
| NO CONFIGURADO | El contenedor indicado no existe. |

### 5.2. Exportación de resultados

```powershell
$salida = Join-Path $env:TEMP "DAT19_resultados"

powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\monitorear_nodos.ps1 -DirectorioSalida $salida

Get-ChildItem $salida
```

Se generan dos archivos con fecha y hora:

- CSV: resumen del estado de los nodos.
- JSON: resultados detallados de procesos, conectividad, roles y replicación.

### 5.3. Configuración alternativa

El monitor admite un archivo JSON diferente mediante el parámetro `-Configuracion`.

Esto permite modificar los nodos monitoreados sin cambiar el código del script.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\monitorear_nodos.ps1 -Configuracion .\configuracion\nodos.example.json
```

## 6. Verificación automatizada

El archivo `pruebas/verificar_monitoreo.ps1` comprueba las condiciones esperadas del laboratorio.

### 6.1. Escenario normal

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\pruebas\verificar_monitoreo.ps1 -Escenario Normal
$LASTEXITCODE
```

Resultado esperado:

- Primario saludable.
- Réplica saludable.
- DAT16-N1 no disponible.
- 33 verificaciones aprobadas.
- Código de salida 0.

### 6.2. Interrupción controlada de red

Realizar exclusivamente sobre el laboratorio DAT-17 y después de confirmar el escenario normal.

```powershell
docker network disconnect cafeterias-uaa-dat17_red_dat17 cafeterias-dat17-n1r
Start-Sleep -Seconds 70
```

Comprobar que no existe una conexión de replicación activa:

```powershell
docker exec cafeterias-dat17-n1 psql -X -U dat17 -d dat17_lab -c "SELECT application_name, state FROM pg_stat_replication;"
```

Ejecutar:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\pruebas\verificar_monitoreo.ps1 -Escenario RedInterrumpida
$LASTEXITCODE
```

Resultado observado:

- Ambos nodos degradados.
- 29 verificaciones aprobadas.
- Código de salida 0.

Restablecer la conexión, incluso si la verificación falla:

```powershell
docker network connect --alias n1r cafeterias-uaa-dat17_red_dat17 cafeterias-dat17-n1r
```

Confirmar la recuperación del streaming y ejecutar nuevamente el escenario normal antes de continuar.

### 6.3. Réplica detenida

```powershell
docker stop cafeterias-dat17-n1r
```

Comprobar que el emisor WAL ya no tiene una conexión activa.

```powershell
docker exec cafeterias-dat17-n1 psql -X -U dat17 -d dat17_lab -c "SELECT application_name, state FROM pg_stat_replication;"
```

Ejecutar:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\pruebas\verificar_monitoreo.ps1 -Escenario ReplicaDetenida
$LASTEXITCODE
```

Resultado observado:

- Primario degradado.
- Réplica no disponible.
- 22 verificaciones aprobadas.
- Código de salida 0.

Restablecer la réplica, incluso si la verificación falla:

```powershell
docker start cafeterias-dat17-n1r
```

Confirmar que ambos contenedores estén saludables, que la replicación se encuentre en streaming y ejecutar nuevamente el escenario normal.

## 7. Resultados

| Escenario | Aprobadas | Fallidas | Código de salida |
|---|---:|---:|---:|
| Normal inicial | 33 | 0 | 0 |
| Red interrumpida | 29 | 0 | 0 |
| Recuperación de red | 33 | 0 | 0 |
| Réplica detenida | 22 | 0 | 0 |
| Recuperación de réplica | 33 | 0 | 0 |
| Verificación final | 33 | 0 | 0 |

También se verificó manualmente la detección de un contenedor inexistente mediante una configuración temporal.

Los tres registros originales del laboratorio DAT-17 se conservaron en ambos nodos.

## 8. Seguridad y limitaciones

- Las sesiones SQL del monitor se ejecutan en modo de solo lectura.
- No se incluyen contraseñas en la configuración de ejemplo.
- El monitor reutiliza las cuentas existentes del laboratorio.
- No realiza promociones, reparaciones o cambios automáticos.
- Las mediciones corresponden a instantes específicos, no a monitoreo permanente.
- El verificador automatizado está diseñado para los tres nodos del laboratorio.
- Después del reinicio de la réplica se observó una diferencia WAL negativa en la métrica local de aplicación. Este valor no debe interpretarse como retraso real.
- El retraso total observado desde el primario al finalizar fue de cero bytes.
- No se demuestra alta disponibilidad entre servidores físicos independientes.

No eliminar contenedores, redes o volúmenes de otros laboratorios para ejecutar estas pruebas.

## 9. Documentación y evidencias

- [Documento técnico](../../../docs/ingenieria/monitoreo_salud_nodos_dat19.md)
- [Bitácora de ejecución](../../../docs/ingenieria/bitacora_monitoreo_dat19.md)
- [Evidencias del Issue #72](../../../docs/ingenieria/evidencias_ingenieria/issue_72/)
- [Issue #72](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/issues/72)

## 10. Conclusión

El mecanismo implementado permite registrar y distinguir los estados operativos de los nodos PostgreSQL, identificar sus roles, consultar sus procesos internos y detectar interrupciones de conectividad y replicación, cumpliendo el objetivo de DAT-19 dentro del laboratorio experimental.
