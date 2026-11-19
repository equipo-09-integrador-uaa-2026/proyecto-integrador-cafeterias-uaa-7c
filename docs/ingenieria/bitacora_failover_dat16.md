
# Bitácora de ejecución — Failover PostgreSQL DAT-16

**Proyecto:** Sistema multiplataforma de Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Issue:** #54 — DAT-16  
**Periodo de ejecución:** 18–19 de noviembre de 2026  
**Entorno:** Windows, PowerShell, Docker Compose y PostgreSQL 18.

## 1. Objetivo

Registrar las actividades y los resultados observados durante la prueba controlada de pérdida del primario PostgreSQL.

La prueba utiliza un laboratorio independiente con un primario N1 y una réplica N1-R, inicialmente conectados mediante replicación física asíncrona por streaming WAL.

Se busca comprobar la promoción manual de N1-R y la conservación de los datos replicados, así como la posibilidad de realizar nuevas escrituras después de la promoción.

## 2. Preparación del laboratorio

| Actividad | Resultado |
|---|---|
| Crear configuración Docker Compose | Correcto |
| Preparar `.env` privado | Correcto |
| Verificar exclusión de `.env` en Git | Correcto |
| Validar Docker Compose | Correcto |
| Iniciar únicamente N1 | Correcto |
| Comprobar N1 `Up (healthy)` | Correcto |
| Consultar `pg_is_in_recovery()` en N1 | `f` |

La preparación se realizó en un entorno separado de DAT-11 y DAT-12.

## 3. Configuración de replicación

| Actividad | Resultado |
|---|---|
| Crear rol `dat16_replica` | Correcto |
| Verificar `LOGIN` | `t` |
| Verificar `REPLICATION` | `t` |
| Verificar `SUPERUSER` | `f` |
| Configurar `pg_hba.conf` | Correcto |
| Recargar configuración PostgreSQL | `t` |
| Comprobar regla mediante `pg_hba_file_rules` | Sin errores |
| Ejecutar `IDENTIFY_SYSTEM` | Correcto |

Se utilizó autenticación `scram-sha-256` para la conexión de replicación.

## 4. Inicialización de N1-R

| Actividad | Resultado |
|---|---|
| Crear volumen independiente | Correcto |
| Ejecutar `pg_basebackup` | 100 % |
| Verificar `standby.signal` | Correcto |
| Crear archivo privado `.pgpass` | Correcto |
| Configurar permisos `600` | Correcto |
| Iniciar N1-R | `Up (healthy)` |
| Consultar `pg_is_in_recovery()` | `t` |

La copia base finalizó con:

`31690/31690 kB (100%), 1/1 tablespace`

## 5. Comprobación de streaming WAL

### 5.1. Estado observado en N1-R

Se consultó `pg_stat_wal_receiver`.

| Campo | Resultado |
|---|---|
| `status` | `streaming` |
| `sender_host` | `n1` |
| `sender_port` | `5432` |

### 5.2. Estado observado en N1

Se consultó `pg_stat_replication`.

| Campo | Resultado |
|---|---|
| `application_name` | `walreceiver` |
| `state` | `streaming` |
| `sync_state` | `async` |

Se comprobó que la réplica recibía WAL de forma asíncrona.

## 6. Preparación de datos sintéticos

Se creó la tabla:

`prueba_failover_dat16`

En N1 se insertó:

| id | descripcion |
|---|---|
| 1 | Registro original antes del failover |

Posteriormente, el registro fue consultado desde N1-R y apareció correctamente.

También se comprobó:

`transaction_read_only = on`

Esto confirmó que N1-R permanecía en modo de solo lectura antes de la simulación del fallo.

## 7. Simulación de pérdida de N1

Se ejecutó:

```powershell
docker stop cafeterias-dat16-n1
```

La consulta posterior de los contenedores mostró:

| Contenedor | Estado |
|---|---|
| `cafeterias-dat16-n1` | `Exited (0)` |
| `cafeterias-dat16-n1r` | `Up (healthy)` |

La detención fue controlada.

No se simuló una falla eléctrica ni una partición de red.

## 8. Promoción manual

Con N1 detenido, se ejecutó en N1-R:

```sql
SELECT pg_promote(true, 60);
```

**Resultado:** `t`

Posteriormente:

```sql
SELECT pg_is_in_recovery();
```

**Resultado:** `f`

