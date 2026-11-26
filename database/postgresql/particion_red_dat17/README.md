# DAT-17 — Prueba de partición de red PostgreSQL

**Proyecto:** Sistema multiplataforma de Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda (18/11/2026)  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #66  
**Fecha de ejecución:** 25/11/2026

## 1. Objetivo

Reproducir una interrupción controlada de la comunicación entre un primario PostgreSQL y su réplica física asíncrona, sin detener ni promover ninguno de los nodos. Comprobar lecturas, escrituras, diferencias de datos y restablecimiento de la conexión.

## 2. Requisitos y recursos

Windows PowerShell, Docker Desktop en modo de contenedores Linux, Docker Compose y la imagen `postgres:18` (versión observada: PostgreSQL 18.7). No se requieren puertos publicados ni pgAdmin.

| Recurso | Nombre |
|---|---|
| Proyecto Compose | `cafeterias-uaa-dat17` |
| Primario | `cafeterias-dat17-n1` |
| Réplica | `cafeterias-dat17-n1r` |
| Red | `cafeterias-uaa-dat17_red_dat17` |
| Volumen primario | `cafeterias-uaa-dat17_datos_n1` |
| Volumen réplica | `cafeterias-uaa-dat17_datos_n1r` |
| Base | `dat17_lab` |
| Administrador | `dat17` |
| Usuario de replicación | `dat17_replica` |

El laboratorio es independiente de DAT-15 y DAT-16. Los comandos de inicialización son para un laboratorio nuevo. Si los volúmenes ya contienen datos, no repetir la copia base ni borrar recursos para resolver errores.

## 3. Archivos

```text
particion_red_dat17/
├── compose.yaml
├── .env.example
├── README.md
└── pruebas/
    ├── 01_datos_prueba.sql
    ├── 02_verificar_estado.ps1
    └── 03_verificar_particion.ps1
```

## 4. Preparación

Desde este directorio, crear `.env` únicamente si no existe:

```powershell
Copy-Item .env.example .env
notepad .env
git check-ignore .env
docker compose config --quiet
docker compose config --services
```

Definir una contraseña local segura para `DAT17_PASSWORD`. Confirmar que `.env` está ignorado y que los servicios son `n1` y `n1r`. No publicar credenciales.

## 5. Inicializar el primario

```powershell
docker compose up -d n1
docker compose ps -a
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT version(), pg_is_in_recovery();"
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SHOW transaction_read_only;"
```

Esperar estado `healthy`, recuperación `f` y solo lectura `off`.

### 5.1. Usuario de replicación

```powershell
docker exec -it cafeterias-dat17-n1 psql -U dat17 -d dat17_lab
```

Dentro de psql, en una instalación nueva:

```sql
CREATE ROLE dat17_replica WITH LOGIN REPLICATION;
\password dat17_replica
SELECT rolname, rolcanlogin, rolreplication, rolsuper
FROM pg_roles WHERE rolname = 'dat17_replica';
\q
```

Introducir una contraseña privada no vacía. El rol debe tener LOGIN y REPLICATION, pero no SUPERUSER.

### 5.2. Autenticación de replicación

```powershell
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SHOW hba_file;"
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT type, database, user_name, address, auth_method, error FROM pg_hba_file_rules WHERE 'dat17_replica' = ANY(user_name);"
```

Si la ruta coincide y todavía no existe la regla, agregarla una sola vez:

```powershell
docker exec -u postgres cafeterias-dat17-n1 sh -c "printf '\nhost replication dat17_replica samenet scram-sha-256\n' >> /var/lib/postgresql/18/docker/pg_hba.conf"
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT pg_reload_conf();"
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT type, database, user_name, address, auth_method, error FROM pg_hba_file_rules WHERE 'dat17_replica' = ANY(user_name);"
docker run --rm -it --network cafeterias-uaa-dat17_red_dat17 postgres:18 psql "host=n1 port=5432 user=dat17_replica replication=true" -W -c "IDENTIFY_SYSTEM;"
```

La regla debe estar libre de errores y `IDENTIFY_SYSTEM` debe devolver una fila. `samenet` se utiliza exclusivamente en el laboratorio; SCRAM autentica al usuario, pero no demuestra cifrado TLS del tráfico.

