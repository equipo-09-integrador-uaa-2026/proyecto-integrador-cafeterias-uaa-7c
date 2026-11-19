
# Prueba de pérdida del nodo primario PostgreSQL — DAT-16

**Proyecto:** Sistema multiplataforma de Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda  
**Responsable:** Vanessa Carolina Torres Rojas  
**Issue:** #54 — DAT-16  
**Fecha de ejecución:** 18–19 de noviembre de 2026  
**Estado:** Prueba experimental de failover manual realizada y verificada.

## 1. Objetivo

Implementar y verificar una prueba controlada de pérdida del nodo primario PostgreSQL, utilizando Docker Compose y replicación física asíncrona mediante streaming WAL.

La prueba consiste en detener el primario N1, promover manualmente la réplica N1-R y comprobar que los datos previamente replicados permanecen disponibles y que el nuevo primario puede realizar operaciones de escritura.

La implementación busca demostrar un procedimiento básico de recuperación del servicio de escritura ante la pérdida del primario, sin afirmar que exista failover automático o alta disponibilidad física.

## 2. Antecedentes

En DAT-09 se diseñó una arquitectura distribuida para el sistema Cafeterías UAA, considerando nodos lógicos N0–N3 y diferentes requisitos de consistencia y disponibilidad.

En DAT-11 se implementó una primera fragmentación horizontal de pedidos por campus utilizando instancias PostgreSQL independientes mediante Docker Compose.

Posteriormente, en DAT-12 se configuró una réplica física asíncrona de N1 denominada N1-R, comprobando la reproducción automática de cambios mediante WAL.

DAT-16 utiliza los conocimientos de las actividades anteriores para demostrar qué ocurre cuando el nodo primario deja de estar disponible.

Para evitar riesgos sobre los datos y la configuración existentes, se creó un laboratorio independiente de DAT-11 y DAT-12.

## 3. Herramientas utilizadas

| Herramienta | Configuración | Función |
|---|---|---|
| PostgreSQL | Imagen oficial `postgres:18` | Base de datos primaria y réplica |
| Docker | Contenedores independientes | Aislamiento del laboratorio |
| Docker Compose | Proyecto `cafeterias-uaa-dat16` | Configuración y administración de servicios |
| PowerShell | Windows | Ejecución de comandos y pruebas |
| SQL | PostgreSQL | Creación, inserción y consulta de registros |
| Visual Studio Code | Entorno de desarrollo | Organización de archivos y documentación |
| Git y GitHub | Rama e Issue independientes | Control de versiones y trazabilidad |

Las pruebas se realizaron en una sola computadora.

## 4. Arquitectura del laboratorio

### 4.1. Nodos utilizados

| Nodo | Contenedor | Función inicial |
|---|---|---|
| N1 | `cafeterias-dat16-n1` | Primario |
| N1-R | `cafeterias-dat16-n1r` | Réplica física de solo lectura |

El primario N1 recibe las operaciones de escritura y transmite los registros WAL a N1-R.

La réplica reproduce los cambios recibidos y permite consultar los datos mientras se encuentra en modo recuperación.

### 4.2. Recursos Docker

El laboratorio utiliza los siguientes recursos:

| Recurso | Identificador |
|---|---|
| Proyecto Docker Compose | `cafeterias-uaa-dat16` |
| Red | `cafeterias-uaa-dat16_red_dat16` |
| Volumen del primario | `cafeterias-uaa-dat16_datos_n1` |
| Volumen de la réplica | `cafeterias-uaa-dat16_datos_n1r` |
| Base de datos | `dat16_lab` |
| Usuario administrador | `dat16` |
| Usuario de replicación | `dat16_replica` |

Los contenedores y volúmenes son independientes de los utilizados en DAT-11 y DAT-12.

No se publicaron puertos adicionales en el equipo anfitrión.

## 5. Configuración del primario N1

### 5.1. Inicialización

El primario se inició mediante:

`docker compose up -d n1`

Se esperó hasta obtener el estado `Up (healthy)`.

La consulta:

`SELECT pg_is_in_recovery();`

devolvió:

`f`

Esto confirmó que N1 funcionaba como primario y no se encontraba en modo recuperación.

### 5.2. Usuario de replicación

Se creó el usuario:

`dat16_replica`

Con las propiedades:

- `LOGIN = true`
- `REPLICATION = true`
- `SUPERUSER = false`

La contraseña se configuró de manera interactiva mediante `\password`, sin almacenarla directamente en los scripts versionados.

