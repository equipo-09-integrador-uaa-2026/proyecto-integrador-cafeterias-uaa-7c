
# Monitoreo de estado, procesos y conectividad de nodos PostgreSQL — DAT-19

**Proyecto:** Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda  
**Rúbrica:** DAT-19  
**Issue:** #72  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Fecha:** 26/11/2026

## 1. Requisito de la rúbrica

Registrar estado primario/réplica, procesos y conectividad.

## 2. Objetivo

Implementar un mecanismo de monitoreo que permita conocer el estado operativo de los nodos PostgreSQL, identificar sus roles, consultar sus procesos internos y verificar la conectividad dentro de la arquitectura distribuida del sistema Cafeterías UAA.

## 3. Contexto

Las actividades anteriores permitieron implementar y comprobar distintos componentes de la arquitectura distribuida:

- DAT-13: arquitectura distribuida y postura CAP.
- DAT-32: fragmentación horizontal por campus.
- DAT-15: replicación física asíncrona.
- DAT-16: pérdida del primario y promoción de la réplica.
- DAT-17: partición de red y recuperación de conectividad.

DAT-19 consolida las consultas de diagnóstico utilizadas anteriormente mediante un mecanismo de monitoreo configurable y reproducible.

Se reutilizó el laboratorio DAT-17 y un contenedor detenido de DAT-16, evitando crear infraestructura adicional.

## 4. Arquitectura utilizada

| Nodo | Contenedor | Función |
|---|---|---|
| DAT17-N1 | cafeterias-dat17-n1 | Primario |
| DAT17-N1R | cafeterias-dat17-n1r | Réplica física asíncrona |
| DAT16-N1 | cafeterias-dat16-n1 | Nodo previamente detenido |

Los nodos DAT-17 utilizan la red `cafeterias-uaa-dat17_red_dat17`.

Durante el estado normal se observaron las siguientes direcciones:

- N1: 172.20.0.2.
- N1-R: 172.20.0.3.

Las conexiones se realizan mediante los nombres de host `n1` y `n1r`, evitando depender de direcciones IP que pueden cambiar.

## 5. Herramientas utilizadas

| Herramienta | Función |
|---|---|
| PostgreSQL 18 | Motor de base de datos distribuida. |
| Docker | Administración y consulta del estado de los contenedores. |
| Docker Compose | Organización de los laboratorios. |
| PowerShell | Automatización del monitoreo y las verificaciones. |
| JSON | Configuración y almacenamiento detallado de resultados. |
| CSV | Exportación de resúmenes tabulares. |
| Git y GitHub | Versionamiento, documentación y trazabilidad. |

## 6. Implementación

### 6.1. Configuración de los nodos

El archivo `nodos.example.json` define los contenedores, bases de datos, usuarios, puertos, roles esperados, condiciones de replicación y hosts remotos.

Se establecieron los siguientes parámetros experimentales:

- Tiempo de espera de conexión: cinco segundos.
- Umbral de retraso WAL: 1 048 576 bytes.

Estos parámetros son configurables y no constituyen límites obligatorios establecidos por PostgreSQL.

### 6.2. Indicadores de monitoreo

| Código | Indicador | Herramienta o consulta |
|---|---|---|
| MON-01 | Existencia del contenedor | docker inspect |
| MON-02 | Estado de ejecución | docker inspect |
| MON-03 | Estado de salud | Docker Healthcheck |
| MON-04 | Disponibilidad PostgreSQL | pg_isready |
| MON-05 | Conectividad SQL | psql |
| MON-06 | Rol primario/réplica | pg_is_in_recovery() |
| MON-07 | Modo de solo lectura | Indicadores de recuperación y sesión SQL |
| MON-08 | Tiempo de actividad | pg_postmaster_start_time() |
| MON-09 | Procesos del contenedor | docker top |
| MON-10 | Procesos internos | pg_stat_activity |
| MON-11 | Envío WAL | pg_stat_replication |
| MON-12 | Recepción WAL | pg_stat_wal_receiver |
| MON-13 | Diferencia WAL | pg_wal_lsn_diff() |
| MON-14 | Conectividad entre nodos | pg_isready remoto |
| MON-15 | Fecha y hora | PowerShell |

Los identificadores MON son convenciones internas de la implementación.

### 6.3. Identificación de roles

La función `pg_is_in_recovery()` permite distinguir los nodos:

- `false`: nodo fuera de recuperación, correspondiente al primario del laboratorio.
- `true`: nodo en recuperación, correspondiente a la réplica.

Durante las consultas independientes se comprobó que el primario tenía `transaction_read_only = off` y la réplica `transaction_read_only = on`.

Las sesiones SQL utilizadas por el monitor se configuraron en modo de solo lectura para evitar modificaciones accidentales.

### 6.4. Procesos internos

Se utilizaron `docker top` y la vista `pg_stat_activity` para identificar los procesos de PostgreSQL.

