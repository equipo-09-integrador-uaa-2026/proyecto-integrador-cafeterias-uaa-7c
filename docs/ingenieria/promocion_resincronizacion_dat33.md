# DAT-33 — Promoción de nuevo primario y resincronización PostgreSQL

**Materia:** Ingeniería de Datos I. **Entrega:** Segunda (18/11/2026). **Verificación complementaria:** 30/11/2026. **Issue:** #115. **Rama propuesta:** `docs/dat33-promocion-resincronizacion`.

## Objetivo y alcance

Consolidar las pruebas de pérdida del primario, promoción manual y resincronización realizadas en DAT-16 y DAT-18, y verificar la conservación del estado final del laboratorio DAT-18 después de su detención. Se reutilizan las implementaciones existentes; no se ejecuta un nuevo failover ni se modifican los datos sintéticos.

## Antecedentes y trazabilidad

| Actividad | Issue | PR | Decisión | Evidencias históricas |
|---|---|---|---|---:|
| DAT-16: pérdida del primario y promoción manual | #54 | #59 | DEC-018 | 20 |
| DAT-18: recuperación y resincronización | #69 | #77, #78 | DEC-020 | 36 |

DAT-16 demostró la detención de N1, promoción de N1-R mediante `pg_promote(true, 60)`, confirmación del nuevo rol, conservación del registro replicado y una escritura posterior. DAT-18 utilizó un laboratorio independiente: dos registros iniciales, promoción manual de N1-R (timeline 1 a 2), tercer registro tras el failover, reincorporación de N1 como réplica y cuarto registro replicado. El intento de insertar el registro 5 directamente en N1 fue rechazado durante DAT-18.

En DAT-18 se evaluaron `pg_rewind` y `pg_basebackup`. La simulación y ejecución de `pg_rewind` indicaron `no rewind required` (código 0); la recuperación efectiva consistió en reconfiguración como réplica y reproducción de WAL. No se ejecutó un rebobinado físico ni se utilizó `pg_basebackup` como recuperación alternativa. Se revocaron cuatro permisos temporales y se deshabilitó el inicio de sesión de `dat18_rewind`.

### Recursos existentes

- DAT-16: `database/postgresql/failover_dat16/` (Compose, plantilla de entorno, README y pruebas), [documento técnico](failover_primario_dat16.md), [bitácora](bitacora_failover_dat16.md), [evidencias](evidencias_ingenieria/issue_54/).
- DAT-18: `database/postgresql/resincronizacion_dat18/` (Compose, plantilla de entorno, README y pruebas), [documento técnico](resincronizacion_postgresql_dat18.md), [bitácora](bitacora_resincronizacion_dat18.md), [evidencias](evidencias_ingenieria/issue_69/).
- Verificador reutilizado: `database/postgresql/resincronizacion_dat18/pruebas/03_verificar_resincronizacion.ps1`.

## Verificación complementaria del 30/11/2026

### P01 — Diagnóstico y arranque controlado

Ambos contenedores aparecieron inicialmente como `Exited (255) 3 days ago`. No se determinó la causa de la terminación. Se comprobó la existencia de los dos volúmenes y de la red `cafeterias-uaa-dat18_red_dat18` (bridge).

| Nodo | Contenedor | Volumen original | Destino del montaje |
|---|---|---|---|
| N1-R | cafeterias-dat18-n1r | cafeterias-uaa-dat18_datos_n1r | /var/lib/postgresql |
| N1 | cafeterias-dat18-n1 | cafeterias-uaa-dat18_datos_n1 | /var/lib/postgresql |

Se inició N1-R primero y se confirmó `pg_is_in_recovery() = false`. Antes de iniciar N1 se inspeccionó su volumen mediante un contenedor temporal sin red y con montaje de solo lectura. Se encontró `/datos/18/docker/standby.signal`. Se inició N1 posteriormente, sin repetir la promoción, reinicializar los clústeres ni eliminar volúmenes. El verificador final confirmó ambos nodos saludables. La imagen asociada es `postgres:18`; no se volvió a consultar la versión menor del motor.

### P02–P04 — Reutilización de pruebas históricas

La pérdida del primario y promoción se respaldan con los Issues #54 y #69; la recuperación y resincronización, con el Issue #69. En este último, las evidencias 15–18 corresponden al fallo y promoción, 19–25 a la evaluación y recuperación, 26–30 a la resincronización y 31–36 a las comprobaciones finales. Las bitácoras y documentos originales describen los procedimientos reproducibles. Estas pruebas no se contabilizan como nuevas ejecuciones de failover del 30/11/2026.

### P05 — Roles actuales

| Indicador | N1-R | N1 |
|---|---|---|
| Salud final | running/healthy | running/healthy |
| pg_is_in_recovery() | false | true |
| transaction_read_only | off | on |
| Rol | Primario | Réplica |

Se confirmó la conservación de los roles posteriores al failover. No se hizo una nueva escritura de prueba ni un nuevo intento de escritura rechazada; el rechazo histórico está documentado en DAT-18.

### P06 — Replicación y consistencia

| Indicador | Resultado observado |
|---|---|
| Dirección | N1-R hacia N1 |
| application_name | n1 |
| state / sync_state | streaming / async |
| sender_host / sender_port | n1r / 5432 |
| received_tli | 2 |
| sent_lsn, write_lsn, flush_lsn, replay_lsn | 0/3051D38 |
| written_lsn, flushed_lsn del receptor | 0/3051D38 |
| Diferencia WAL | 0 bytes en la medición |
| Filas | 4 en cada nodo |

