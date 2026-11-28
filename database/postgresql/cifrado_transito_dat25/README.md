# DAT-25 — Procedimiento TLS del laboratorio DAT-17

Issue #99. PostgreSQL 18.7, primario `cafeterias-dat17-n1`, réplica `cafeterias-dat17-n1r`, red `cafeterias-uaa-dat17_red_dat17`, base `dat17_lab`. Ejecutar solamente en el laboratorio autorizado. Los scripts consolidan comandos manuales; no se probaron como archivos independientes. No repetir sobre el laboratorio ya configurado.

## 1. Preparación

Comprobar `SHOW ssl`, `pg_stat_replication`, `pg_stat_wal_receiver` y rutas (`SHOW data_directory`, `SHOW hba_file`). Confirmar que N1 es primario y N1-R es réplica. Verificar OpenSSL. En cada contenedor, como postgres, guardar la configuración original en un directorio privado (no sobrescribir):

```sh
umask 077
mkdir -p "$PGDATA/respaldo_dat25"
cp -n "$PGDATA/postgresql.conf" "$PGDATA/pg_hba.conf" "$PGDATA/postgresql.auto.conf" "$PGDATA/respaldo_dat25/"
```

No mostrar ni versionar archivos de configuración privados, llaves o certificados.

## 2. Primario

Desde PowerShell: `docker exec -it -u postgres cafeterias-dat17-n1 sh`. En la shell, solo si `tls_dat25` no existe:

```sh
set -e
umask 077
mkdir "$PGDATA/tls_dat25"
openssl req -new -x509 -nodes -newkey rsa:3072 -sha256 -days 365 -keyout "$PGDATA/tls_dat25/server.key" -out "$PGDATA/tls_dat25/server.crt" -subj "/CN=n1" -addext "subjectAltName=DNS:n1"
chmod 600 "$PGDATA/tls_dat25/server.key"
chmod 644 "$PGDATA/tls_dat25/server.crt"
openssl x509 -in "$PGDATA/tls_dat25/server.crt" -noout -subject -issuer -dates -ext subjectAltName
```

Salir y ejecutar desde la raíz del repositorio (PowerShell):

```powershell
Get-Content -Raw database/postgresql/cifrado_transito_dat25/configurar_primario.sql | docker exec -i cafeterias-dat17-n1 psql -X -v ON_ERROR_STOP=1 -U dat17 -d dat17_lab
```

Comprobar `ssl=on` y ausencia de reinicio pendiente. Si falla, revisar logs sin revelar secretos.

## 3. Cliente y réplica

Copiar únicamente el certificado público:

```powershell
docker exec -u postgres cafeterias-dat17-n1r mkdir -p /var/lib/postgresql/18/docker/tls_dat25
docker cp cafeterias-dat17-n1:/var/lib/postgresql/18/docker/tls_dat25/server.crt "$env:TEMP\dat25-server.crt"
docker cp "$env:TEMP\dat25-server.crt" cafeterias-dat17-n1r:/var/lib/postgresql/18/docker/tls_dat25/root.crt
docker exec -u root cafeterias-dat17-n1r chown postgres:postgres /var/lib/postgresql/18/docker/tls_dat25/root.crt
docker exec -u postgres cafeterias-dat17-n1r chmod 644 /var/lib/postgresql/18/docker/tls_dat25/root.crt
```

En shell del primario, con las variables locales ya configuradas:

```sh
PGPASSWORD="$POSTGRES_PASSWORD" psql "host=n1 port=5432 dbname=dat17_lab user=dat17 sslmode=verify-full sslrootcert=$PGDATA/tls_dat25/server.crt gssencmode=disable" -c "SELECT ssl, version, cipher, bits FROM pg_stat_ssl WHERE pid = pg_backend_pid();"
```

No poner parámetros de conexión como argumento separado después de `-d`: psql los puede ignorar. No cambiar contraseñas por errores de comillas. Comprobar `ssl=t` y luego ejecutar en la réplica, una sola vez:

```powershell
Get-Content -Raw database/postgresql/cifrado_transito_dat25/configurar_replica.sql | docker exec -i -u postgres cafeterias-dat17-n1r psql -X -v ON_ERROR_STOP=1 -U dat17 -d dat17_lab
```

Verificar en N1 el estado `streaming` y `ssl=t` antes de continuar.

## 4. Exigir TLS en conexiones TCP al primario

En shell de N1 como postgres, agregar una sola vez al principio del HBA, conservando las reglas existentes y el respaldo:

```sh
sed -i '1i hostnossl all all all reject\nhostnossl replication all all reject' "$PGDATA/pg_hba.conf"
psql -U dat17 -d dat17_lab -c "SELECT line_number,type,database,user_name,address,auth_method,error FROM pg_hba_file_rules ORDER BY line_number;"
psql -U dat17 -d dat17_lab -c "SELECT pg_reload_conf();"
```

Si aparecen errores de sintaxis no aplicar cambios adicionales; restaurar de forma controlada la configuración respaldada con acceso local. No imprimir `primary_conninfo` ni `postgresql.auto.conf`.

Prueba negativa en shell del primario:

```sh
PGPASSWORD="$POSTGRES_PASSWORD" psql "host=n1 port=5432 dbname=dat17_lab user=dat17 sslmode=disable gssencmode=disable" -c "SELECT current_user;"
```

Debe ser rechazada. Repetir la conexión positiva `verify-full` y consultar la replicación. Se mantuvieron reglas de autenticación preexistentes, incluidas las locales trust; no es endurecimiento integral.

## 5. Propagación de datos

Ejecutar únicamente en N1:

```sql
CREATE TABLE IF NOT EXISTS prueba_tls_dat25 (id INTEGER PRIMARY KEY, descripcion TEXT NOT NULL);
INSERT INTO prueba_tls_dat25 VALUES (1, 'Registro replicado mediante TLS') ON CONFLICT (id) DO NOTHING;
```

Consultar la tabla y `pg_is_in_recovery()` en ambos nodos. El registro debe coincidir; primario f y réplica t. En una ejecución repetida el registro preexistente no demuestra nueva propagación.

## 6. Cliente Python

En PowerShell, desde la raíz del repositorio:

```powershell
$script = (Resolve-Path database/postgresql/cifrado_transito_dat25/prueba_cliente_tls.py).Path
docker run --rm -it --network cafeterias-uaa-dat17_red_dat17 --mount "type=bind,source=$env:TEMP\dat25-server.crt,target=/tmp/root.crt,readonly" --mount "type=bind,source=$script,target=/tmp/prueba_cliente_tls.py,readonly" python:3.12-slim sh
```

En el contenedor temporal:

```sh
pip install 'psycopg[binary]==3.3.9'
python /tmp/prueba_cliente_tls.py
exit
```

Introducir contraseña privada mediante prompt. La prueba original usó Python interactivo y Psycopg 3.3.9; el script es una consolidación. Esperar TLS activo. No acredita integración FastAPI completa.