En condiciones normales se observaron los siguientes procesos:

| Proceso | Primario | Réplica |
|---|---:|---:|
| autovacuum launcher | 1 | 0 |
| background writer | 1 | 1 |
| checkpointer | 1 | 1 |
| io worker | 3 | 3 |
| logical replication launcher | 1 | 0 |
| walsender | 1 | 0 |
| walwriter | 1 | 0 |
| startup | 0 | 1 |
| walreceiver | 0 | 1 |
| Total | 9 | 7 |

Las cantidades corresponden a las mediciones realizadas y pueden variar durante otras ejecuciones.

El proceso `walsender` permite enviar registros WAL desde el primario y `walreceiver` permite recibirlos en la réplica.

Se excluyeron los procesos `client backend` de esta consulta, debido a que el análisis de usuarios y sesiones durante cargas corresponde a DAT-20.

### 6.5. Conectividad

La disponibilidad del servicio se comprobó mediante `pg_isready`.

Se realizaron comprobaciones locales dentro de cada contenedor y comprobaciones remotas en ambas direcciones.

| Código de salida | Significado |
|---|---|
| 0 | El servicio acepta conexiones. |
| 1 | El servicio rechaza conexiones. |
| 2 | No se obtuvo respuesta. |
| 3 | No se realizó el intento de conexión. |

La disponibilidad reportada por `pg_isready` no garantiza por sí sola una autenticación SQL exitosa. Por ello se complementó con consultas mediante `psql`.

### 6.6. Monitoreo de replicación

Se consultaron las vistas:

- `pg_stat_replication`.
- `pg_stat_wal_receiver`.

Estas consultas permitieron identificar el estado de streaming, modalidad de replicación, origen de los registros WAL y posiciones de envío, escritura, persistencia y aplicación.

El retraso total observado desde el primario se obtuvo mediante la diferencia entre su posición WAL actual y la posición aplicada reportada por la réplica.

Cuando la información necesaria no estaba disponible, se conservó el valor nulo en lugar de reportar incorrectamente cero bytes.

### 6.7. Clasificación de salud

| Estado | Condición general |
|---|---|
| SALUDABLE | Nodo operativo con indicadores esperados satisfechos. |
| DEGRADADO | Nodo disponible con problemas de comunicación, replicación o diagnóstico. |
| NO DISPONIBLE | Contenedor detenido o servicio inaccesible. |
| NO CONFIGURADO | Contenedor indicado inexistente. |

La clasificación considera indicadores adicionales al Healthcheck de Docker.

### 6.8. Automatización

Se implementaron dos scripts:

- `monitorear_nodos.ps1`: recopila indicadores, clasifica los nodos y exporta los resultados.
- `verificar_monitoreo.ps1`: comprueba automáticamente las condiciones esperadas de los escenarios Normal, RedInterrumpida y ReplicaDetenida.

## 7. Pruebas realizadas

| Código | Prueba | Resultado |
|---|---|---|
| P01 | Monitoreo normal | Aprobada |
| P02 | Detección de nodo previamente detenido | Aprobada |
| P03 | Interrupción de red | Aprobada |
| P04 | Recuperación de conectividad | Aprobada |
| P05 | Detección de réplica detenida | Aprobada |
| P06 | Recuperación de réplica | Aprobada |
| P07 | Detección de contenedor inexistente | Aprobada manualmente |
| P08 | Conservación de datos | Aprobada |
| P09 | Verificación final | Aprobada con observación WAL |

### 7.1. Estado normal

El primario y la réplica fueron clasificados como SALUDABLES.

El contenedor detenido de DAT-16 fue clasificado como NO DISPONIBLE.

La replicación se encontraba en streaming asíncrono.

### 7.2. Interrupción de red

Se desconectó temporalmente la réplica DAT-17 de su red Docker.

Ambos contenedores permanecieron activos y con Healthcheck saludable, pero perdieron la comunicación remota.

Los indicadores observados fueron:

- Código de conectividad remota: 2.
- Ausencia de conexión de replicación activa.
- Ausencia de walsender y walreceiver.
- Clasificación DEGRADADO en ambos nodos.
- Retraso total WAL no disponible.

Después de reconectar la réplica se recuperó la conectividad y el streaming.

### 7.3. Réplica detenida

Se detuvo únicamente el contenedor `cafeterias-dat17-n1r`.

El monitor clasificó al primario como DEGRADADO y a la réplica como NO DISPONIBLE.

Posteriormente se inició nuevamente la réplica y se comprobó la recuperación del streaming y la conservación de los roles originales.

### 7.4. Contenedor inexistente

Se agregó un nodo ficticio a un archivo JSON temporal.

Docker confirmó que el contenedor no existía mediante un código de salida 1.

El monitor lo clasificó como NO CONFIGURADO y continuó consultando los demás nodos.

No se modificó la configuración original.

### 7.5. Conservación de datos

