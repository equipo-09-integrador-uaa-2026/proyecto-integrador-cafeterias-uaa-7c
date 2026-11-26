# DAT-17 — Partición de red entre nodos PostgreSQL

**Proyecto:** Sistema multiplataforma de Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda (18/11/2026)  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #66  
**Fecha de ejecución:** 25/11/2026  
**Rama:** `feature/dat17-particion-red-postgresql`

## 1. Objetivo

Implementar y verificar una partición de red controlada entre un primario PostgreSQL y una réplica física asíncrona. Evaluar la continuidad de las operaciones, el desfase temporal de los datos y el comportamiento de los roles durante la interrupción.

## 2. Contexto y alcance

DAT-13 (Issue #38) establece la arquitectura y el análisis CAP; DAT-15 (#51) implementa replicación primario-secundario; DAT-16 (#54) verifica la pérdida del primario y su promoción manual; DAT-32 (#44) implementa fragmentación horizontal. DAT-17 estudia un escenario diferente: los dos procesos PostgreSQL siguen activos, pero no pueden comunicarse entre sí por la red del laboratorio.

El experimento utiliza dos contenedores independientes de las pruebas anteriores, datos sintéticos y acceso mediante psql desde Windows PowerShell. No se modifica la base funcional del sistema de cafeterías ni se promueve la réplica.

## 3. Arquitectura experimental

| Componente | Configuración |
|---|---|
| Motor | PostgreSQL 18.7 (imagen `postgres:18`) |
| Infraestructura | Docker Compose, una computadora |
| Primario N1 | `cafeterias-dat17-n1` |
| Réplica N1-R | `cafeterias-dat17-n1r` |
| Red | `cafeterias-uaa-dat17_red_dat17` |
| Base | `dat17_lab` |
| Replicación | Física, streaming WAL asíncrono |
| Volúmenes | `cafeterias-uaa-dat17_datos_n1` y `cafeterias-uaa-dat17_datos_n1r` |
| Puertos publicados | Ninguno en la configuración del laboratorio |

```text
N1 (primario) -- streaming WAL --> N1-R (standby)
Lectura/escritura                  Solo lectura
Volumen propio                     Volumen propio
```

## 4. Implementación

Se creó una configuración Compose independiente con comprobaciones de salud. Se validó la sintaxis y la exclusión de `.env` por Git. El primario se inicializó primero, se creó `dat17_replica` con LOGIN y REPLICATION sin SUPERUSER, y se añadió una regla de autenticación SCRAM-SHA-256 para replicación en `pg_hba.conf`. La conexión mediante `IDENTIFY_SYSTEM` fue satisfactoria.

La copia física mediante `pg_basebackup -Fp -Xs -P -R -W` finalizó al 100 % (31 690 kB). Se comprobó `standby.signal` y se configuró `.pgpass` con permisos 600. La contraseña permaneció privada. El volumen de réplica fue creado manualmente, lo que produjo una advertencia de Compose sin impedir su inicio.

Se crearon tres scripts:

| Archivo | Función |
|---|---|
| `01_datos_prueba.sql` | Crear tabla de prueba y cargar registros iniciales A y B. |
| `02_verificar_estado.ps1` | Consultar contenedores, roles, modos, registros y posiciones WAL. |
| `03_verificar_particion.ps1` | Evaluar 15 condiciones del estado durante la partición, con código de salida 0 o 1. |

El procedimiento completo se describe en el [README del laboratorio](../../database/postgresql/particion_red_dat17/README.md).

## 5. Datos de prueba

Tabla `prueba_particion_dat17`, con `id INTEGER PRIMARY KEY` y `descripcion TEXT NOT NULL`.

| ID | Descripción | Operación |
|---|---|---|
| 1 | Registro inicial A | Insertado antes de la partición. |
| 2 | Registro inicial B | Insertado antes de la partición. |
| 3 | Registro C durante la particion | Insertado en N1 durante la interrupción. |
| 4 | Escritura no permitida en replica | Intento rechazado en N1-R. |

## 6. Pruebas y resultados

### 6.1. Estado inicial

Ambos contenedores se encontraron saludables. N1 presentó `pg_is_in_recovery() = f` y `transaction_read_only = off`. N1-R presentó `t` y `on`, respectivamente. El primario reportó `streaming / async` y la réplica reportó `streaming`, origen `n1:5432`.

Los registros A y B se encontraron en ambos nodos. Las posiciones WAL generada, recibida y aplicada coincidieron en `0/3036428` en las consultas realizadas.

### 6.2. Interrupción de red

Se verificó que N1 tenía IP `172.20.0.2/16` y N1-R `172.20.0.3/16`. Se ejecutó `docker network disconnect` exclusivamente sobre N1-R. La inspección posterior mostró únicamente N1 en la red; ambos contenedores permanecieron saludables.

Las consultas a `pg_stat_replication` y `pg_stat_wal_receiver` devolvieron cero filas. Los parámetros `wal_sender_timeout` y `wal_receiver_timeout` mostraron `1min`. No se midió la duración exacta de detección.

### 6.3. Operaciones positivas y negativas

| Prueba | Resultado observado |
|---|---|
| Insertar C en N1 | `INSERT 0 1` |
| Consultar N1 | Registros 1, 2 y 3 |
| Consultar N1-R | Registros 1 y 2 |
| Insertar ID 4 en N1-R | `ERROR: cannot execute INSERT in a read-only transaction` |
| Código de salida del intento rechazado | 1 |
| Roles durante la partición | N1 `f`; N1-R `t` |

La ausencia del registro C en la réplica demuestra desfase de los datos. La escritura rechazada y los roles observados muestran que no hubo doble primario en este escenario; no prueban protección automática contra split-brain.

### 6.4. Diferencia de WAL

Se consultaron `pg_current_wal_lsn()`, `pg_last_wal_receive_lsn()` y `pg_last_wal_replay_lsn()`. La distancia se obtuvo con `pg_wal_lsn_diff()`.

| Momento | Generado en N1 | Recibido en N1-R | Aplicado en N1-R | Diferencia generado-aplicado |
|---|---|---|---|---:|
| Antes | `0/3036428` | `0/3036428` | `0/3036428` | 0 bytes |
| Durante | `0/3036870` | `0/3036568` | `0/3036568` | 776 bytes |
| Después | `0/3036870` | `0/3036870` | `0/3036870` | 0 bytes |

La diferencia de 776 bytes representa distancia entre posiciones WAL observadas, no tamaño exacto de datos de negocio perdidos, número de transacciones ni tiempo de retraso. Las consultas fueron secuenciales y corresponden a las muestras tomadas en este experimento.

### 6.5. Verificación automatizada

| Grupo | Aprobadas |
|---|---:|
| Contenedores activos | 2 |
| Membresía de red | 2 |
| Roles PostgreSQL | 2 |
| Modos de operación | 2 |
| Ausencia de conexiones WAL | 2 |
| Registros de prueba | 4 |
| Diferencia WAL positiva | 1 |
| **Total** | **15** |

Resultado: 15 aprobadas, 0 fallidas, código de salida 0. El script verifica el estado observado, no ejecuta por sí mismo la desconexión ni el intento de escritura negativa.

### 6.6. Restablecimiento

Se reconectó N1-R a la misma red con alias `n1r`. Ambos contenedores permanecieron activos, se restableció el streaming asíncrono y la réplica recibió el registro C. Las posiciones WAL finales observadas coincidieron. N1-R siguió en recuperación y modo de solo lectura. No se reiniciaron ni promovieron los nodos durante la prueba de partición.

## 7. Análisis CAP

En presencia de una partición, no se puede garantizar simultáneamente disponibilidad de todas las operaciones y consistencia fuerte entre todos los nodos. En este laboratorio la replicación asíncrona permitió al primario aceptar escrituras mientras la réplica conservaba una vista anterior de los datos. La lectura local en N1-R siguió siendo posible, pero no devolvió la escritura más reciente.

Este comportamiento evidencia un compromiso entre disponibilidad de escritura en N1 y consistencia fuerte de las lecturas entre nodos. La réplica no acepta escrituras y el acceso se comprobó localmente mediante `docker exec`; por ello no corresponde clasificar todo el sistema como AP ni afirmar que todos los clientes conservan disponibilidad. Debe contrastarse la política de lectura del catálogo y las operaciones críticas de pedidos con la postura arquitectónica de DAT-13. Para operaciones que requieran datos actualizados, una réplica desfasada no debe considerarse una fuente equivalente al primario.

El restablecimiento observado muestra convergencia de los registros de prueba una vez recuperada la comunicación, bajo las condiciones del laboratorio y con WAL disponible. No demuestra una garantía general de consistencia eventual bajo cualquier fallo.

## 8. Evidencias

Se seleccionaron 32 capturas PNG originales, sin modificaciones, en `evidencias_ingenieria/issue_66/`. Las principales se vinculan a continuación; la relación cronológica completa se encuentra en la [bitácora](bitacora_particion_dat17.md).

| Evidencia | Archivo |
|---|---|
| Copia base | [issue66_copia_base.png](evidencias_ingenieria/issue_66/issue66_copia_base.png) |
| Estado inicial | [Parte 1](evidencias_ingenieria/issue_66/issue66_estado_inicial_1.png), [Parte 2](evidencias_ingenieria/issue_66/issue66_estado_inicial_2.png) |
| Desconexión | [issue66_desconexion_replica.png](evidencias_ingenieria/issue_66/issue66_desconexion_replica.png) |
| Diferencia de datos | [N1](evidencias_ingenieria/issue_66/issue66_datos_primario_particion.png), [N1-R](evidencias_ingenieria/issue_66/issue66_datos_replica_particion.png) |
| Prueba negativa | [Rechazo](evidencias_ingenieria/issue_66/issue66_rechazo_escritura_replica.png), [Código de salida](evidencias_ingenieria/issue_66/issue66_codigo_salida_prueba_negativa.png) |
| Diferencia WAL | [issue66_diferencia_wal_bytes.png](evidencias_ingenieria/issue_66/issue66_diferencia_wal_bytes.png) |
| Verificación automatizada | [issue66_verificacion_automatizada.png](evidencias_ingenieria/issue_66/issue66_verificacion_automatizada.png) |
| Reconexión | [issue66_red_restaurada.png](evidencias_ingenieria/issue_66/issue66_red_restaurada.png) |
| Estado final | [Parte 1](evidencias_ingenieria/issue_66/issue66_estado_final_1.png), [Parte 2](evidencias_ingenieria/issue_66/issue66_estado_final_2.png) |

## 9. Limitaciones y trabajo posterior

- Laboratorio de dos contenedores en una computadora, sin tráfico real de Flutter o FastAPI.
- No se midió latencia, disponibilidad de clientes remotos, RTO ni RPO.
- No se verificaron particiones prolongadas, agotamiento de WAL ni fallos simultáneos.
- No se implementó promoción automática, quorum o fencing.
- SCRAM-SHA-256 no equivale a cifrado TLS del tráfico.
- No se demuestra recuperación del antiguo primario después de un failover; la validación detallada de resincronización corresponde a DAT-18 y la promoción a DAT-33 según sus criterios específicos.

## 10. Conclusión

Se verificó una partición de red sin detener los nodos. N1 aceptó una nueva escritura, N1-R conservó dos registros y rechazó escrituras, y se observó una diferencia WAL de 776 bytes. Las 15 verificaciones automatizadas resultaron satisfactorias. Después de la reconexión, el registro C estuvo disponible en ambos nodos y las posiciones WAL observadas coincidieron.

Los resultados cumplen el objetivo experimental de DAT-17; la revisión, trazabilidad e integración mediante PR deben completarse antes del cierre del Issue #66.