## 6. Preparar la réplica

Crear el volumen solo para una réplica nueva y comprobar que el directorio de destino no está inicializado:

```powershell
docker volume create cafeterias-uaa-dat17_datos_n1r
docker volume ls --filter name=cafeterias-uaa-dat17
docker run --rm --user postgres -v cafeterias-uaa-dat17_datos_n1r:/var/lib/postgresql postgres:18 sh -c 'test ! -e /var/lib/postgresql/18/docker/PG_VERSION && echo "Sin PG_VERSION"'
```

Si el volumen contiene datos previos, detener el procedimiento y revisarlos. La copia base necesita un destino vacío o inexistente.

```powershell
docker run --rm -it `
  --name dat17-copia-base `
  --network cafeterias-uaa-dat17_red_dat17 `
  --user postgres `
  -v cafeterias-uaa-dat17_datos_n1r:/var/lib/postgresql `
  postgres:18 `
  pg_basebackup -h n1 -p 5432 -U dat17_replica `
  -D /var/lib/postgresql/18/docker -Fp -Xs -P -R -W
```

`-R` prepara el modo standby, `-Xs` transmite WAL durante la copia. La ejecución original completó 31 690 kB al 100 %.

```powershell
docker run --rm --user postgres -v cafeterias-uaa-dat17_datos_n1r:/var/lib/postgresql postgres:18 ls -l /var/lib/postgresql/18/docker/standby.signal
docker run --rm -it --user postgres -v cafeterias-uaa-dat17_datos_n1r:/var/lib/postgresql postgres:18 bash
```

Dentro de Bash:

```bash
umask 077
read -rsp "Contrasena de dat17_replica: " REPL_PASS; echo
printf 'n1:5432:replication:dat17_replica:%s\n' "$REPL_PASS" > /var/lib/postgresql/.pgpass
chmod 600 /var/lib/postgresql/.pgpass
ls -l /var/lib/postgresql/.pgpass
unset REPL_PASS
exit
```

Este comando de escritura de `.pgpass` supone una contraseña sin `:` ni `\`; de contenerlos, deben escaparse según el formato del archivo. No mostrar su contenido ni el de la configuración privada.

```powershell
docker compose up -d n1r
docker compose ps -a
docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SELECT pg_is_in_recovery();"
docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SHOW transaction_read_only;"
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT application_name, state, sync_state FROM pg_stat_replication;"
docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SELECT status, sender_host, sender_port FROM pg_stat_wal_receiver;"
```

Esperar ambos nodos saludables, recuperación `t` en N1-R y streaming `async`. Compose puede advertir que el volumen de réplica se creó manualmente; en la ejecución original el contenedor inició correctamente. No eliminarlo para suprimir el aviso.

## 7. Estado inicial

```powershell
Get-Content -Raw .\pruebas\01_datos_prueba.sql |
  docker exec -i cafeterias-dat17-n1 psql -X -v ON_ERROR_STOP=1 -U dat17 -d dat17_lab
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\pruebas\02_verificar_estado.ps1
```

Confirmar que ambos nodos contienen únicamente los registros 1 y 2 y que la replicación funciona antes de continuar. El script de datos no elimina un registro 3 de una ejecución anterior; para repetir el experimento se requiere una línea base nueva o restablecida de manera controlada y comprobada en ambos nodos. Los scripts de verificación no reinicializan el laboratorio.

## 8. Partición controlada

```powershell
docker network inspect cafeterias-uaa-dat17_red_dat17 --format '{{range .Containers}}{{println .Name .IPv4Address}}{{end}}'
docker network disconnect cafeterias-uaa-dat17_red_dat17 cafeterias-dat17-n1r
docker network inspect cafeterias-uaa-dat17_red_dat17 --format '{{range .Containers}}{{println .Name .IPv4Address}}{{end}}'
docker compose ps -a
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SHOW wal_sender_timeout;"
docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SHOW wal_receiver_timeout;"
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT application_name, state, sync_state FROM pg_stat_replication;"
docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SELECT status, sender_host, sender_port FROM pg_stat_wal_receiver;"
```

Solo N1 debe permanecer en la red y ambos contenedores deben seguir activos. Esperar hasta confirmar que no hay emisor ni receptor activos; los timeouts observados fueron de un minuto, no una medición de duración exacta del fallo.

```powershell
docker exec cafeterias-dat17-n1 psql -X -v ON_ERROR_STOP=1 -U dat17 -d dat17_lab -c "INSERT INTO prueba_particion_dat17 (id, descripcion) VALUES (3, 'Registro C durante la particion');"
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT * FROM prueba_particion_dat17 ORDER BY id;"
docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SELECT * FROM prueba_particion_dat17 ORDER BY id;"
```

Esperar tres registros en N1 y dos en N1-R. El acceso local por `docker exec` no prueba disponibilidad remota para la aplicación.

### 8.1. Prueba negativa y roles

```powershell
docker exec cafeterias-dat17-n1r psql -X -v ON_ERROR_STOP=1 -U dat17 -d dat17_lab -c "INSERT INTO prueba_particion_dat17 (id, descripcion) VALUES (4, 'Escritura no permitida en replica');"
$LASTEXITCODE
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT pg_is_in_recovery();"
docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SELECT pg_is_in_recovery();"
```

El INSERT en la réplica debe fallar por transacción de solo lectura (código observado: 1). Los roles deben mantenerse `f` y `t`. Si la escritura resulta exitosa, detener la prueba e investigar; no promover ningún nodo.

### 8.2. Medición y verificación automatizada

```powershell
$lsnPrimario = docker exec cafeterias-dat17-n1 psql -X -U dat17 -d dat17_lab -At -c "SELECT pg_current_wal_lsn();"
$lsnReplica = docker exec cafeterias-dat17-n1r psql -X -U dat17 -d dat17_lab -At -c "SELECT pg_last_wal_replay_lsn();"
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT pg_wal_lsn_diff('$lsnPrimario', '$lsnReplica') AS diferencia_bytes;"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\pruebas\02_verificar_estado.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\pruebas\03_verificar_particion.ps1
$LASTEXITCODE
```

La diferencia debe ser positiva; la prueba original obtuvo 776 bytes. El segundo script comprueba 15 condiciones y debe devolver código 0. Es una verificación del estado, no una automatización completa de la simulación ni de la prueba negativa.

## 9. Restablecimiento de conectividad

```powershell
docker network connect --alias n1r cafeterias-uaa-dat17_red_dat17 cafeterias-dat17-n1r
docker network inspect cafeterias-uaa-dat17_red_dat17 --format '{{range .Containers}}{{println .Name .IPv4Address}}{{end}}'
docker compose ps -a
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT application_name, state, sync_state FROM pg_stat_replication;"
docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SELECT status, sender_host, sender_port FROM pg_stat_wal_receiver;"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\pruebas\02_verificar_estado.ps1
```

Confirmar streaming, roles originales y registros 1, 2 y 3 en ambos nodos. En la ejecución original las tres posiciones WAL observadas coincidieron en `0/3036870`. No ejecutar el verificador de partición después de reconectar: sus condiciones ya no deben cumplirse. Si no se recupera el streaming, revisar los logs y no recrear los volúmenes sin diagnóstico.

## 10. Resultados y referencias

La prueba del 25/11/2026 obtuvo 15 verificaciones aprobadas, ninguna fallida y código de salida 0. No se promovió la réplica. Se restauró la conexión sin reiniciar los contenedores.

- [Documento técnico](../../../docs/ingenieria/particion_red_dat17.md)
- [Bitácora de ejecución](../../../docs/ingenieria/bitacora_particion_dat17.md)
- [Evidencias](../../../docs/ingenieria/evidencias_ingenieria/issue_66/)
- Issues #38 (DAT-13), #51 (DAT-15), #54 (DAT-16), #44 (DAT-32) y #66 (DAT-17).

El laboratorio no demuestra alta disponibilidad física, recuperación de un primario promovido, garantía de pérdida cero, TLS ni protección automática frente a doble primario. No utilizar comandos de limpieza general de Docker ni publicar `.env`, `.pgpass` o directorios de datos.
