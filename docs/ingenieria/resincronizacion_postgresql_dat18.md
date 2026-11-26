# DAT-18 — Recuperación y resincronización de nodos PostgreSQL

**Proyecto:** Sistema multiplataforma de Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #69  
**Fecha:** 25/11/2026 (hora local)

## 1. Objetivo

Recuperar el antiguo primario después de un failover, reincorporarlo como réplica física y comprobar la continuidad de la replicación, la integridad de los datos sintéticos y la revocación de permisos temporales.

## 2. Contexto y alcance

DAT-18 complementa las pruebas de replicación (DAT-15), failover (DAT-16) y partición de red (DAT-17). Se utilizó un laboratorio Docker independiente con PostgreSQL 18.7, dos nodos y replicación física asíncrona. No se modificaron los datos reales del sistema ni se simularon pagos; se empleó una tabla sintética. La recuperación fue manual, sin orquestador automático ni conmutación de clientes de la aplicación.

## 3. Arquitectura experimental

| Fase | N1 | N1-R | Dirección | Timeline |
|---|---|---|---|---|
| Inicial | Primario | Réplica | N1 → N1-R | 1 |
| Failover | Detenido | Primario | Interrumpida | 2 en N1-R |
| Recuperación | Réplica | Primario | N1-R → N1 | 2 |

Ambos nodos pertenecen al clúster `7712328640088903722`. Cada uno utiliza un volumen propio en el proyecto Compose `cafeterias-uaa-dat18`. La red privada es `cafeterias-uaa-dat18_red_dat18`, sin publicación de puertos al host.

## 4. Implementación

- N1 inicializado con checksums habilitados, `full_page_writes=on`, `wal_level=replica`, `hot_standby=on`, `max_wal_senders=10`, `wal_log_hints=off` y `wal_keep_size=128MB`.
- N1-R inicializado mediante `pg_basebackup` con streaming de WAL; copia observada de 31 690 kB al 100 %.
- Autenticación SCRAM para el usuario técnico `dat18_replica`, sin privilegio de superusuario; archivo `.pgpass` con permisos 600.
- Usuario `dat18_rewind` con LOGIN y cuatro permisos temporales sobre funciones de lectura de archivos del servidor.
- Detención ordenada de N1, promoción de N1-R y checkpoint antes de evaluar rewind.
- Respaldo local de N1 (6.8 MB observados), protegido posteriormente con permisos 600; directorio 700.
- Reconfiguración de `primary_conninfo`, `recovery_target_timeline=latest` y `standby.signal` en N1.

## 5. Datos de prueba

Tabla `prueba_resincronizacion_dat18` con identificador entero como clave primaria, descripción obligatoria y fecha de creación `TIMESTAMPTZ`.

| ID | Descripción | Fecha UTC observada | Momento |
|---|---|---|---|
| 1 | Registro inicial A | 2026-11-26 04:37:05.867916 | Antes del failover |
| 2 | Registro inicial B | 2026-11-26 04:37:05.867916 | Antes del failover |
| 3 | Registro creado despues del failover | 2026-11-26 04:46:54.059897 | N1 detenido |
| 4 | Registro creado despues de la recuperacion | 2026-11-26 05:05:16.25444 | Replicación inversa |
| 5 | Escritura no permitida en replica recuperada | No aplica | Inserción rechazada |

Las fechas UTC corresponden a la noche local del 25 de noviembre de 2026 (UTC-06:00). Se comprobaron los registros completos y sus marcas temporales en ambos nodos.

## 6. Pruebas y resultados

### 6.1. Estado inicial y failover

Ambos nodos saludables, timeline 1, dos registros y streaming async. N1 se detuvo con código 0. `pg_promote(true,60)` devolvió `t` en N1-R. Tras el checkpoint, la timeline fue 2, el modo solo lectura quedó desactivado y se insertó el ID 3.

### 6.2. Evaluación de pg_rewind

La simulación y la ejecución real terminaron con código 0 y reportaron:

```text
pg_rewind: servers diverged at WAL location 0/3040C00 on timeline 1
pg_rewind: no rewind required
```

El antiguo primario se había detenido de forma ordenada antes de la promoción y no recibió escrituras posteriores. La herramienta determinó que no era necesaria una reversión de archivos. Por ello **no se afirma que pg_rewind haya copiado o reparado bloques divergentes**. La recuperación efectiva se realizó reconfigurando N1 como réplica y reproduciendo WAL de N1-R. Una nueva copia base mediante `pg_basebackup` quedó como alternativa no ejecutada durante la recuperación.

### 6.3. Reincorporación y continuidad

N1 arrancó en recuperación (`t`) y solo lectura (`on`); N1-R permaneció como primario (`f`, `off`). N1 recibió streaming desde `n1r`, puerto 5432, timeline 2. El ID 3 apareció en N1 y posteriormente el ID 4 se replicó correctamente. El intento de escribir ID 5 en N1 devolvió `cannot execute INSERT in a read-only transaction`, código 1. En ambos nodos el conteo del ID 5 fue 0.

