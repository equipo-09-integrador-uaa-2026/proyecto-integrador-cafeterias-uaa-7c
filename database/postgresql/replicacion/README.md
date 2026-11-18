
# DAT-12 — Replicación PostgreSQL primario-secundario

## Objetivo

Documentar la configuración experimental de replicación física
asíncrona mediante streaming WAL entre el nodo N1 y la réplica N1-R.

La implementación utiliza Docker y PostgreSQL 18 sobre una sola
computadora.

## Arquitectura

| Nodo | Contenedor | Función |
|---|---|---|
| N1 | `cafeterias-dat11-n1` | Primario del Campus Central |
| N1-R | `cafeterias-dat12-n1r` | Réplica física de N1 |

N0, N2 y N3 conservan sus funciones definidas en DAT-11.

## Requisitos

- Docker Engine y Docker Compose.
- Infraestructura DAT-11 inicializada.
- Red Docker `cafeterias-uaa-dat11_default`.
- PostgreSQL 18 en primario y réplica.
- Datos y volúmenes originales conservados.

## 1. Verificar el primario

```powershell
docker exec cafeterias-dat11-n1 psql -U dat11 -d cafeterias_n1 -c "SELECT pg_is_in_recovery();"
```

El resultado esperado es `f`.

Comprobar también los parámetros:

```powershell
docker exec cafeterias-dat11-n1 psql -U dat11 -d cafeterias_n1 -c "SHOW wal_level; SHOW max_wal_senders; SHOW max_replication_slots;"
```

La configuración utilizada en la prueba fue:

- `wal_level = replica`
- `max_wal_senders = 10`
- `max_replication_slots = 10`

## 2. Crear el usuario de replicación

Conectarse al primario:

```powershell
docker exec -it cafeterias-dat11-n1 psql -U dat11 -d cafeterias_n1
```

Ejecutar:

```sql
CREATE ROLE dat12_replica WITH LOGIN REPLICATION;
```

Asignar la contraseña de manera interactiva:

```text
\password dat12_replica
```

Salir utilizando `\q`.

El usuario no debe ser superusuario.

Si el rol ya existe, no es necesario crearlo nuevamente.

## 3. Autorizar conexiones de replicación

En el archivo `pg_hba.conf` del primario se agregó:

```text
host replication dat12_replica samenet scram-sha-256
```

La regla permite conexiones de replicación autenticadas desde
una red directamente conectada al primario.

La configuración corresponde exclusivamente al entorno local
de pruebas. En producción deberá limitarse a direcciones
específicas y revisarse conforme a la política de seguridad.

Después de agregar la regla, recargar PostgreSQL:

```powershell
docker exec cafeterias-dat11-n1 psql -U dat11 -d cafeterias_n1 -c "SELECT pg_reload_conf();"
```

Comprobar las reglas mediante `pg_hba_file_rules`.

## 4. Preparar una réplica nueva

Crear un volumen independiente:

```powershell
docker volume create cafeterias_dat12_n1r
```

Este paso se realiza solamente durante la inicialización
de una réplica nueva.

No reutilizar el volumen del primario.

Con el volumen nuevo y vacío, ejecutar:

```powershell
docker run --rm -it `
  --name dat12-copia-base `
  --network cafeterias-uaa-dat11_default `
  --user postgres `
  -v cafeterias_dat12_n1r:/var/lib/postgresql `
  postgres:18 `
  pg_basebackup `
  -h n1 `
  -p 5432 `
  -U dat12_replica `
  -D /var/lib/postgresql/18/docker `
  -Fp -Xs -P -R -W