Se comprobó que N1-R dejó el modo recuperación y asumió el rol de primario.

## 9. Verificación de continuidad

### 9.1. Conservación del registro inicial

Después de la promoción se consultó la tabla `prueba_failover_dat16`.

Se encontró:

| id | descripcion |
|---|---|
| 1 | Registro original antes del failover |

### 9.2. Nueva escritura

Se realizó una inserción directamente en N1-R:

```sql
INSERT INTO prueba_failover_dat16 (id, descripcion)
VALUES (2, 'Registro creado despues del failover');
```

**Resultado:** `INSERT 0 1`

### 9.3. Resultado final

| id | descripcion |
|---|---|
| 1 | Registro original antes del failover |
| 2 | Registro creado despues del failover |

Se comprobó que el nuevo primario conservaba los datos previamente replicados y aceptaba nuevas operaciones de escritura.

## 10. Pruebas automatizadas

### 10.1. Verificación del estado

**Archivo:** `02_verificar_estado.ps1`

Resultados:

- N1 detenido.
- N1-R funcionando como primario.
- Dos registros disponibles.

### 10.2. Verificación de failover

**Archivo:** `03_verificar_failover.ps1`

Resultados observados:

```text
=== DAT-16: VERIFICACION DE FAILOVER ===
Primario anterior detenido: Correcto
N1-R promovido a primario: Correcto
Conservacion y continuidad de datos: Correcto

RESULTADO FINAL:
PRUEBA APROBADA: failover manual DAT-16 verificado.
```

## 11. Estado final

| Nodo | Estado | Función |
|---|---|---|
| N1 | Detenido | Primario anterior |
| N1-R | Activo | Nuevo primario |

No se reinició N1 después de la promoción.

Esto evitó la operación simultánea de dos primarios durante la prueba, aunque no constituye un mecanismo automático de prevención de split-brain.

## 12. Incidencias y correcciones

Durante una preparación anterior del laboratorio se observaron errores relacionados con:

- Ejecución de scripts PowerShell no firmados.
- Inicio de N1-R antes de completar la copia base.
- Consultas realizadas durante la inicialización de PostgreSQL.
- Existencia de volúmenes de un intento anterior.

Para repetir la prueba se limpiaron únicamente los recursos de DAT-16 y se realizó una preparación manual, verificando cada etapa antes de continuar.

El procedimiento corregido consiste en:

1. Iniciar y verificar N1.
2. Configurar el usuario y las reglas de replicación.
3. Verificar la autenticación.
4. Crear la copia base.
5. Configurar `.pgpass`.
6. Iniciar y verificar N1-R.
7. Comprobar los datos sintéticos.
8. Detener N1.
9. Promover N1-R.
10. Verificar las escrituras posteriores.

Los resultados aprobados corresponden a esta segunda preparación.

## 13. Limitaciones

La prueba corresponde a un failover manual controlado.

No se implementaron:

- Detección y promoción automáticas.
- Quorum o elección automática del primario.
- Reincorporación del primario anterior.
- Redirección automática de aplicaciones.
- Garantía de pérdida de datos cero.
- Tolerancia a fallos físicos entre máquinas independientes.

La replicación fue asíncrona y el registro inicial se verificó en N1-R antes de detener N1.

## 14. Evidencias

Las capturas se encuentran en:

`docs/ingenieria/evidencias_ingenieria/issue_54/`

Se seleccionaron 20 evidencias que documentan la configuración, replicación, simulación de caída, promoción manual y verificación de continuidad.

Los enlaces individuales están incluidos en:

`docs/ingenieria/failover_primario_dat16.md`

## 15. Resultado general

**Resultado:** APROBADO para el alcance experimental de failover manual.

Se demostró que, después de detener N1, la réplica N1-R pudo promoverse manualmente a primario, conservar el registro previamente replicado y aceptar nuevas operaciones de escritura.

La prueba se realizó en un entorno Docker independiente, sin modificar los volúmenes originales de DAT-11 y DAT-12.

El resultado no equivale a alta disponibilidad automática ni garantiza continuidad sin interrupciones.

## 16. Referencias

- Issue #54 — DAT-16.
- `database/postgresql/failover_dat16/README.md`
- `database/postgresql/failover_dat16/pruebas/`
- `docs/ingenieria/failover_primario_dat16.md`
- `docs/ingenieria/evidencias_ingenieria/issue_54/`