### 6.4. Seguridad

Se revocó EXECUTE para `pg_ls_dir(text,boolean,boolean)`, `pg_stat_file(text,boolean)`, `pg_read_binary_file(text)` y `pg_read_binary_file(text,bigint,bigint,boolean)` al rol `dat18_rewind`, y se aplicó NOLOGIN. En ambos nodos las cuatro verificaciones devolvieron `f`.

| Rol | LOGIN | REPLICATION | SUPERUSER |
|---|---|---|---|
| dat18_replica | t | t | f |
| dat18_rewind | f | f | f |

### 6.5. Estado WAL final

| Indicador | Resultado observado |
|---|---|
| WAL actual N1-R | `0/304FC78` |
| WAL recibido N1 | `0/304FC78` |
| WAL aplicado N1 | `0/304FC78` |
| Diferencia observada | 0 bytes |
| Emisor | N1-R, application_name `n1` |
| Estado / modalidad | streaming / async |
| Contenedores | running / healthy en ambos |

N1-R conserva valores históricos de recepción y reproducción `0/3040C00` de cuando era réplica; no se interpretan como retraso actual. El retraso actual se evalúa respecto al WAL del primario y al replay de N1.

### 6.6. Verificación automatizada

`02_verificar_estado.ps1` finalizó con código 0. `03_verificar_resincronizacion.ps1` produjo 20 verificaciones aprobadas, 0 fallidas, código 0. Comprueba salud, roles, solo lectura, identidad, timeline, streaming emisor y receptor, registros, ausencia del ID 5, atributos de roles, permisos y alcance de un LSN de referencia. No realiza escrituras; la prueba negativa se ejecutó manualmente.

## 7. Análisis de consistencia y disponibilidad

La replicación asíncrona permite que el primario confirme operaciones sin esperar necesariamente su reproducción en la réplica. El failover controlado y el mantenimiento de un único primario evitan escrituras concurrentes en este escenario. Durante la detención de N1 se escribieron datos en N1-R tras la promoción. La recuperación comprobó convergencia de datos y WAL, no una garantía de consistencia fuerte entre nodos en todo instante. El resultado no demuestra por sí solo una clasificación CAP universal ni ausencia de pérdida de datos bajo fallos abruptos.

## 8. Evidencias

Las evidencias correspondientes a la implementación y las pruebas de DAT-18 se encuentran en:

`docs/ingenieria/evidencias_ingenieria/issue_69/`

Se revisaron 80 capturas originales y se seleccionaron 36 imágenes PNG representativas, eliminando capturas redundantes.

| Numeración | Evidencias |
|---|---|
| 01–07 | Configuración inicial, seguridad y preparación de la réplica. |
| 08–14 | Estado inicial, streaming, registros y permisos temporales. |
| 15–18 | Detención del primario, promoción, cambio de timeline y nueva escritura. |
| 19–22 | Inspección del antiguo primario, simulación de pg_rewind, respaldo y ejecución. |
| 23–25 | Reconfiguración del antiguo primario como réplica. |
| 26–30 | Resincronización, inversión de roles y recuperación de registros. |
| 31–35 | Escritura rechazada, revocación de permisos y sincronización WAL. |
| 36 | Verificación automatizada final: 20 aprobadas, 0 fallidas y código de salida 0. |

Todas las imágenes utilizan el prefijo `issue69_`.

Las evidencias respaldan los resultados registrados en este documento y en la bitácora de ejecución.

## 9. Limitaciones y trabajo posterior

- No se provocó divergencia de escrituras del antiguo primario después de la promoción; no se demostró copia física de bloques mediante rewind.
- No se ensayó una nueva copia base como método alternativo de recuperación.
- El respaldo está en el mismo volumen; no sustituye una copia externa.
- No se midieron RTO/RPO ni se garantiza retraso WAL cero permanente.
- No se automatizó el failover ni se probó un entorno de producción.
- El inventario gráfico está completo y la integración a main se realizó mediante el PR #77, con el commit `70630f9`. El cierre del Issue #69 permanece pendiente.

## 10. Conclusión

Se recuperó N1 como réplica física de N1-R y se comprobó la continuidad de cuatro registros, el rechazo de escrituras en la réplica y la revocación de permisos de recuperación. Los nodos finalizaron saludables, en timeline 2 y con diferencia WAL observada de 0 bytes. Las veinte verificaciones automatizadas fueron aprobadas. El resultado demuestra una reincorporación satisfactoria para el escenario controlado, no una reparación de bloques divergentes por pg_rewind.

**Referencias técnicas:** [pg_rewind](https://www.postgresql.org/docs/18/app-pgrewind.html), [pg_basebackup](https://www.postgresql.org/docs/18/app-pgbasebackup.html), [warm standby](https://www.postgresql.org/docs/18/warm-standby.html).