### 5.3. Configuración de acceso

Se identificó el archivo:

`/var/lib/postgresql/18/docker/pg_hba.conf`

Se agregó la regla:

```text
host replication dat16_replica samenet scram-sha-256
```

Posteriormente se ejecutó `pg_reload_conf()` y se comprobó la configuración mediante `pg_hba_file_rules`.

La regla apareció correctamente registrada, sin errores.

La autorización `samenet` se utilizó únicamente en el laboratorio local. Para producción sería necesario restringir las direcciones autorizadas.

### 5.4. Validación de autenticación

Se realizó una conexión desde un contenedor temporal de PostgreSQL conectado a la red de DAT-16.

Se ejecutó:

`IDENTIFY_SYSTEM`

La operación devolvió los campos `systemid`, `timeline` y `xlogpos`.

Esto confirmó que el usuario de replicación podía autenticarse y establecer una conexión válida con el primario.

## 6. Preparación de la réplica N1-R

### 6.1. Volumen independiente

Se creó el volumen:

`cafeterias-uaa-dat16_datos_n1r`

El volumen se utilizó exclusivamente para almacenar los archivos de la réplica.

### 6.2. Copia base

Se ejecutó `pg_basebackup` desde un contenedor temporal, conectándose al primario mediante `dat16_replica`.

Las opciones utilizadas fueron:

- `-Fp`: formato plano.
- `-Xs`: transmisión de WAL durante el respaldo.
- `-P`: visualización del progreso.
- `-R`: preparación del modo standby.
- `-W`: solicitud interactiva de contraseña.

La operación finalizó correctamente:

`31690/31690 kB (100%), 1/1 tablespace`

Se verificó la existencia de:

`/var/lib/postgresql/18/docker/standby.signal`

Este archivo permitió que N1-R iniciara como réplica.

### 6.3. Autenticación privada

Se creó el archivo `.pgpass` en el volumen privado de N1-R.

El archivo contiene los parámetros de conexión para el usuario `dat16_replica`.

Se configuraron permisos `600` y se verificó que el archivo perteneciera al usuario `postgres`.

La contraseña no fue incorporada al repositorio.

### 6.4. Inicio de la réplica

N1-R se inició mediante:

`docker compose up -d n1r`

El contenedor alcanzó el estado:

`Up (healthy)`

La consulta `pg_is_in_recovery()` devolvió `t`, confirmando que se encontraba en modo recuperación.

## 7. Verificación de replicación antes del fallo

### 7.1. Recepción WAL

En N1-R se consultó:

`pg_stat_wal_receiver`

Los resultados fueron:

| Campo | Resultado |
|---|---|
| `status` | `streaming` |
| `sender_host` | `n1` |
| `sender_port` | `5432` |

Estos valores confirmaron que la réplica recibía WAL desde N1.

### 7.2. Estado del primario

En N1 se consultó:

`pg_stat_replication`

Los valores observados fueron:

| Campo | Resultado |
|---|---|
| `application_name` | `walreceiver` |
| `state` | `streaming` |
| `sync_state` | `async` |

Esto confirmó que se estaba utilizando replicación física asíncrona.

### 7.3. Datos sintéticos

Se creó en N1 la tabla:

`prueba_failover_dat16`

Con los campos:

- `id INTEGER PRIMARY KEY`
- `descripcion TEXT NOT NULL`

Posteriormente se insertó el registro:

| id | descripcion |
|---|---|
| 1 | Registro original antes del failover |

La consulta ejecutada en N1-R mostró el mismo registro.

Esto permitió comprobar que el dato estaba disponible en la réplica antes de iniciar la simulación de fallo.

### 7.4. Solo lectura

Se ejecutó en N1-R:

`SHOW transaction_read_only;`

El resultado fue:

`on`

Esto confirmó que la réplica no estaba habilitada para escrituras mientras permanecía en recuperación.

## 8. Simulación de pérdida del primario

### 8.1. Detención de N1

Se ejecutó:

`docker stop cafeterias-dat16-n1`

Posteriormente se consultó el estado de los contenedores mediante Docker Compose.

Resultados:

| Contenedor | Estado |
|---|---|
| `cafeterias-dat16-n1` | `Exited (0)` |
| `cafeterias-dat16-n1r` | `Up (healthy)` |

Esto demostró que el primario dejó de estar disponible, mientras que la réplica permaneció encendida.

La falla fue simulada mediante una detención controlada del contenedor, no mediante una interrupción física inesperada.

### 8.2. Comportamiento del sistema

