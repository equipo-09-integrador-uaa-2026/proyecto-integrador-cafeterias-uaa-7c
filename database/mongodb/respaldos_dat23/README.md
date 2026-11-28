# DAT-23 — MongoDB

Contenedor existente `cafeterias-analitica-mongodb-1`, MongoDB 8.0.38, herramientas 100.20.1. La base de analítica no tenía colecciones; se utilizaron 100 eventos sintéticos en una base separada. No se cambió la configuración de Python.

Desde PowerShell: `docker exec -it cafeterias-analitica-mongodb-1 sh`. En la shell del contenedor, conectar con:

```sh
mongosh --authenticationDatabase admin -u "$MONGO_INITDB_ROOT_USERNAME" -p "$MONGO_INITDB_ROOT_PASSWORD"
```

Ejecutar el contenido de `preparar_datos.js` en mongosh solo si el origen está vacío. Consultar los datos iniciales y salir de mongosh con `exit`. En la shell:

```sh
mongodump --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --db cafeterias_uaa_prueba_dat23 --archive=/tmp/dat23_mongodb.archive.gz --gzip
sha256sum /tmp/dat23_mongodb.archive.gz
```

Salir de la shell y desde PowerShell:

```powershell
New-Item -ItemType Directory -Force -Path "../respaldos_dat23/mongodb"
docker cp cafeterias-analitica-mongodb-1:/tmp/dat23_mongodb.archive.gz ../respaldos_dat23/mongodb/dat23_mongodb.archive.gz
Get-FileHash "../respaldos_dat23/mongodb/dat23_mongodb.archive.gz" -Algorithm SHA256
```

Comparar huellas. Antes de restaurar comprobar en mongosh que el destino no contiene colecciones (`db.getSiblingDB('cafeterias_uaa_recovery_dat23').getCollectionNames()`). Si contiene datos, detenerse; no usar `--drop`.

Desde la shell del contenedor:

```sh
inicio=$(date +%s)
mongorestore --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --archive=/tmp/dat23_mongodb.archive.gz --gzip --nsInclude="cafeterias_uaa_prueba_dat23.*" --nsFrom="cafeterias_uaa_prueba_dat23.*" --nsTo="cafeterias_uaa_recovery_dat23.*" --stopOnError
resultado=$?
fin=$(date +%s)
echo "Codigo de salida: $resultado"
echo "Tiempo de restauracion: $((fin-inicio)) segundos"
```

Se restaura el archivo del contenedor, cuya huella debe coincidir con la copia externa. Verificar ambas bases mediante las consultas de `verificar_restauracion.js`. Esperar 100 documentos, tres índices (incluido `_id_`) y agregaciones 34/1445, 33/1395 y 33/1410. El archivo JS consolida consultas manuales y agrega comparación lógica ordenada, no ejecutada independientemente. `dbHash` puede depender del orden físico; ante diferencias, utilizar la comparación lógica. No publicar credenciales ni archivos de respaldo. Los comandos expanden variables de entorno locales; no mostrar sus valores y ejecutar únicamente en el laboratorio autorizado.
