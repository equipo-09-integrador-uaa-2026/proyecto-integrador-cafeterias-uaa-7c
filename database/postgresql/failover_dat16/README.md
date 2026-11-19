
# DAT-16 — Prueba de pérdida del nodo primario PostgreSQL

**Proyecto:** Sistema multiplataforma de Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda  
**Responsable:** Vanessa Carolina Torres Rojas  
**Issue:** #54  
**Fecha de ejecución:** 18–19 de noviembre de 2026

## 1. Objetivo

Implementar y verificar una prueba controlada de pérdida del nodo primario PostgreSQL mediante Docker Compose.

La prueba consiste en detener el primario N1, promover manualmente la réplica N1-R y comprobar que los datos previamente replicados permanecen disponibles y que el nuevo primario permite realizar nuevas escrituras.

La implementación corresponde a un laboratorio experimental, no a un sistema de failover automático.

## 2. Relación con actividades anteriores

La implementación toma como referencia los siguientes trabajos:

- DAT-09: diseño de arquitectura distribuida PostgreSQL y análisis CAP.
- DAT-11: fragmentación horizontal por campus mediante Docker.
- DAT-12: replicación física asíncrona PostgreSQL mediante streaming WAL.

A diferencia de DAT-12, este laboratorio no utiliza los volúmenes ni los contenedores de los nodos originales.

Se creó una infraestructura independiente para simular la pérdida del primario sin comprometer las pruebas anteriores.

## 3. Arquitectura del laboratorio

| Nodo | Contenedor | Función inicial |
|---|---|---|
| N1 | `cafeterias-dat16-n1` | Primario PostgreSQL |
| N1-R | `cafeterias-dat16-n1r` | Réplica física de solo lectura |

La implementación utiliza:

- PostgreSQL 18.
- Docker y Docker Compose.
- Una red Docker independiente.
- Dos volúmenes independientes.
- Replicación física asíncrona mediante WAL.
- Promoción manual mediante `pg_promote()`.

Los recursos principales son:

| Recurso | Nombre |
|---|---|
| Proyecto Docker Compose | `cafeterias-uaa-dat16` |
| Red | `cafeterias-uaa-dat16_red_dat16` |
| Volumen del primario | `cafeterias-uaa-dat16_datos_n1` |
| Volumen de la réplica | `cafeterias-uaa-dat16_datos_n1r` |
| Base de datos | `dat16_lab` |
| Usuario administrativo | `dat16` |
| Usuario de replicación | `dat16_replica` |

## 4. Estructura de archivos

```text
database/postgresql/failover_dat16/
├── compose.yaml
├── .env.example
├── README.md
└── pruebas/
    ├── 01_datos_prueba.sql
    ├── 02_verificar_estado.ps1
    └── 03_verificar_failover.ps1
```

El archivo `.env` se crea localmente y no debe versionarse.

## 5. Preparación del entorno

### 5.1. Crear configuración privada

Copiar la plantilla:

```powershell
Copy-Item .env.example .env
```

Editar `.env` y definir:

```dotenv
DAT16_PASSWORD=CONTRASENA_PRIVADA_LOCAL
```

Reemplazar el valor de ejemplo por una contraseña segura.

Verificar que Git ignore el archivo:

```powershell
git check-ignore .env
```

### 5.2. Verificar Docker Compose

Desde `database/postgresql/failover_dat16/`:

```powershell
docker compose config --quiet
docker compose config --services
```

Los servicios esperados son `n1` y `n1r`.

No ejecutar `docker compose up -d` para iniciar ambos servicios al mismo tiempo durante la preparación inicial.

Primero debe configurarse el primario y prepararse la copia base de la réplica.

## 6. Inicialización del primario N1

Iniciar únicamente N1:

```powershell
docker compose up -d n1
```

Verificar el estado:

```powershell
docker compose ps n1
```

Esperar a que aparezca `Up (healthy)`.

Comprobar que funciona como primario:

```powershell
docker exec cafeterias-dat16-n1 psql -U dat16 -d dat16_lab -c "SELECT pg_is_in_recovery();"
```

Resultado esperado:

`f`

El valor `f` indica que PostgreSQL no está en recuperación.

## 7. Configuración del usuario de replicación

Entrar a PostgreSQL:

```powershell
docker exec -it cafeterias-dat16-n1 psql -U dat16 -d dat16_lab
```

Crear el usuario:

```sql
CREATE ROLE dat16_replica WITH LOGIN REPLICATION;
```

Asignar la contraseña interactivamente:

```text
\password dat16_replica
```

Comprobar los permisos:

```sql
SELECT rolname, rolcanlogin, rolreplication, rolsuper
FROM pg_roles
WHERE rolname = 'dat16_replica';
```

Resultados esperados:

- `rolcanlogin = t`
- `rolreplication = t`
- `rolsuper = f`

Salir mediante `\q`.

La contraseña debe mantenerse privada y no escribirse en los scripts del repositorio.

## 8. Configuración de acceso del primario

La ubicación de `pg_hba.conf` se consulta mediante:

```powershell
docker exec cafeterias-dat16-n1 psql -U dat16 -d dat16_lab -c "SHOW hba_file;"
```

En PostgreSQL 18 se identificó:

`/var/lib/postgresql/18/docker/pg_hba.conf`

Para la configuración inicial se agregó esta regla:

```text
host replication dat16_replica samenet scram-sha-256
```

Comando utilizado desde PowerShell:

```powershell
docker exec -u postgres cafeterias-dat16-n1 sh -c "printf '\nhost replication dat16_replica samenet scram-sha-256\n' >> /var/lib/postgresql/18/docker/pg_hba.conf"
```

Esta operación debe ejecutarse una sola vez para evitar reglas duplicadas.

Recargar la configuración:

```powershell
docker exec cafeterias-dat16-n1 psql -U dat16 -d dat16_lab -c "SELECT pg_reload_conf();"
```

Verificar la regla:

```powershell
docker exec cafeterias-dat16-n1 psql -U dat16 -d dat16_lab -c "SELECT type, database, user_name, address, auth_method, error FROM pg_hba_file_rules WHERE 'dat16_replica' = ANY(user_name);"
```

La regla debe mostrar autenticación `scram-sha-256` y ningún error.

El uso de `samenet` se limita al laboratorio local. Una implementación real debería restringir las direcciones autorizadas.

## 9. Verificación de conexión de replicación

Ejecutar:

```powershell
docker run --rm -it --network cafeterias-uaa-dat16_red_dat16 postgres:18 psql "host=n1 port=5432 user=dat16_replica replication=true" -W -c "IDENTIFY_SYSTEM;"
```

Introducir la contraseña privada de `dat16_replica`.

El resultado debe incluir información de identificación del sistema PostgreSQL, como `systemid`, `timeline` y `xlogpos`.

Esta prueba confirma la autenticación y comunicación mediante el protocolo de replicación.

## 10. Creación de la copia base de N1-R

Crear el volumen independiente:

```powershell
docker volume create cafeterias-uaa-dat16_datos_n1r
```

Sobre un volumen nuevo, sin datos previos, ejecutar:

```powershell
docker run --rm -it `
  --name dat16-copia-base `
  --network cafeterias-uaa-dat16_red_dat16 `
  --user postgres `
  -v cafeterias-uaa-dat16_datos_n1r:/var/lib/postgresql `
  postgres:18 `
  pg_basebackup `
  -h n1 `
  -p 5432 `
  -U dat16_replica `
  -D /var/lib/postgresql/18/docker `
  -Fp -Xs -P -R -W