Después de detener N1, N1-R continuó disponible como servidor en recuperación.

La réplica no fue promovida automáticamente.

Fue necesario ejecutar una operación manual para convertirla en el nuevo primario.

Este comportamiento corresponde al alcance definido para DAT-16.

## 9. Promoción de N1-R

### 9.1. Promoción manual

Con el antiguo primario N1 detenido, se ejecutó:

```sql
SELECT pg_promote(true, 60);
```

El resultado obtenido fue:

`t`

Esto confirmó que PostgreSQL completó correctamente la promoción.

### 9.2. Verificación del nuevo rol

Después de la promoción se ejecutó:

```sql
SELECT pg_is_in_recovery();
```

El resultado fue:

`f`

Por lo tanto, N1-R dejó de encontrarse en modo recuperación y pasó a funcionar como primario.

La promoción fue manual, sin implementar detección automática de fallas ni elección mediante quorum.

## 10. Continuidad de operaciones

### 10.1. Conservación del registro inicial

Después de promover N1-R, se consultó:

```sql
SELECT *
FROM prueba_failover_dat16;
```

La consulta devolvió:

| id | descripcion |
|---|---|
| 1 | Registro original antes del failover |

Esto confirmó que el dato previamente replicado permanecía disponible después de la promoción.

### 10.2. Nueva operación de escritura

Para comprobar que el nuevo primario aceptaba escrituras, se ejecutó:

```sql
INSERT INTO prueba_failover_dat16 (id, descripcion)
VALUES (2, 'Registro creado despues del failover');
```

PostgreSQL devolvió:

`INSERT 0 1`

La operación se realizó directamente sobre N1-R, después de su promoción.

### 10.3. Verificación de los registros

Se ejecutó:

```sql
SELECT *
FROM prueba_failover_dat16
ORDER BY id;
```

Los resultados fueron:

| id | descripcion |
|---|---|
| 1 | Registro original antes del failover |
| 2 | Registro creado despues del failover |

Se confirmó que el nuevo primario conservó el dato anterior y permitió crear uno nuevo.

Esta prueba demuestra recuperación manual de la capacidad de escritura, pero no continuidad ininterrumpida de las conexiones de una aplicación.

## 11. Prevención de dos primarios activos

Después de la promoción se mantuvo detenido el antiguo N1.

Se verificaron los estados:

| Nodo | Estado final |
|---|---|
| N1 | `Exited (0)` |
| N1-R | `Up (healthy)` |

La consulta `pg_is_in_recovery()` devolvió `f` en N1-R.

Mantener detenido N1 evitó que ambos nodos funcionaran simultáneamente como primarios durante esta prueba.

Esta medida fue manual y no representa un mecanismo automático de prevención de split-brain.

El antiguo primario no debe volver a iniciarse sin un procedimiento controlado de reincorporación.

## 12. Pruebas automatizadas

### 12.1. Script de estado

Se creó:

`database/postgresql/failover_dat16/pruebas/02_verificar_estado.ps1`

Este script consulta:

- El estado de los contenedores.
- El modo de recuperación de N1-R.
- Los registros sintéticos almacenados.

La ejecución mostró:

- N1 detenido.
- N1-R promovido.
- Dos registros disponibles.

### 12.2. Script de verificación de failover

Se creó:

`database/postgresql/failover_dat16/pruebas/03_verificar_failover.ps1`

El script comprueba:

1. Que el primario anterior N1 permanece detenido.
2. Que N1-R ya no está en modo recuperación.
3. Que los dos registros sintéticos esperados están presentes.

La ejecución finalizó con:

```text
=== DAT-16: VERIFICACION DE FAILOVER ===
Primario anterior detenido: Correcto
N1-R promovido a primario: Correcto
Conservacion y continuidad de datos: Correcto

RESULTADO FINAL:
PRUEBA APROBADA: failover manual DAT-16 verificado.
```

La prueba automatizada consulta el estado final. No realiza por sí misma la preparación, la detención ni la promoción.

## 13. Archivos de implementación

La implementación se encuentra en:

`database/postgresql/failover_dat16/`

| Archivo | Función |
|---|---|
| `compose.yaml` | Configuración de N1 y N1-R mediante Docker Compose |
| `.env.example` | Plantilla de configuración sin credenciales reales |
| `README.md` | Procedimiento completo de reproducción del laboratorio |
| `pruebas/01_datos_prueba.sql` | Preparación de datos sintéticos |
| `pruebas/02_verificar_estado.ps1` | Consulta de los estados del laboratorio |
| `pruebas/03_verificar_failover.ps1` | Validación automatizada del estado posterior al failover |

