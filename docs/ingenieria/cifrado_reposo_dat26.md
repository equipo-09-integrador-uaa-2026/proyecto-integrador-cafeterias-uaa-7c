# DAT-26 — Proteger datos en reposo

**Materia:** Ingeniería de Datos I.  
**Fecha local:** 27/11/2026.  
**Issue:** #103.  
**Rama:** `feature/dat26-cifrado-reposo`.

## Objetivo y entorno
Establecer y probar cifrado de datos o volúmenes. Windows 11 Home Single Language, Ubuntu 24.04.2 LTS en WSL 2, kernel 6.6.87.1, Docker 28.1.1, cryptsetup 2.7.0, PostgreSQL 18.7 y MongoDB 8.0.38. Se eligió un archivo virtual LUKS2 de 2 GiB independiente; el estado de BitLocker no se determinó por falta de permisos. No se migraron bases existentes. La instalación de cryptsetup requirió descargar paquetes desde Windows por problemas de conexión de Ubuntu; se cargó dm-crypt. Estos últimos detalles se registraron en la terminal durante la sesión, pero el ZIP no contiene capturas de la descarga, hashes de paquetes ni carga del módulo.

## Configuración
Archivo `~/dat26_lab/dat26_disco.img`, AES-XTS (`aes-xts-plain64`), clave XTS total de 512 bits (dos claves AES-256), Argon2id, sectores de 4096 bytes; EXT4 sobre `/dev/mapper/dat26_cifrado`, montaje `/mnt/dat26_cifrado`. PostgreSQL monta `/var/lib/postgresql`; MongoDB `/data/db` y `/data/configdb`. Ambos se comprobaron con `df -hT` dentro de Docker. Contenedores aislados con `--network none`, sin puertos publicados. El cifrado se aplica al almacenamiento del laboratorio, no a todo Docker ni al sistema anfitrión.

## Resultados
| ID | Resultado | Evidencias |
|---|---|---|
| P01 | Infraestructura identificada | 01–05 |
| P02 | LUKS2, EXT4 y acceso Docker verificados | 06–21 |
| P03 | Tres filas PostgreSQL y tres documentos MongoDB | 22–25 |
| P04 | Motores detenidos, dispositivo inactivo, ruta desmontada, contraseña incorrecta rechazada | 26–30 |
| P05 | Desbloqueo, corrección de montaje y recuperación funcional | 31–45 |
| P06 | Datos, hashes y UUID de colección coincidentes | 23,25,43–46 |

### Integridad antes y después
| Comprobación | Inicial | Final |
|---|---|---|
| PostgreSQL filas | 3 | 3 |
| PostgreSQL SHA-256 | `3a712cfb55790db7dd4f5f8ad032c588698bf31f2d3f78220de6ae904c6982ae` | `3a712cfb55790db7dd4f5f8ad032c588698bf31f2d3f78220de6ae904c6982ae` |
| MongoDB documentos | 3 | 3 |
| MongoDB hash colección | `f029c801c40cd1b58e0708d5b8e5081d` | `f029c801c40cd1b58e0708d5b8e5081d` |
| MongoDB dbHash md5 | `2b73a4c898f21d9684eeaf5688d5d406` | `2b73a4c898f21d9684eeaf5688d5d406` |
| UUID colección | `83ef9967-12d6-4cb4-a0b2-2bc9070b5124` | `83ef9967-12d6-4cb4-a0b2-2bc9070b5124` |

Los hashes verifican coincidencia de los datos de prueba, no sustituyen el cifrado ni acreditan integridad criptográfica de todo el volumen.

## Incidentes y resolución
Al desmontar la ruta principal, Docker conservó cuatro montajes internos de DAT-26. La terminal mostró `Device dat26_cifrado is still in use`; se liberaron los cuatro montajes específicos tras detener los motores. El contador de apertura llegó a cero y LUKS quedó inactivo. No se reinició Docker ni WSL. Al reabrir, los contenedores originales apuntaron a tmpfs y PostgreSQL ejecutó initdb (log mostrado durante la sesión, no incluido en ZIP). Se detuvieron ambos, se localizaron PG_VERSION y WiredTiger originales, se creó un bind mount `/mnt/dat26_recuperado` y dos contenedores nuevos con sufijo `-rec`. Se verificó EXT4 cifrado desde ambos y se recuperaron los registros sin reinserción. El ZIP conserva el fallo tmpfs (34) y recuperación (35–46).

## Limitaciones y seguridad
- Laboratorio de 2 GiB con datos sintéticos; no acredita cifrado de volúmenes productivos ni de los nodos anteriores, swap, metadatos Docker o respaldos externos.
- LUKS protege el almacenamiento cerrado; un sistema autorizado y desbloqueado puede leer datos. AES-XTS no proporciona autenticación de todo el volumen.
- No se verificó persistencia tras reinicio completo ni repetición de ciclos de recuperación; al final de las pruebas los contenedores de recuperación estaban activos y LUKS abierto.
- Las credenciales iniciales se pasaron por entorno y permanecen en metadatos Docker locales. No publicar esos metadatos, claves, imagen ni archivos de datos.
- No se ejecutaron los archivos consolidados como scripts independientes. No repetir formato ni inicialización sobre datos existentes.
- Se conservaron 46 capturas cronológicas; la evidencia 08 se redactó para ocultar salt/digest del encabezado LUKS. No se verificó una revisión independiente.

## Conclusión
Se acreditó cifrado en reposo en almacenamiento LUKS2 de laboratorio, bloqueo con rechazo de contraseña incorrecta, recuperación autorizada e integridad de los seis datos de prueba. Seis grupos de pruebas satisfactorios tras corregir el incidente de montaje.
