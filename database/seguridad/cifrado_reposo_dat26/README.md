# DAT-26 — Laboratorio de cifrado en reposo

Issue #103. Procedimiento manual consolidado; no ejecutar de principio a fin sobre el laboratorio existente. No probado como script autónomo. Ubuntu WSL 2, Docker Desktop, cryptsetup 2.7.0. Utilizar exclusivamente datos ficticios.

## Preparación y creación (solo laboratorio nuevo)

Consultar `docker ps -a`, `docker volume ls`, `wsl -l -v` y `manage-bde -status` desde Windows. En Ubuntu consultar `uname -r`, `cryptsetup --version`, `sudo dmsetup targets`. Se cargó `sudo modprobe dm-crypt`. Si falta cryptsetup, instalar desde repositorios oficiales; en esta ejecución se descargaron los dos paquetes desde Windows por falta de conectividad WSL. Comprobar SHA-256 contra metadatos APT autenticados antes de instalar. No se dispone de captura de esa comparación.

```bash
mkdir -p "$HOME/dat26_lab"
chmod 700 "$HOME/dat26_lab"
cd "$HOME/dat26_lab"
# SOLO si el archivo no existe; no repetir en una recuperación.
(umask 077; set -C; : > dat26_disco.img) && fallocate -l 2G dat26_disco.img
```

Solo después de verificar que es un archivo nuevo y vacío de datos, ejecutar individualmente:

```bash
sudo cryptsetup luksFormat --type luks2 --cipher aes-xts-plain64 --key-size 512 "$HOME/dat26_lab/dat26_disco.img"
sudo cryptsetup luksOpen "$HOME/dat26_lab/dat26_disco.img" dat26_cifrado
sudo cryptsetup status dat26_cifrado
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
# Solo dispositivo virtual NUEVO, nunca en recuperación:
sudo mkfs.ext4 /dev/mapper/dat26_cifrado
sudo mkdir -p /mnt/dat26_cifrado
sudo mount /dev/mapper/dat26_cifrado /mnt/dat26_cifrado
findmnt /mnt/dat26_cifrado
```

Confirmar manualmente el origen /dev/mapper/dat26_cifrado y ext4 antes de crear directorios o contenedores. Los comandos siguientes son para la primera inicialización, no para recuperar datos.

```bash
sudo mkdir -p /mnt/dat26_cifrado/{postgresql,mongodb,mongodb_config,pruebas}
echo DAT26_PRUEBA_CIFRADO_REPOSO_UAA | sudo tee /mnt/dat26_cifrado/pruebas/verificacion.txt
read -rsp 'Contraseña PostgreSQL: ' POSTGRES_PASSWORD; echo; export POSTGRES_PASSWORD
docker run -d --name cafeterias-dat26-postgresql --pull never --network none -e POSTGRES_USER=dat26 -e POSTGRES_PASSWORD -e POSTGRES_DB=dat26_lab --mount type=bind,source=/mnt/dat26_cifrado/postgresql,target=/var/lib/postgresql postgres:18
unset POSTGRES_PASSWORD
read -rsp 'Contraseña MongoDB: ' MONGO_INITDB_ROOT_PASSWORD; echo; export MONGO_INITDB_ROOT_PASSWORD
docker run -d --name cafeterias-dat26-mongodb --pull never --network none -e MONGO_INITDB_ROOT_USERNAME=dat26 -e MONGO_INITDB_ROOT_PASSWORD --mount type=bind,source=/mnt/dat26_cifrado/mongodb,target=/data/db --mount type=bind,source=/mnt/dat26_cifrado/mongodb_config,target=/data/configdb mongo:8.0.38-noble
unset MONGO_INITDB_ROOT_PASSWORD
```

Verificar `df -hT` dentro de cada motor (rutas anteriores), luego ejecutar los archivos de datos únicamente una vez en psql y mongosh autenticado (base dat26_lab). Guardar hashes con los archivos de verificación antes de detener motores.

## Bloqueo

Detener todos los contenedores DAT-26 activos, incluidos los de recuperación si existen. No detener otros laboratorios. Salir de las rutas montadas, ejecutar `sync`, desmontar primero la ruta de recuperación si existe y luego la principal. Consultar `findmnt -S /dev/mapper/dat26_cifrado`. En esta ejecución Docker conservó cuatro bind mounts internos; se desmontaron individualmente únicamente los asociados al dispositivo DAT-26, tras comprobar que los motores estaban detenidos. No desmontar docker.sock, no usar desmontaje forzado ni lazy. Si permanece ocupado, detenerse y diagnosticar; no reiniciar todo WSL sin autorización. Verificar `sudo dmsetup info dat26_cifrado` (Open count 0) antes de cerrar.

```bash
sudo cryptsetup luksClose dat26_cifrado
sudo cryptsetup status dat26_cifrado
mountpoint /mnt/dat26_cifrado
sudo cat /mnt/dat26_cifrado/pruebas/verificacion.txt
sudo cryptsetup open --test-passphrase --tries 1 "$HOME/dat26_lab/dat26_disco.img"
```

Se espera inactive, ruta desmontada, archivo no accesible y rechazo de contraseña deliberadamente incorrecta. No introducir claves reales en comandos ni capturas.

## Recuperación

Abrir LUKS con la contraseña correcta y montar EXT4 sin formatear. El reinicio de los contenedores originales produjo tmpfs y una inicialización vacía: no reutilizarlos. Se detuvieron y se verificó que los archivos originales permanecían en LUKS.

```bash
sudo cryptsetup luksOpen "$HOME/dat26_lab/dat26_disco.img" dat26_cifrado
sudo mount /dev/mapper/dat26_cifrado /mnt/dat26_cifrado
sudo mkdir -p /mnt/dat26_recuperado
sudo mount --bind /mnt/dat26_cifrado /mnt/dat26_recuperado
findmnt /mnt/dat26_recuperado
docker run --rm --pull never --network none --mount type=bind,source=/mnt/dat26_recuperado,target=/verificar,readonly postgres:18 sh -c 'df -hT /verificar && cat /verificar/postgresql/18/docker/PG_VERSION && ls -l /verificar/mongodb/WiredTiger'
```

Antes de continuar, comprobar origen cifrado y presencia de archivos. Los siguientes nombres se utilizaron en la recuperación demostrada; no repetir si ya existen ni ejecutar simultáneamente dos motores contra los mismos archivos. Para ciclos posteriores comprobar una ruta nueva y montaje real antes de arrancar.

```bash
docker run -d --name cafeterias-dat26-postgresql-rec --pull never --network none --mount type=bind,source=/mnt/dat26_recuperado/postgresql,target=/var/lib/postgresql postgres:18
docker run -d --name cafeterias-dat26-mongodb-rec --pull never --network none --mount type=bind,source=/mnt/dat26_recuperado/mongodb,target=/data/db --mount type=bind,source=/mnt/dat26_recuperado/mongodb_config,target=/data/configdb mongo:8.0.38-noble mongod --auth --bind_ip 127.0.0.1
docker exec cafeterias-dat26-postgresql-rec df -hT /var/lib/postgresql
docker exec cafeterias-dat26-mongodb-rec df -hT /data/db /data/configdb
```

Si aparece tmpfs, detener los motores sin escribir datos. Ejecutar únicamente las consultas de verificación, no las de inserción. Comparar los hashes con los iniciales. No publicar imagen LUKS, claves, archivos de datos ni inspecciones completas de Docker. Las variables de contraseña de los contenedores iniciales quedan en metadatos locales Docker; se trata de un laboratorio aislado.
