
# Replicación PostgreSQL primario-secundario — DAT-12

**Proyecto:** Sistema multiplataforma de Cafeterías UAA
**Materia:** Ingeniería de Datos I
**Entrega:** Segunda
**Responsable:** Vanessa Carolina Torres Rojas
**Fecha:** 18 de noviembre de 2026
**Issue:** #51 — DAT-12
**Estado:** Implementación experimental verificada con datos sintéticos.

## 1. Objetivo

Implementar y verificar una primera configuración de replicación física asíncrona de PostgreSQL mediante streaming WAL, utilizando Docker Compose y tomando como base la infraestructura desarrollada en DAT-11.

Se busca demostrar que los cambios realizados en un nodo primario se reproducen automáticamente en una réplica secundaria de solo lectura, conservando los datos existentes y comprobando la reconexión después de un reinicio controlado.

## 2. Antecedentes

En DAT-09 se diseñó una arquitectura distribuida para el sistema Cafeterías UAA, considerando un nodo central N0 y tres nodos asociados a los campus.

Posteriormente, en DAT-11 se implementó una fragmentación horizontal de pedidos mediante PostgreSQL 18 y Docker Compose.

Los nodos quedaron distribuidos de la siguiente manera:

- N0: nodo central lógico.
- N1: Campus Central.
- N2: Posta Zootécnica.
- N3: Campus Sur.

DAT-11 permitió comprobar la ubicación de pedidos por campus, la fragmentación derivada de sus detalles, la integridad referencial y la reconstrucción lógica.

Sin embargo, no incluía replicación automática.

DAT-12 agrega una réplica física de N1 denominada N1-R, sin modificar la función de los demás nodos.

## 3. Herramientas utilizadas

| Herramienta | Versión o configuración | Uso |
|---|---|---|
| Docker Engine | 28.1.1 | Ejecución de contenedores |
| Docker Compose | v2.35.1-desktop.1 | Administración de servicios |
| PostgreSQL | Imagen `postgres:18` | Primario y réplica |
| PowerShell | Windows | Ejecución y automatización de pruebas |
| SQL | PostgreSQL | Consultas y operaciones de prueba |
| Visual Studio Code | Editor de desarrollo | Organización de archivos y documentación |

La implementación se realizó en una sola computadora con contenedores independientes.

## 4. Arquitectura implementada

### 4.1. Distribución de nodos

| Nodo | Contenedor | Función |
|---|---|---|
| N0 | `cafeterias-dat11-n0` | Nodo central lógico |
| N1 | `cafeterias-dat11-n1` | Primario del Campus Central |
| N1-R | `cafeterias-dat12-n1r` | Réplica física de N1 |
| N2 | `cafeterias-dat11-n2` | Fragmento de Posta Zootécnica |
| N3 | `cafeterias-dat11-n3` | Fragmento de Campus Sur |

N1-R no constituye un nuevo fragmento horizontal. Su función es mantener una copia física del clúster PostgreSQL de N1 mediante replicación.

### 4.2. Infraestructura Docker

La réplica utiliza:

- Un contenedor PostgreSQL 18 independiente.
- Un volumen Docker denominado `cafeterias_dat12_n1r`.
- La red existente `cafeterias-uaa-dat11_default`.
- El nombre `n1` para localizar al primario.
- Un archivo privado `.pgpass` para autenticación.

No fue necesario eliminar ni reinicializar los volúmenes de DAT-11.

El contenedor N1-R no publica un puerto adicional hacia el equipo anfitrión, aunque participa en la red interna Docker.

## 5. Tipo de replicación

Se implementó replicación física asíncrona mediante streaming de registros WAL.

WAL significa *Write-Ahead Logging*. PostgreSQL registra cambios en su historial de transacciones y estos registros pueden enviarse a una réplica.

En esta implementación:

1. N1 funciona como primario y acepta escrituras.
2. N1-R establece una conexión de replicación con N1.
3. N1 envía registros WAL.
4. N1-R recibe y reproduce los cambios.
5. N1-R permite consultas mientras permanece en modo de recuperación.

La replicación es asíncrona, por lo que pueden existir retrasos entre la confirmación de una escritura en N1 y su reproducción en N1-R.

La réplica física reproduce el clúster PostgreSQL del primario, no únicamente la tabla utilizada en las pruebas.

## 6. Configuración del primario

### 6.1. Parámetros PostgreSQL

Se verificaron los parámetros de N1:

| Parámetro | Valor observado |
|---|---|
| `wal_level` | `replica` |
| `max_wal_senders` | `10` |
| `max_replication_slots` | `10` |
| `listen_addresses` | `*` |
| `pg_is_in_recovery()` | `false` |

Estos parámetros permitieron continuar con la configuración sin modificar los valores principales de WAL.

### 6.2. Usuario de replicación