```

Opciones utilizadas:

- `-Fp`: copia en formato plano.
- `-Xs`: transmisión de WAL durante el respaldo.
- `-P`: progreso de la operación.
- `-R`: preparación de la configuración standby.
- `-W`: solicitud interactiva de contraseña.

La ejecución del laboratorio completó la copia base al 100 %.

Verificar el archivo `standby.signal`:

```powershell
docker run --rm --user postgres -v cafeterias-uaa-dat16_datos_n1r:/var/lib/postgresql postgres:18 ls -l /var/lib/postgresql/18/docker/standby.signal
```

Este procedimiento solo se realiza al preparar una réplica nueva.

No repetir `pg_basebackup` sobre un directorio PostgreSQL ya inicializado.

## 11. Configurar las credenciales privadas de la réplica

Abrir un contenedor temporal:

```powershell
docker run --rm -it --user postgres -v cafeterias-uaa-dat16_datos_n1r:/var/lib/postgresql postgres:18 bash
```

Dentro de Linux:

```bash
umask 077
read -rsp "Contrasena de dat16_replica: " REPL_PASS; echo
```

Introducir la contraseña configurada anteriormente.

Crear `.pgpass`:

```bash
printf 'n1:5432:replication:dat16_replica:%s\n' "$REPL_PASS" > /var/lib/postgresql/.pgpass
```

Este procedimiento supone que la contraseña no contiene `:` ni barras invertidas; estos caracteres requieren tratamiento especial en el formato `.pgpass`.

Proteger el archivo:

```bash
chmod 600 /var/lib/postgresql/.pgpass
ls -l /var/lib/postgresql/.pgpass
```

Los permisos esperados son:

`-rw-------`

Eliminar la variable temporal:

```bash
unset REPL_PASS
```

Salir del contenedor:

```bash
exit
```

La contraseña permanece en el volumen privado, no en GitHub.

## 12. Inicio y verificación de la réplica

Iniciar únicamente N1-R:

```powershell
docker compose up -d n1r
```

Verificar:

```powershell
docker compose ps n1r
```

Se espera el estado `Up (healthy)`.

Comprobar el modo recuperación:

```powershell
docker exec cafeterias-dat16-n1r psql -U dat16 -d dat16_lab -c "SELECT pg_is_in_recovery();"
```

Resultado inicial esperado:

`t`

Comprobar la recepción WAL:

```powershell
docker exec cafeterias-dat16-n1r psql -U dat16 -d dat16_lab -c "SELECT status, sender_host, sender_port FROM pg_stat_wal_receiver;"
```

Resultados esperados:

- `status = streaming`
- `sender_host = n1`
- `sender_port = 5432`

Desde N1:

```powershell
docker exec cafeterias-dat16-n1 psql -U dat16 -d dat16_lab -c "SELECT application_name, state, sync_state FROM pg_stat_replication;"
```

Resultados observados:

- `application_name = walreceiver`
- `state = streaming`
- `sync_state = async`

## 13. Preparar los datos sintéticos

Antes de simular la caída, ejecutar exclusivamente en N1:

```powershell
Get-Content -Raw .\pruebas\01_datos_prueba.sql |
  docker exec -i cafeterias-dat16-n1 psql -X -v ON_ERROR_STOP=1 -U dat16 -d dat16_lab
```

El script crea la tabla `prueba_failover_dat16` e inserta el registro inicial:

| id | descripcion |
|---|---|
| 1 | Registro original antes del failover |

Verificar su aparición en N1-R:

```powershell
docker exec cafeterias-dat16-n1r psql -U dat16 -d dat16_lab -c "SELECT * FROM prueba_failover_dat16;"
```

Antes de detener el primario debe comprobarse que el registro ya está visible en la réplica.

Comprobar el modo de solo lectura:

```powershell
docker exec cafeterias-dat16-n1r psql -U dat16 -d dat16_lab -c "SHOW transaction_read_only;"
```

Resultado esperado:

`on`

## 14. Simulación de pérdida del primario

La prueba requiere que N1-R ya tenga el registro inicial.

Detener únicamente N1:

```powershell
docker stop cafeterias-dat16-n1
```

Verificar:

```powershell
docker compose ps -a
```

Estados esperados:

- N1: `Exited`.
- N1-R: `Up (healthy)`.

El contenedor N1 debe permanecer detenido durante la promoción y todas las pruebas posteriores.

No ejecutar `docker compose up -d` sin especificar el servicio.

## 15. Promoción manual de N1-R

Con N1 detenido, ejecutar:

```powershell
docker exec cafeterias-dat16-n1r psql -U dat16 -d dat16_lab -c "SELECT pg_promote(true, 60);"
```

La prueba realizada devolvió:

`t`

Verificar el nuevo rol:

```powershell
docker exec cafeterias-dat16-n1r psql -U dat16 -d dat16_lab -c "SELECT pg_is_in_recovery();"
```

Resultado esperado después de la promoción:

`f`

Esto confirma que N1-R dejó el modo recuperación y asumió el papel de primario.

La promoción fue manual; no se implementó elección automática mediante quorum.

## 16. Verificación de continuidad

Comprobar que el registro inicial se conserva:

```powershell
docker exec cafeterias-dat16-n1r psql -U dat16 -d dat16_lab -c "SELECT * FROM prueba_failover_dat16;"
```

Insertar un segundo registro en el primario promovido:

```powershell
docker exec cafeterias-dat16-n1r psql -U dat16 -d dat16_lab -c "INSERT INTO prueba_failover_dat16 (id, descripcion) VALUES (2, 'Registro creado despues del failover');"
```

Resultado observado:

`INSERT 0 1`

Consultar ambos registros:

```powershell
docker exec cafeterias-dat16-n1r psql -U dat16 -d dat16_lab -c "SELECT * FROM prueba_failover_dat16 ORDER BY id;"
```

Resultados observados:

| id | descripcion |
|---|---|
| 1 | Registro original antes del failover |
| 2 | Registro creado despues del failover |

Esta prueba demuestra la conservación del registro previamente replicado y la capacidad de escribir en N1-R después de la promoción.

No demuestra continuidad sin interrupciones ni recuperación automática del servicio.

## 17. Scripts de verificación

### 17.1. Verificar el estado

Ejecutar desde la carpeta `failover_dat16`:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\pruebas\02_verificar_estado.ps1
```

