# DAT-18 — Recuperación y resincronización PostgreSQL

**Proyecto:** Sistema multiplataforma de Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #69  
**Fecha de ejecución:** 25/11/2026 (hora local)

## 1. Objetivo

Reincorporar el antiguo primario N1 como réplica física asíncrona de N1-R después de un failover manual. Evaluar `pg_rewind`, recuperar los cambios mediante WAL y verificar integridad, roles y seguridad.

## 2. Requisitos y recursos

Windows PowerShell, Docker Desktop con contenedores Linux, Docker Compose e imagen `postgres:18` (18.7 observada). No se publican puertos. Laboratorio independiente de los demás ejercicios.

| Recurso | Nombre |
|---|---|
| Proyecto Compose | `cafeterias-uaa-dat18` |
| N1 | `cafeterias-dat18-n1` |
| N1-R | `cafeterias-dat18-n1r` |
| Red | `cafeterias-uaa-dat18_red_dat18` |
| Volúmenes | `cafeterias-uaa-dat18_datos_n1`, `cafeterias-uaa-dat18_datos_n1r` |
| PGDATA | `/var/lib/postgresql/18/docker` |
| Base / administrador | `dat18_lab` / `dat18` |
| Roles técnicos | `dat18_replica`, `dat18_rewind` |

## 3. Archivos

```text
resincronizacion_dat18/
├── compose.yaml
├── .env.example
├── README.md
└── pruebas/
    ├── 01_datos_prueba.sql
    ├── 02_verificar_estado.ps1
    └── 03_verificar_resincronizacion.ps1
```

`.env` es local y no debe versionarse. Las instrucciones de inicialización son para volúmenes nuevos; no repetir sobre el laboratorio ya recuperado ni eliminar volúmenes de otros ejercicios.

## 4. Preparación e inicialización de N1

Desde este directorio, si todavía no existe `.env`:

```powershell
Copy-Item .env.example .env
notepad .env
git check-ignore .env
docker compose config --quiet
docker compose up -d n1
docker compose ps -a
docker exec -it cafeterias-dat18-n1 psql -U dat18 -d dat18_lab
```

Definir `DAT18_PASSWORD` de forma privada antes de iniciar. Dentro de psql:

```sql
SHOW data_checksums;
SHOW full_page_writes;
SHOW wal_level;
SHOW hot_standby;
SHOW max_wal_senders;
SHOW wal_log_hints;
ALTER SYSTEM SET wal_keep_size = '128MB';
SELECT pg_reload_conf();
CREATE ROLE dat18_replica LOGIN REPLICATION;
\password dat18_replica
\q
```

Los checksums y `full_page_writes` estaban habilitados; `wal_log_hints` estaba deshabilitado. No es necesario activar ambos checksums y wal_log_hints para este requisito de rewind.

Abrir Bash en N1 para agregar la regla de replicación una sola vez:

```powershell
docker exec -it -u postgres cafeterias-dat18-n1 bash
```

```bash
printf '\nhost replication dat18_replica samenet scram-sha-256\n' >> "$PGDATA/pg_hba.conf"
exit
```

```powershell
docker exec cafeterias-dat18-n1 psql -U dat18 -d dat18_lab -c "SELECT pg_reload_conf();"
docker exec cafeterias-dat18-n1 psql -U dat18 -d dat18_lab -c "SELECT type,database,user_name,address,auth_method,error FROM pg_hba_file_rules WHERE 'dat18_replica'=ANY(user_name) OR error IS NOT NULL;"
```

## 5. Inicializar N1-R como réplica

Crear el volumen únicamente si se trata de una instalación nueva y comprobar que PGDATA esté vacío antes de la copia base:

```powershell
docker volume create cafeterias-uaa-dat18_datos_n1r
docker run --rm -it --network cafeterias-uaa-dat18_red_dat18 -v cafeterias-uaa-dat18_datos_n1r:/var/lib/postgresql --entrypoint bash postgres:18
```