Se creó en N1 el rol `dat12_replica` con las propiedades:

- `LOGIN = true`
- `REPLICATION = true`
- `SUPERUSER = false`

La contraseña se asignó de manera interactiva mediante `\password`, evitando escribirla directamente en las instrucciones SQL.

### 6.3. Autorización de conexiones

Se agregó a `pg_hba.conf` la regla:

```text
host replication dat12_replica samenet scram-sha-256
```

La configuración fue recargada mediante `pg_reload_conf()`.

Se verificó que PostgreSQL reconociera la regla sin errores.

La regla `samenet` corresponde al entorno experimental y deberá restringirse con mayor precisión antes de utilizarse en producción.

### 6.4. Verificación de autenticación

Se comprobó la conexión desde un contenedor temporal conectado a la red de DAT-11.

El usuario `dat12_replica` ejecutó correctamente `IDENTIFY_SYSTEM` contra N1.

Esto confirmó que el primario aceptaba conexiones autenticadas mediante el protocolo de replicación.

## 7. Inicialización de N1-R

### 7.1. Volumen independiente

Se creó el volumen Docker:

`cafeterias_dat12_n1r`

El volumen es independiente de los utilizados por N0, N1, N2 y N3.

### 7.2. Copia base

La réplica se inicializó mediante `pg_basebackup`, utilizando una conexión autenticada al primario.

Se emplearon las opciones:

- `-Fp`: formato plano.
- `-Xs`: transmisión de WAL durante el respaldo.
- `-P`: visualización del progreso.
- `-R`: configuración del modo standby.
- `-W`: solicitud interactiva de contraseña.

La copia se realizó en el directorio de datos correspondiente a PostgreSQL 18.

La presencia de `standby.signal` se verificó antes de iniciar la réplica.

### 7.3. Credenciales privadas

Se creó un archivo `.pgpass` en el volumen de N1-R, propiedad del usuario `postgres`.

Se comprobaron los permisos:

`-rw-------`

Estos permisos restringen su lectura y escritura al propietario.

El archivo no se guarda en GitHub ni se incluye en los scripts versionados.

### 7.4. Inicio de N1-R

Se configuró el servicio `n1r` mediante Docker Compose.

El servicio reutiliza el volumen externo de la copia base y la red existente de DAT-11.

Al iniciarlo, N1-R alcanzó el estado `Healthy`.

La consulta `SELECT pg_is_in_recovery();` devolvió `true`, confirmando que el servidor se encontraba en modo recuperación.

## 8. Pruebas de replicación

### 8.1. Estado del primario

Se consultó `pg_stat_replication` en N1.

Los valores observados fueron:

- `application_name = walreceiver`
- `state = streaming`
- `sync_state = async`

En una de las consultas, las posiciones `sent_lsn` y `replay_lsn` coincidieron.

Esto confirma el estado observado en ese momento, pero no garantiza ausencia de retraso en todas las operaciones futuras.

### 8.2. Estado de la réplica

Se consultó `pg_stat_wal_receiver` en N1-R.

Resultados observados:

- `status = streaming`
- `sender_host = n1`
- `sender_port = 5432`

La réplica estaba conectada al primario y recibiendo WAL.

No se configuró un slot de replicación permanente.

### 8.3. Conservación de datos existentes

Se verificó que N1-R contenía el pedido sintético del Campus Central creado durante DAT-11.

| Campus | Pedidos | Importe |
|---|---:|---:|
| Campus Central | 1 | $90.00 |

Esto confirmó que la copia base conservó el registro esperado.

### 8.4. Inserción replicada

En el primario N1 se creó la tabla:

`prueba_replicacion_dat12`

Se insertó un registro sintético con la descripción:

`Registro inicial DAT12`

Posteriormente, se consultó la tabla desde N1-R y se comprobó que el registro aparecía sin ejecutar allí la inserción.

### 8.5. Actualización replicada

Se actualizó el registro en N1 con la descripción:

`Registro actualizado DAT12`

La consulta posterior en N1-R mostró el valor actualizado.

Esto confirmó la reproducción de una operación `UPDATE`.

### 8.6. Solo lectura

Se intentó insertar un segundo registro directamente en N1-R.

PostgreSQL rechazó la operación con el error:

`cannot execute INSERT in a read-only transaction`

Después se verificó que únicamente permanecía el registro original.

Esta prueba confirmó que la réplica no aceptaba escrituras directas mientras se encontraba en modo recuperación.

## 9. Reinicio y reconexión

Se reinició únicamente el servicio `n1r` mediante Docker Compose.

Después del reinicio:

- N1-R regresó al estado `Healthy`.
- N1 volvió a mostrar `streaming` y `async`.
- N1-R volvió a mostrar recepción WAL desde `n1:5432`.
- El registro actualizado permaneció disponible.