```

Introducir la contraseña de replicación cuando se solicite.

La opción `-R` prepara `standby.signal` y la configuración
de conexión al primario.

**No volver a ejecutar `pg_basebackup` sobre el directorio
de datos ya inicializado.**


## 5. Configurar credenciales privadas

Después de completar `pg_basebackup` y antes de iniciar N1-R,
se debe preparar el archivo `.pgpass` en el volumen privado
de la réplica.

Este archivo permite que PostgreSQL se autentique
automáticamente contra el primario durante la replicación
y después de reinicios.

### 5.1. Abrir un contenedor temporal

Ejecutar desde PowerShell:

```powershell
docker run --rm -it --user postgres -v cafeterias_dat12_n1r:/var/lib/postgresql postgres:18 bash
```

### 5.2. Introducir la contraseña

Dentro de la terminal Linux:

```bash
umask 077
read -rsp "Contrasena de dat12_replica: " REPL_PASS; echo
```

Introducir la contraseña configurada previamente mediante
`\password dat12_replica`.

No compartirla ni escribirla directamente en scripts.

### 5.3. Crear el archivo privado

```bash
printf 'n1:5432:replication:dat12_replica:%s\n' "$REPL_PASS" > /var/lib/postgresql/.pgpass
unset REPL_PASS
chmod 600 /var/lib/postgresql/.pgpass
ls -l /var/lib/postgresql/.pgpass
```

La salida debe indicar permisos `-rw-------` y propietario
`postgres`.

El procedimiento supone que la contraseña no contiene `:`
ni barras invertidas. Si los contiene, deben escaparse
según el formato de `.pgpass`.

Finalmente, ejecutar:

```bash
exit
```

### 5.4. Consideraciones

- El archivo `.pgpass` se almacena en el volumen Docker.
- No se almacena ni publica en el repositorio Git.
- El volumen debe mantenerse separado del primario.
- El archivo contiene credenciales sensibles y no debe
  incluirse en capturas ni documentos.
- Este procedimiento corresponde a la instalación inicial.
- No es necesario repetirlo cada vez que se reinicia N1-R.


## 6. Iniciar N1-R

Desde `database/postgresql/replicacion/`:

```powershell
docker compose config --quiet
docker compose up -d
docker compose ps
```

El servicio `n1r` utiliza un volumen externo independiente
y se conecta a la red Docker creada en DAT-11.

No es necesario eliminar ni reiniciar N0, N1, N2 o N3.

## 7. Comprobar la replicación

Verificar el primario:

```powershell
docker exec cafeterias-dat11-n1 psql -U dat11 -d cafeterias_n1 -c "SELECT application_name, state, sync_state FROM pg_stat_replication;"
```

Verificar la réplica:

```powershell
docker exec cafeterias-dat12-n1r psql -U dat11 -d cafeterias_n1 -c "SELECT pg_is_in_recovery();"
```

Verificar recepción WAL:

```powershell
docker exec cafeterias-dat12-n1r psql -U dat11 -d cafeterias_n1 -c "SELECT status, sender_host, sender_port FROM pg_stat_wal_receiver;"
```

Resultados esperados:

- Primario: `streaming`, `async`.
- Réplica: `pg_is_in_recovery() = t`.
- Receptor WAL: `streaming`, `n1`, `5432`.

Ejecutar además:

```powershell
.\pruebas\01_verificar_replicacion.ps1
```

La prueba compara el registro sintético previamente creado
en `prueba_replicacion_dat12`.

El script requiere que ese registro de prueba exista.

## 8. Resultados obtenidos

En la ejecución del 18/11/2026 se verificó:

- Recepción de WAL en N1-R.
- Replicación de una inserción.
- Replicación de una actualización.
- Rechazo de escrituras directas en la réplica.
- Reinicio y reconexión automática de N1-R.
- Replicación de un nuevo cambio después del reinicio.
- Conservación de los pedidos existentes en N2 y N3.
- Ejecución correcta del script de verificación.

## 9. Limitaciones

La replicación es física y asíncrona.

No se implementaron:

- Replicación de N2 y N3.
- Replicación hacia N0.
- Failover automático.
- Promoción automática de la réplica.
- Balanceo de consultas.
- Pruebas de particiones de red.
- Garantía de pérdida de datos cero.

No se configuró un slot de replicación permanente.
Una desconexión prolongada puede requerir una nueva copia
base si el primario elimina segmentos WAL necesarios.

La configuración se ejecuta en una sola computadora y no
demuestra tolerancia a fallos físicos independientes.

## 10. Seguridad y conservación de datos

- No publicar `.pgpass` ni contraseñas.
- No subir volúmenes PostgreSQL a Git.
- No compartir el directorio de datos entre primario y réplica.
- No ejecutar `docker compose down -v` sobre DAT-11.
- No eliminar los volúmenes originales.
- Mantener los datos de prueba como sintéticos.

## Relación con otros Issues

- DAT-09 — Arquitectura distribuida y CAP.
- DAT-11 — Fragmentación horizontal por campus.
- DAT-12 — Replicación PostgreSQL primario-secundario.