```bash
mkdir -p "$PGDATA"
chown postgres:postgres "$PGDATA"
chmod 700 "$PGDATA"
su -s /bin/bash postgres
ls -la "$PGDATA"
```

Si hay datos, detener el procedimiento. Si está vacío:

```bash
pg_basebackup -h n1 -p 5432 -U dat18_replica -D "$PGDATA" -Fp -Xs -P -R -W
```

Verificar éxito antes de seguir. Preparar el archivo privado de autenticación sin imprimir su contenido:

```bash
read -rsp 'Contrasena de dat18_replica: ' REPL_PASSWORD
echo
REPL_PASSWORD=${REPL_PASSWORD//\\/\\\\}
REPL_PASSWORD=${REPL_PASSWORD//:/\\:}
umask 077
printf 'n1:5432:replication:dat18_replica:%s\n' "$REPL_PASSWORD" > "$PGDATA/.pgpass"
unset REPL_PASSWORD
chmod 600 "$PGDATA/.pgpass"
sed -i -E '/^[[:space:]]*primary_conninfo[[:space:]]*=/d' "$PGDATA/postgresql.auto.conf"
echo "primary_conninfo = 'host=n1 port=5432 user=dat18_replica application_name=n1r passfile=/var/lib/postgresql/18/docker/.pgpass'" >> "$PGDATA/postgresql.auto.conf"
ls -l "$PGDATA/standby.signal" "$PGDATA/.pgpass"
PGPASSFILE="$PGDATA/.pgpass" psql 'host=n1 port=5432 user=dat18_replica dbname=replication replication=true' -w -c 'IDENTIFY_SYSTEM;'
exit
exit
```

```powershell
docker compose up -d n1r
docker compose ps -a
docker exec cafeterias-dat18-n1 psql -U dat18 -d dat18_lab -c "SELECT application_name,state,sync_state FROM pg_stat_replication;"
docker exec cafeterias-dat18-n1r psql -U dat18 -d dat18_lab -c "SELECT pg_is_in_recovery();"
```

Esperar ambos saludables, streaming async y N1-R en recuperación.

## 6. Preparar datos y permisos de recuperación

```powershell
Get-Content -Raw .\pruebas\01_datos_prueba.sql | docker exec -i cafeterias-dat18-n1 psql -v ON_ERROR_STOP=1 -U dat18 -d dat18_lab
docker exec -it cafeterias-dat18-n1 psql -U dat18 -d dat18_lab
```

```sql
CREATE ROLE dat18_rewind LOGIN;
\password dat18_rewind
GRANT CONNECT ON DATABASE dat18_lab TO dat18_rewind;
GRANT EXECUTE ON FUNCTION pg_catalog.pg_ls_dir(text,boolean,boolean) TO dat18_rewind;
GRANT EXECUTE ON FUNCTION pg_catalog.pg_stat_file(text,boolean) TO dat18_rewind;
GRANT EXECUTE ON FUNCTION pg_catalog.pg_read_binary_file(text) TO dat18_rewind;
GRANT EXECUTE ON FUNCTION pg_catalog.pg_read_binary_file(text,bigint,bigint,boolean) TO dat18_rewind;
\q
```

Comprobar dos registros en ambos nodos y que el rol y sus permisos se hayan replicado antes del failover. Estos permisos son temporales y permiten acceso a archivos internos del servidor.

## 7. Failover controlado

```powershell
docker stop -t 60 cafeterias-dat18-n1
docker inspect --format '{{.State.Status}} {{.State.ExitCode}}' cafeterias-dat18-n1
```

Solo continuar si N1 está detenido correctamente (`exited 0`). Nunca iniciar ambos nodos como primarios.