Posteriormente, se realizó otra actualización en el primario:

`Replicacion activa despues del reinicio`

La réplica mostró ese mismo valor.

Se comprobó que N1-R pudo reconectarse y continuar reproduciendo cambios después de un reinicio normal.

Esta prueba no equivale a failover automático ni a recuperación ante pérdida del primario.

## 10. Compatibilidad con DAT-11

Se consultaron N2 y N3 para comprobar que la incorporación de N1-R no alteró sus fragmentos de pedidos.

| Nodo | Campus | Pedidos | Importe |
|---|---|---:|---:|
| N2 | Posta Zootécnica | 1 | $90.00 |
| N3 | Campus Sur | 1 | $90.00 |

Ambos conservaron sus datos sintéticos.

N1-R se agregó como réplica de N1 sin sustituir los fragmentos horizontales existentes.

## 11. Scripts y pruebas reproducibles

La implementación se organizó en:

`database/postgresql/replicacion/`

| Archivo | Propósito |
|---|---|
| `compose.yaml` | Configuración del contenedor N1-R |
| `README.md` | Procedimiento de preparación y reproducción |
| `pruebas/01_verificar_replicacion.ps1` | Verificación automatizada de replicación |
| `pruebas/02_datos_prueba_replicacion.sql` | Datos sintéticos para comprobar la reproducción de cambios |

El script `01_verificar_replicacion.ps1` comprueba:

1. Que N1 funciona como primario.
2. Que N1-R funciona como réplica.
3. Que existe streaming WAL asíncrono.
4. Que el registro sintético coincide entre ambos nodos.

La ejecución finalizó con:

`PRUEBA APROBADA: replicacion PostgreSQL activa.`

El script verifica un estado concreto y un registro sintético conocido; no constituye una prueba de carga ni una medición exhaustiva del retraso de replicación.

## 12. Seguridad

Se aplicaron las siguientes medidas:

- Usuario dedicado con permisos de replicación.
- Autenticación `scram-sha-256`.
- Contraseña introducida de manera interactiva.
- Archivo `.pgpass` privado con permisos `600`.
- Volumen independiente para la réplica.
- Ausencia de credenciales reales en los scripts versionados.
- Sin publicación de un nuevo puerto de N1-R en el equipo anfitrión.
- Datos exclusivamente sintéticos.

La autorización de red y la gestión de secretos deberán endurecerse antes de utilizar la arquitectura fuera del entorno experimental.


## 13. Evidencias del Issue #51

Las evidencias de la implementación y verificación de replicación PostgreSQL se encuentran en:

`docs/ingenieria/evidencias_ingenieria/issue_51/`

Se seleccionaron 16 capturas de la ejecución local, correspondientes a la configuración del primario N1, la preparación de N1-R, la transmisión de registros WAL y las pruebas realizadas.

### 13.1. Configuración del primario y autenticación

| Evidencia | Descripción |
|---|---|
| [Parámetros PostgreSQL del primario](evidencias_ingenieria/issue_51/issue_51_parametros_primario.png) | Configuración `wal_level`, `max_wal_senders`, `max_replication_slots` y demás parámetros de N1. |
| [Usuario de replicación](evidencias_ingenieria/issue_51/issue_51_usuario_replicacion.png) | Verificación de los permisos `LOGIN` y `REPLICATION` del usuario `dat12_replica`, sin privilegios de superusuario. |
| [Autorización en pg_hba.conf](evidencias_ingenieria/issue_51/issue_51_autorizacion_pg_hba.png) | Verificación de la regla de autenticación `scram-sha-256` para las conexiones de replicación. |
| [Conexión IDENTIFY_SYSTEM](evidencias_ingenieria/issue_51/issue_51_conexion_identify_system.png) | Prueba de autenticación y comunicación con N1 mediante el protocolo de replicación. |

### 13.2. Inicialización de la réplica N1-R

| Evidencia | Descripción |
|---|---|
| [Copia base con pg_basebackup](evidencias_ingenieria/issue_51/issue_51_copia_base_pg_basebackup.png) | Preparación de una copia base consistente del primario en un volumen independiente. |
| [Archivo standby.signal](evidencias_ingenieria/issue_51/issue_51_standby_signal.png) | Verificación de la preparación del modo standby de PostgreSQL. |
| [Permisos de .pgpass](evidencias_ingenieria/issue_51/issue_51_permisos_pgpass.png) | Comprobación de permisos `600` del archivo privado de autenticación, sin mostrar la contraseña. |
| [Réplica iniciada en recuperación](evidencias_ingenieria/issue_51/issue_51_replica_iniciada_recuperacion.png) | Confirmación del inicio de N1-R y del resultado `pg_is_in_recovery() = true`. |

### 13.3. Transmisión de WAL y reproducción de cambios