La preparación inicial de replicación y la promoción se ejecutaron mediante comandos manuales documentados en el README.

## 14. Seguridad

Durante el desarrollo se aplicaron las siguientes medidas:

- Uso de datos exclusivamente sintéticos.
- Laboratorio independiente de los nodos DAT-11 y DAT-12.
- Usuario dedicado para replicación.
- Privilegios de replicación sin permisos de superusuario.
- Autenticación mediante `scram-sha-256`.
- Contraseñas introducidas de manera interactiva.
- Archivo `.pgpass` privado con permisos `600`.
- Archivo `.env` excluido mediante Git.
- Volúmenes independientes para primario y réplica.
- Ausencia de puertos adicionales publicados hacia el equipo anfitrión.
- Detención del primario anterior durante y después de la promoción.

La configuración debe endurecerse antes de utilizarse en infraestructura real.


## 15. Evidencias del Issue #54

Las evidencias de la implementación y verificación del failover manual PostgreSQL se encuentran en:

`docs/ingenieria/evidencias_ingenieria/issue_54/`

Se seleccionaron 20 capturas de la ejecución local realizada durante el 18 y 19 de noviembre de 2026.

### 15.1. Configuración del primario

| Evidencia | Descripción |
|---|---|
| [Primario inicial](evidencias_ingenieria/issue_54/issue_54_primario_inicial.png) | Confirmación de que N1 funciona inicialmente como primario PostgreSQL. |
| [Usuario de replicación](evidencias_ingenieria/issue_54/issue_54_usuario_replicacion.png) | Verificación de los permisos de `dat16_replica`. |
| [Regla de acceso](evidencias_ingenieria/issue_54/issue_54_regla_pg_hba.png) | Regla de autenticación `scram-sha-256` reconocida por PostgreSQL. |
| [Conexión IDENTIFY_SYSTEM](evidencias_ingenieria/issue_54/issue_54_conexion_identify_system.png) | Comprobación de la conexión autenticada al primario. |

### 15.2. Preparación de la réplica N1-R

| Evidencia | Descripción |
|---|---|
| [Copia base](evidencias_ingenieria/issue_54/issue_54_copia_base_pg_basebackup.png) | Ejecución de `pg_basebackup` hasta completar el respaldo. |
| [Archivo standby.signal](evidencias_ingenieria/issue_54/issue_54_standby_signal.png) | Preparación de PostgreSQL para iniciar en modo réplica. |
| [Permisos de .pgpass](evidencias_ingenieria/issue_54/issue_54_permisos_pgpass.png) | Verificación de permisos privados del archivo de autenticación. |
| [Modo recuperación](evidencias_ingenieria/issue_54/issue_54_replica_modo_recuperacion.png) | Confirmación de `pg_is_in_recovery() = true` en N1-R. |

### 15.3. Replicación antes de la falla

| Evidencia | Descripción |
|---|---|
| [Recepción WAL](evidencias_ingenieria/issue_54/issue_54_recepcion_wal.png) | Recepción de WAL desde `n1:5432`. |
| [Streaming en N1](evidencias_ingenieria/issue_54/issue_54_streaming_primario.png) | Verificación de `streaming` y replicación `async`. |
| [Registro replicado](evidencias_ingenieria/issue_54/issue_54_registro_antes_fallo.png) | Registro sintético original disponible en N1-R. |
| [Réplica de solo lectura](evidencias_ingenieria/issue_54/issue_54_solo_lectura_antes_fallo.png) | Confirmación de `transaction_read_only = on`. |

### 15.4. Simulación de falla y promoción

| Evidencia | Descripción |
|---|---|
| [Primario detenido](evidencias_ingenieria/issue_54/issue_54_primario_detenido.png) | Comprobación de N1 detenido y N1-R encendido. |
| [Promoción manual](evidencias_ingenieria/issue_54/issue_54_promocion_pg_promote.png) | Ejecución satisfactoria de `pg_promote(true, 60)`. |
| [Nuevo primario](evidencias_ingenieria/issue_54/issue_54_nuevo_primario.png) | Verificación de `pg_is_in_recovery() = false` después de la promoción. |

### 15.5. Continuidad de operaciones