```powershell
docker exec cafeterias-dat18-n1r psql -U dat18 -d dat18_lab -c "SELECT pg_promote(true,60);"
docker exec cafeterias-dat18-n1r psql -U dat18 -d dat18_lab -c "SELECT pg_is_in_recovery(); SHOW transaction_read_only;"
docker exec cafeterias-dat18-n1r psql -U dat18 -d dat18_lab -c "CHECKPOINT;"
docker exec cafeterias-dat18-n1r psql -U dat18 -d dat18_lab -c "SELECT timeline_id FROM pg_control_checkpoint();"
docker exec cafeterias-dat18-n1r psql -v ON_ERROR_STOP=1 -U dat18 -d dat18_lab -c "INSERT INTO prueba_resincronizacion_dat18 (id,descripcion) VALUES (3,'Registro creado despues del failover');"
```

Verificar recuperación `f`, solo lectura `off`, timeline 2 y tres registros. N1 permanece detenido.

## 8. Evaluación y recuperación de N1

Montar únicamente el volumen de N1 en un contenedor temporal:

```powershell
docker run --rm -it --network cafeterias-uaa-dat18_red_dat18 -v cafeterias-uaa-dat18_datos_n1:/var/lib/postgresql --entrypoint bash postgres:18
```

```bash
su -s /bin/bash postgres
pg_controldata "$PGDATA" | grep -E 'Database system identifier|Database cluster state|TimeLineID|Data page checksum version'
pg_rewind --version
```

Confirmar `shut down`, mismo identificador de clúster y timeline 1. Si no se cumplen, detenerse.

### 8.1. Simulación y respaldo

```bash
read -rsp 'Contrasena de dat18_rewind: ' PGPASSWORD
echo
export PGPASSWORD
pg_rewind --target-pgdata="$PGDATA" --source-server='host=n1r port=5432 dbname=dat18_lab user=dat18_rewind' --dry-run --no-ensure-shutdown --progress
echo $?
unset PGPASSWORD
```

En esta ejecución se obtuvo `no rewind required` y código 0. Si falla, no continuar sin diagnosticar. Crear respaldo privado antes de la ejecución real:

```bash
umask 077
mkdir -p /var/lib/postgresql/respaldo_dat18
chmod 700 /var/lib/postgresql/respaldo_dat18
tar -czf /var/lib/postgresql/respaldo_dat18/n1_antes_recuperacion.tar.gz -C "$PGDATA" .
echo $?
chmod 600 /var/lib/postgresql/respaldo_dat18/n1_antes_recuperacion.tar.gz
ls -lh /var/lib/postgresql/respaldo_dat18/
```

Verificar código 0 del tar antes de continuar. El respaldo reside en el mismo volumen, por lo que no protege contra pérdida del volumen completo; no es un respaldo de producción.

### 8.2. Ejecución real

```bash
read -rsp 'Contrasena de dat18_rewind: ' PGPASSWORD
echo
export PGPASSWORD
pg_rewind --target-pgdata="$PGDATA" --source-server='host=n1r port=5432 dbname=dat18_lab user=dat18_rewind' --no-ensure-shutdown --progress
echo $?
unset PGPASSWORD
```

Resultado observado: código 0, `no rewind required`, punto de divergencia `0/3040C00` en timeline 1. No hubo reescritura de archivos por rewind. Si falla, no arrancar N1; evaluar recuperación desde respaldo o nueva copia base de N1-R. La alternativa `pg_basebackup` no se ejecutó en esta fase.

### 8.3. Configurar replicación inversa

```bash
read -rsp 'Contrasena de dat18_replica: ' REPL_PASSWORD
echo
REPL_PASSWORD=${REPL_PASSWORD//\\/\\\\}
REPL_PASSWORD=${REPL_PASSWORD//:/\\:}
umask 077
printf 'n1r:5432:replication:dat18_replica:%s\n' "$REPL_PASSWORD" > "$PGDATA/.pgpass"
unset REPL_PASSWORD
chmod 600 "$PGDATA/.pgpass"
sed -i -E '/^[[:space:]]*(primary_conninfo|primary_slot_name|recovery_target_timeline)[[:space:]]*=/d' "$PGDATA/postgresql.auto.conf"
echo "primary_conninfo = 'host=n1r port=5432 user=dat18_replica application_name=n1 passfile=/var/lib/postgresql/18/docker/.pgpass'" >> "$PGDATA/postgresql.auto.conf"
echo "recovery_target_timeline = 'latest'" >> "$PGDATA/postgresql.auto.conf"
touch "$PGDATA/standby.signal"
PGPASSFILE="$PGDATA/.pgpass" psql 'host=n1r port=5432 user=dat18_replica dbname=replication replication=true' -w -c 'IDENTIFY_SYSTEM;'
```