Antes y después de las simulaciones se consultó la tabla `prueba_particion_dat17`.

Los registros permanecieron iguales en ambos nodos.

| Indicador | Inicial | Final |
|---|---|---|
| Registros en primario | 3 | 3 |
| Registros en réplica | 3 | 3 |
| Huellas de datos | Iguales | Iguales |

Huella MD5 obtenida:

    e543395ab38b9b9dba7602c3bfbe0836

MD5 se utilizó únicamente como mecanismo de comparación de los datos del laboratorio, no como mecanismo de seguridad criptográfica.

## 8. Resultados de las verificaciones automatizadas

| Escenario | Aprobadas | Fallidas | Código de salida |
|---|---:|---:|---:|
| Normal inicial | 33 | 0 | 0 |
| Red interrumpida | 29 | 0 | 0 |
| Recuperación de red | 33 | 0 | 0 |
| Réplica detenida | 22 | 0 | 0 |
| Recuperación de réplica | 33 | 0 | 0 |
| Verificación final | 33 | 0 | 0 |

## 9. Estado final

| Indicador | Resultado |
|---|---|
| Primario DAT-17 | SALUDABLE |
| Réplica DAT-17 | SALUDABLE |
| Nodo detenido DAT-16 | NO DISPONIBLE |
| Replicación | streaming |
| Modalidad | async |
| Línea de tiempo observada | 1 |
| Retraso total desde el primario | 0 bytes |
| Registros conservados | 3 en cada nodo |
| Verificación final | 33 aprobadas, 0 fallidas |
| Código de salida | 0 |

No se promovieron réplicas ni se modificaron los registros de la tabla de prueba.

## 10. Incidencias y observaciones

### 10.1. Inicialización de la ruta JSON

La primera ejecución del monitor produjo el error:

    ParameterArgumentValidationErrorEmptyStringNotAllowed

El error ocurrió porque `$PSScriptRoot` se encontraba vacío durante la evaluación del valor predeterminado del parámetro de configuración.

Se corrigió inicializando la ruta dentro del cuerpo del script, después del bloque `param()`.

Las ejecuciones posteriores fueron satisfactorias.

### 10.2. Diferencia WAL negativa

Después del reinicio de la réplica se observaron los siguientes valores:

- WAL recibido: `0/3000000`.
- WAL aplicado: `0/3037968`.
- Diferencia local: -227 688 bytes.

Esta diferencia negativa no representa una cantidad real de WAL pendiente de aplicación.

Las posiciones corresponden a indicadores distintos y pueden no ser directamente comparables después del reinicio.

El valor se conservó en las evidencias originales y se documenta como una limitación de la métrica local.

La replicación permaneció en streaming y el retraso total observado desde el primario fue de cero bytes.

La observación no invalida las pruebas de roles, procesos, conectividad ni conservación de los registros.

## 11. Seguridad y limitaciones

- Se utilizaron datos sintéticos.
- Las sesiones SQL del monitor se ejecutaron en modo de solo lectura.
- No se incorporaron contraseñas en la configuración de ejemplo.
- Se reutilizaron las cuentas existentes del laboratorio; la separación de cuentas de mínimos privilegios corresponde a DAT-24.
- El monitoreo corresponde a mediciones puntuales.
- Los nodos monitoreados pertenecen a laboratorios experimentales.
- No se demuestra el monitoreo de todos los fragmentos del sistema definitivo.
- No se implementó recuperación automática ni promoción de réplicas.
- No se demuestra una garantía permanente de retraso cero.
- No se implementaron herramientas externas como Prometheus o Grafana.

## 12. Cumplimiento de DAT-19

| Requisito | Implementación y evidencia |
|---|---|
| Registrar estado primario/réplica | Identificación de roles, disponibilidad, recuperación y estado de salud. |
| Registrar procesos | Consultas de procesos Docker, pg_stat_activity, walsender y walreceiver. |
| Registrar conectividad | Comprobaciones locales, remotas, SQL y estado de streaming. |

Los tres componentes del requisito fueron implementados y comprobados en el laboratorio PostgreSQL.

## 13. Evidencias y referencias

- [Implementación y guía de ejecución](../../database/postgresql/monitoreo_dat19/README.md)
- [Bitácora de ejecución](bitacora_monitoreo_dat19.md)
- [Evidencias del Issue #72](evidencias_ingenieria/issue_72/)
- [Issue #72](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/issues/72)

## 14. Conclusión

La implementación permite registrar el estado primario/réplica, los procesos internos y la conectividad de los nodos PostgreSQL.

Las pruebas demostraron que un nodo puede permanecer disponible localmente y presentar simultáneamente una falla de comunicación o replicación, situación que fue identificada correctamente por el monitor.

Después de las simulaciones se recuperó el funcionamiento normal del laboratorio y se comprobó la conservación de los datos originales, cumpliendo el objetivo experimental de DAT-19.