El script presenta:

- Estado de los contenedores.
- Resultado de `pg_is_in_recovery()` en N1-R.
- Registros de prueba almacenados.

### 17.2. Verificar el failover

Después de la promoción y la inserción del segundo registro:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\pruebas\03_verificar_failover.ps1
```

La verificación comprueba:

1. N1 permanece detenido.
2. N1-R se encuentra promovido.
3. Los dos registros sintéticos esperados están presentes.

Resultado real obtenido:

```text
Primario anterior detenido: Correcto
N1-R promovido a primario: Correcto
Conservacion y continuidad de datos: Correcto

RESULTADO FINAL:
PRUEBA APROBADA: failover manual DAT-16 verificado.
```

La prueba automatizada consulta el estado final. La ejecución inicial del failover se realiza mediante los comandos manuales descritos anteriormente.

## 18. Estado final del laboratorio

Después de la prueba se verificó:

| Contenedor | Estado | Función |
|---|---|---|
| N1 | Exited (0) | Primario anterior detenido |
| N1-R | Up (healthy) | Nuevo primario promovido |

La consulta `pg_is_in_recovery()` devolvió `f` en N1-R.

El nuevo primario conservó el registro original y aceptó la inserción de un segundo registro.

## 19. Precauciones importantes

### No reiniciar el primario anterior

Después de promover N1-R, no debe iniciarse directamente el antiguo N1 como si siguiera siendo el primario autorizado.

Ambos nodos podrían aceptar escrituras independientes, generando una situación de `split-brain`.

Para reincorporar el antiguo primario se necesita un procedimiento controlado de recuperación o resincronización.

Ese procedimiento no forma parte de esta prueba.

### No eliminar recursos de otras actividades

No modificar ni eliminar los volúmenes de DAT-11 y DAT-12.

No ejecutar comandos generales de limpieza Docker que puedan afectar otros proyectos.

### No publicar credenciales

No incluir en Git:

- `.env`.
- `.pgpass`.
- Contraseñas reales.
- Volúmenes PostgreSQL.
- Directorios físicos de datos.

## 20. Limitaciones

Esta implementación demuestra un failover manual controlado dentro de una sola computadora.

No incluye:

- Failover automático.
- Detección automática de caída.
- Elección mediante quorum.
- Protección automática contra split-brain.
- Balanceo de carga.
- Redirección automática de clientes.
- Reincorporación del primario anterior.
- Replicación síncrona.
- Garantía de pérdida de datos cero.
- Alta disponibilidad entre servidores físicos independientes.

La replicación inicial es asíncrona, por lo que una falla puede provocar pérdida de transacciones todavía no reproducidas en la réplica.

La prueba se realizó después de comprobar que el registro sintético inicial ya había llegado a N1-R.

## 21. Evidencias

Las capturas y bitácoras del Issue #54 se organizarán en:

`docs/ingenieria/evidencias_ingenieria/issue_54/`

Se documentarán:

- Primario inicial activo.
- Réplica en recuperación.
- Streaming WAL.
- Registro inicial replicado.
- Réplica de solo lectura.
- Primario detenido.
- Promoción de N1-R.
- Nuevo primario confirmado.
- Conservación del registro inicial.
- Inserción posterior al failover.
- Verificación automatizada aprobada.

## 22. Conclusión

Se implementó y verificó una prueba controlada de pérdida del primario PostgreSQL utilizando Docker Compose.

La réplica N1-R recibió los datos iniciales mediante streaming WAL asíncrono. Posteriormente, se detuvo N1 y se promovió manualmente N1-R mediante `pg_promote()`.

Las verificaciones confirmaron que el nuevo primario conservó el registro previamente replicado y permitió insertar nuevos datos.

El ejercicio demuestra un procedimiento manual de recuperación del servicio de escritura, pero no constituye una solución de alta disponibilidad automática.

## 23. Referencias internas

- Issue #54 — DAT-16.
- Issue #51 — DAT-12.
- Issue #44 — DAT-11.
- Issue #38 — DAT-09.
- `database/postgresql/failover_dat16/compose.yaml`
- `database/postgresql/failover_dat16/pruebas/`
- `docs/ingenieria/replicacion_postgresql.md`
- `docs/ingenieria/fragmentacion_horizontal_postgresql.md`
- `docs/ingenieria/arquitectura_distribuida_postgresql.md`