Confirmar autenticación, timeline 2 y existencia de standby.signal antes de salir con `exit` dos veces.

```powershell
docker compose start n1
docker compose ps -a
docker exec cafeterias-dat18-n1 psql -U dat18 -d dat18_lab -c "SELECT pg_is_in_recovery(); SHOW transaction_read_only;"
```

Si N1 no está en recuperación, detenerlo inmediatamente. Verificar que N1-R sigue siendo primario, streaming hacia N1 y presencia del registro 3 en ambos nodos.

## 9. Continuidad, seguridad y comprobación final

```powershell
docker exec cafeterias-dat18-n1r psql -v ON_ERROR_STOP=1 -U dat18 -d dat18_lab -c "INSERT INTO prueba_resincronizacion_dat18 (id,descripcion) VALUES (4,'Registro creado despues de la recuperacion');"
docker exec cafeterias-dat18-n1 psql -v ON_ERROR_STOP=1 -U dat18 -d dat18_lab -c "INSERT INTO prueba_resincronizacion_dat18 (id,descripcion) VALUES (5,'Escritura no permitida en replica recuperada');"
$LASTEXITCODE
```

La segunda inserción debe fallar por solo lectura, código 1. Verificar cuatro registros idénticos y ausencia del ID 5 en ambos nodos. Si hay demora, esperar la reproducción WAL antes de comparar.

En psql conectado a N1-R como dat18:

```sql
REVOKE EXECUTE ON FUNCTION pg_catalog.pg_ls_dir(text,boolean,boolean) FROM dat18_rewind;
REVOKE EXECUTE ON FUNCTION pg_catalog.pg_stat_file(text,boolean) FROM dat18_rewind;
REVOKE EXECUTE ON FUNCTION pg_catalog.pg_read_binary_file(text) FROM dat18_rewind;
REVOKE EXECUTE ON FUNCTION pg_catalog.pg_read_binary_file(text,bigint,bigint,boolean) FROM dat18_rewind;
ALTER ROLE dat18_rewind NOLOGIN;
```

Mantener `dat18_replica` habilitado. Verificar ambos nodos con los scripts de solo consulta:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\pruebas\02_verificar_estado.ps1
$LASTEXITCODE
powershell -NoProfile -ExecutionPolicy Bypass -File .\pruebas\03_verificar_resincronizacion.ps1
$LASTEXITCODE
```

El segundo script espera el escenario final exacto (timeline 2 y cuatro registros); no es un monitor genérico. Resultado observado: 20 aprobadas, 0 fallidas, código 0; diagnóstico código 0.

## 10. Resultados y referencias

N1-R quedó como primario y N1 como réplica, ambos saludables. LSN final observado `0/304FC78`, diferencia 0 bytes en la muestra. La replicación sigue siendo asíncrona y no garantiza retraso cero permanente.

- [Informe técnico](../../../docs/ingenieria/resincronizacion_postgresql_dat18.md)
- [Bitácora](../../../docs/ingenieria/bitacora_resincronizacion_dat18.md)
- Documentación de referencia: [pg_rewind](https://www.postgresql.org/docs/18/app-pgrewind.html), [pg_basebackup](https://www.postgresql.org/docs/18/app-pgbasebackup.html), [replicación física](https://www.postgresql.org/docs/18/warm-standby.html).

Las evidencias gráficas de la implementación y las pruebas se encuentran en `docs/ingenieria/evidencias_ingenieria/issue_69/`.

Se seleccionaron 36 capturas PNG, organizadas cronológicamente y numeradas con el prefijo `issue69_`.