La base consultada fue `dat18_lab`, tabla `public.prueba_resincronizacion_dat18`. Los cuatro registros coinciden en identificador, descripción y fecha de creación:

| ID | Descripción | creado_en (UTC) |
|---:|---|---|
| 1 | Registro inicial A | 2026-11-26 04:37:05.867916+00 |
| 2 | Registro inicial B | 2026-11-26 04:37:05.867916+00 |
| 3 | Registro creado despues del failover | 2026-11-26 04:46:54.059897+00 |
| 4 | Registro creado despues de la recuperacion | 2026-11-26 05:05:16.25444+00 |

### P07 — Verificación automatizada

Se ejecutó el script existente de DAT-18 sin modificarlo. Las veinte verificaciones fueron satisfactorias: salud de ambos nodos (2), roles y modo de transacción (4), identificador de clúster y timeline (2), streaming emisor y receptor (2), registros esperados y coincidencia de fechas (3), ausencia del registro 5 (2), atributos de usuarios (2), permisos revocados (2) y alcance del WAL de referencia (1).

```text
Verificaciones aprobadas: 20
Verificaciones fallidas: 0
PRUEBA APROBADA: resincronizacion DAT-18 verificada.
Codigo de salida: 0
```

## Reproducción segura de la verificación complementaria

Desde la raíz del repositorio, comprobar primero que los contenedores existentes corresponden al laboratorio DAT-18 y conservan los volúmenes originales. Si están detenidos, iniciar primero N1-R, comprobar que es primario y confirmar `standby.signal` en el volumen de N1 antes de iniciar N1. Si los roles no coinciden, detener el procedimiento y diagnosticar; no volver a promover ni reinicializar automáticamente. Una vez activos y saludables:

```powershell
foreach ($nodo in @("n1r", "n1")) {
    docker exec "cafeterias-dat18-$nodo" psql -X -U dat18 -d dat18_lab -c "SELECT pg_is_in_recovery();"
    docker exec "cafeterias-dat18-$nodo" psql -X -U dat18 -d dat18_lab -c "SHOW transaction_read_only;"
    docker exec "cafeterias-dat18-$nodo" psql -X -U dat18 -d dat18_lab -c "SELECT * FROM public.prueba_resincronizacion_dat18 ORDER BY id;"
}
docker exec cafeterias-dat18-n1r psql -X -U dat18 -d dat18_lab -c "SELECT application_name, state, sync_state, sent_lsn, write_lsn, flush_lsn, replay_lsn, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS diferencia_bytes FROM pg_stat_replication;"
docker exec cafeterias-dat18-n1 psql -X -U dat18 -d dat18_lab -c "SELECT status, sender_host, sender_port, received_tli, written_lsn, flushed_lsn FROM pg_stat_wal_receiver;"
powershell -ExecutionPolicy Bypass -File database/postgresql/resincronizacion_dat18/pruebas/03_verificar_resincronizacion.ps1
$LASTEXITCODE
```

Las consultas y el verificador son de lectura; no se requiere crear nuevas tablas ni ejecutar los scripts de carga inicial. El arranque de PostgreSQL puede producir actividad interna de recuperación y WAL.

## Resumen de cumplimiento

| ID | Prueba | Modalidad | Resultado | Evidencia |
|---|---|---|---|---|
| P01 | Diagnóstico | Actual | Satisfactorio | 01–06 |
| P02 | Pérdida y promoción | Histórica | Satisfactorio | Issues #54 y #69 |
| P03 | Recuperación del antiguo primario | Histórica | Satisfactorio | Issue #69 |
| P04 | Resincronización | Histórica | Satisfactorio | Issue #69 |
| P05 | Roles actuales | Actual | Satisfactorio | 07, 11 |
| P06 | Consistencia y streaming | Actual | Satisfactorio | 08–10 |
| P07 | Verificador existente | Actual | Satisfactorio | 11 |

Resultado: siete grupos cubiertos, tres mediante antecedentes y cuatro mediante verificación complementaria. El requisito de registro de failover, evidencia del nuevo primario y resincronización se respalda con ambas implementaciones anteriores y esta comprobación de persistencia.

## Evidencias y limitaciones

Se incorporan 11 capturas originales renombradas en `evidencias_ingenieria/issue_115/`. Las 20 capturas del Issue #54 y las 36 del Issue #69 permanecen en sus ubicaciones originales: 67 evidencias relacionadas en total, sin duplicarlas. La captura 01 muestra `main` sincronizado y limpio; no demuestra la creación ni selección de la rama DAT-33. Debe comprobarse la rama antes del commit. No se observan contraseñas explícitas en las nuevas capturas revisadas.

El laboratorio utiliza Docker en una sola computadora y datos sintéticos. No se demuestra failover automático, quorum, redirección de clientes, integración FastAPI, alta disponibilidad física ni recuperación de escrituras divergentes. La replicación es asíncrona y los cero bytes de diferencia corresponden a una medición puntual, no a una garantía de RPO cero. No se midió RTO. No se determinó la causa del código 255. La nueva comprobación verifica el estado conservado después del arranque, no una nueva promoción ni una nueva resincronización desde cero. No se acredita revisión independiente de otra integrante.

## Conclusión

Los antecedentes de DAT-16 y DAT-18 y la verificación del 30/11/2026 respaldan el cumplimiento experimental de DAT-33. Tras el arranque controlado, N1-R conservó su rol de primario, N1 permaneció como réplica, la replicación inversa estuvo activa, los cuatro registros coincidieron y las veinte verificaciones automatizadas resultaron satisfactorias con código de salida 0. No se duplican los scripts ni se sustituyen los documentos históricos.