| Evidencia | Descripción |
|---|---|
| [Streaming WAL en el primario](evidencias_ingenieria/issue_51/issue_51_streaming_wal_primario.png) | Consulta de `pg_stat_replication`, mostrando `streaming` y replicación `async`. |
| [Recepción WAL y pedido conservado](evidencias_ingenieria/issue_51/issue_51_receptor_wal_pedido_original.png) | Consulta de `pg_stat_wal_receiver` en N1-R y comprobación del pedido original de DAT-11. |
| [Inserción replicada](evidencias_ingenieria/issue_51/issue_51_insercion_replicada.png) | Inserción de un registro sintético en N1 y consulta posterior desde N1-R. |
| [Actualización replicada](evidencias_ingenieria/issue_51/issue_51_actualizacion_replicada.png) | Actualización realizada en el primario y reproducida automáticamente en la réplica. |

### 13.4. Seguridad, reconexión e integridad

| Evidencia | Descripción |
|---|---|
| [Rechazo de escritura en N1-R](evidencias_ingenieria/issue_51/issue_51_rechazo_escritura_replica.png) | PostgreSQL rechaza una operación `INSERT` ejecutada directamente en la réplica de solo lectura. |
| [Reinicio y reconexión de N1-R](evidencias_ingenieria/issue_51/issue_51_reinicio_reconexion_replica.png) | Comprobación de que N1-R reinicia, vuelve al estado saludable y restablece el streaming WAL. |
| [Replicación posterior y campus intactos](evidencias_ingenieria/issue_51/issue_51_cambio_posterior_y_campus_intactos.png) | Verificación de un cambio replicado después del reinicio y conservación de los pedidos de N2 y N3. |
| [Prueba automatizada aprobada](evidencias_ingenieria/issue_51/issue_51_prueba_automatizada_aprobada.png) | Resultado final del script `01_verificar_replicacion.ps1`, confirmando el estado correcto del primario, la réplica, el streaming y los datos sintéticos. |

### 13.5. Alcance de las evidencias

Las capturas corresponden a pruebas locales realizadas el 18 de noviembre de 2026 mediante Docker, PostgreSQL 18 y PowerShell.

Las evidencias permiten comprobar:

- La conexión autenticada entre el primario N1 y la réplica N1-R.
- La inicialización de una réplica física mediante `pg_basebackup`.
- La transmisión y recepción de WAL mediante streaming asíncrono.
- La reproducción automática de inserciones y actualizaciones.
- El rechazo de escrituras directas en N1-R.
- La reconexión después de un reinicio controlado.
- La conservación de los datos de N2 y N3.
- La ejecución correcta de la prueba automatizada.

Estas verificaciones no demuestran alta disponibilidad física, failover automático ni ausencia garantizada de pérdida de datos.

Las credenciales privadas y los archivos internos de los volúmenes PostgreSQL no forman parte de las evidencias versionadas.


## 14. Limitaciones y trabajo pendiente

La implementación constituye una demostración experimental de replicación física asíncrona.

No se implementaron:

- Replicación de N2 y N3.
- Replicación automática hacia N0.
- Replicación síncrona.
- Slot permanente de replicación.
- Promoción automática de N1-R.
- Failover.
- Balanceo de consultas.
- Pruebas de particiones de red.
- Medición formal de retraso y rendimiento.
- Garantías de pérdida de datos cero.
- Alta disponibilidad entre servidores físicos independientes.

La réplica podría necesitar una nueva copia base si permanece desconectada demasiado tiempo y los segmentos WAL necesarios dejan de estar disponibles en el primario.

Los contenedores están alojados en una sola computadora y comparten la misma infraestructura física.

## 15. Conclusión

Se implementó y verificó una primera configuración de replicación física asíncrona de PostgreSQL entre N1 y N1-R utilizando Docker Compose.

Las pruebas confirmaron la conexión mediante streaming WAL, la reproducción automática de inserciones y actualizaciones, el modo de solo lectura, la reconexión después del reinicio y la conservación de los datos originales de DAT-11.

La implementación permite continuar con futuras actividades de recuperación, alta disponibilidad y coordinación distribuida, sin afirmar que esos mecanismos ya se encuentran implementados.

## 16. Referencias internas

- `database/postgresql/crear_bd.sql`
- `database/postgresql/fragmentacion/compose.yaml`
- `database/postgresql/replicacion/compose.yaml`
- `database/postgresql/replicacion/README.md`
- `database/postgresql/replicacion/pruebas/`
- `docs/ingenieria/arquitectura_distribuida_postgresql.md`
- `docs/ingenieria/fragmentacion_horizontal_postgresql.md`
- `docs/registro_decisiones.md`
- `docs/bitacora_ia.md`
- Issue #38 — DAT-09
- Issue #44 — DAT-11
- Issue #51 — DAT-12