| Evidencia | Descripción |
|---|---|
| [Dato conservado](evidencias_ingenieria/issue_54/issue_54_dato_conservado.png) | Conservación del registro original después del failover. |
| [Nueva escritura](evidencias_ingenieria/issue_54/issue_54_escritura_despues_fallo.png) | Inserción de un segundo registro en el primario promovido. |
| [Dos registros disponibles](evidencias_ingenieria/issue_54/issue_54_dos_registros_despues_fallo.png) | Consulta de los registros anteriores y posteriores al failover. |

### 15.6. Verificaciones automatizadas

| Evidencia | Descripción |
|---|---|
| [Verificación del estado](evidencias_ingenieria/issue_54/issue_54_verificacion_estado.png) | Ejecución de `02_verificar_estado.ps1` y consulta del estado final. |
| [Prueba automatizada aprobada](evidencias_ingenieria/issue_54/issue_54_prueba_automatizada_aprobada.png) | Resultado satisfactorio de `03_verificar_failover.ps1`. |

### 15.7. Resultados demostrados

Las evidencias permiten comprobar que:

- N1 funcionaba inicialmente como primario.
- N1-R recibió datos mediante streaming WAL asíncrono.
- El registro sintético inicial estaba disponible en la réplica.
- El primario N1 fue detenido de forma controlada.
- N1-R fue promovido manualmente mediante `pg_promote()`.
- El registro original permaneció disponible después de la promoción.
- El nuevo primario aceptó una nueva operación de escritura.
- El primario anterior permaneció detenido.
- La verificación automatizada finalizó correctamente.

Las capturas documentan un failover manual experimental. No demuestran failover automático, tolerancia a fallos físicos independientes ni garantía de pérdida de datos cero.

No se incluyen contraseñas privadas, archivos `.env` ni el contenido de `.pgpass`.


## 16. Limitaciones

La implementación corresponde a una prueba experimental de failover manual.

No se implementaron:

- Failover automático.
- Elección automática de primario.
- Consenso o quorum.
- Protección automática contra split-brain.
- Redirección automática de clientes.
- Integración del failover con la API Python.
- Reincorporación del primario anterior.
- Resincronización después de una divergencia de datos.
- Replicación síncrona.
- Garantía de pérdida de datos cero.
- Monitoreo continuo de fallas.
- Alta disponibilidad entre máquinas físicas independientes.
- Pruebas de fallos eléctricos o de red inesperados.

Debido a que la replicación es asíncrona, las transacciones confirmadas en el primario pero todavía no reproducidas en la réplica podrían perderse durante un fallo real.

En esta prueba se verificó que el registro inicial ya estaba presente en N1-R antes de detener N1.

El laboratorio no demuestra recuperación automática de clientes ni continuidad sin interrupciones.

## 17. Relación con actividades posteriores

Los resultados obtenidos sirven como base para pruebas adicionales relacionadas con:

- DAT-17: particiones de red.
- DAT-18: resincronización.
- DAT-19: monitoreo de salud de nodos.
- DAT-33: recuperación, promoción y continuidad en escenarios ampliados.

Estas actividades deberán implementarse y verificarse por separado.

## 18. Conclusión

Se implementó y verificó una prueba controlada de pérdida del nodo primario PostgreSQL mediante Docker Compose.

Inicialmente se configuró N1 como primario y N1-R como réplica física asíncrona. Se comprobó la transmisión WAL, la reproducción de un registro sintético y el modo de solo lectura de N1-R.

Posteriormente se detuvo el primario N1 y se promovió manualmente N1-R utilizando `pg_promote()`.

Las pruebas confirmaron que N1-R asumió correctamente el papel de primario, conservó los datos previamente replicados y aceptó nuevas operaciones de escritura.

Se mantuvo detenido el antiguo primario durante toda la prueba posterior a la promoción, evitando la ejecución simultánea de dos primarios en el laboratorio.

La verificación automatizada finalizó correctamente.

La implementación demuestra un procedimiento manual de recuperación de la capacidad de escritura, pero no constituye un mecanismo automático de alta disponibilidad.

## 19. Referencias internas

- Issue #54 — DAT-16.
- Issue #51 — DAT-12.
- Issue #44 — DAT-11.
- Issue #38 — DAT-09.
- `database/postgresql/failover_dat16/README.md`
- `database/postgresql/failover_dat16/compose.yaml`
- `database/postgresql/failover_dat16/pruebas/`
- `docs/ingenieria/replicacion_postgresql.md`
- `docs/ingenieria/fragmentacion_horizontal_postgresql.md`
- `docs/ingenieria/arquitectura_distribuida_postgresql.md`
- `docs/registro_decisiones.md`
- `docs/bitacora_ia.md`
