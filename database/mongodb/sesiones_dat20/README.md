# DAT-20 — Usuarios y conexiones MongoDB

**Proyecto:** Cafeterías UAA | **Materia:** Ingeniería de Datos I | **Entrega:** Segunda (18/11/2026)  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr) | **Issue:** #79

## 1. Objetivo

Identificar cuentas autenticadas y conexiones físicas antes, durante y después de una carga concurrente controlada, reutilizando la configuración analítica existente.

## 2. Requisitos y preparación

Docker Desktop, Windows PowerShell, MongoDB 8.0.38 y mongosh 2.14.3 (versiones observadas). Se reutiliza `backend/mongodb/compose.yaml` sin modificarlo.

| Recurso | Identificador |
|---|---|
| Proyecto Compose | `cafeterias-analitica` |
| Contenedor | `cafeterias-analitica-mongodb-1` |
| Imagen | `mongo:8.0.38-noble` |
| Puerto anfitrión | `127.0.0.1:27018` |
| Base de aplicación | `cafeterias_uaa_analitica` |
| Administrador | `mongo_root_local` (root en admin) |
| Aplicación | `cafeterias_analitica` (readWrite en su base) |

Desde la raíz del repositorio:

```powershell
Set-Location .\backend\mongodb
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
```

En una instalación nueva, configurar las dos contraseñas privadas diferentes en `.env` antes de iniciar. No reemplazar las credenciales de una instancia previamente inicializada ni eliminar su volumen.

```powershell
git check-ignore .env
docker compose config --quiet
docker compose up -d
docker compose ps
Set-Location ..\..
```

No importar los 100,000 eventos de analítica: la prueba no necesita documentos de negocio.

## 3. Archivos

- `pruebas/01_consultar_conexiones.js`: consulta de autenticación, usuarios, conexiones globales y conexiones del usuario de aplicación.
- `pruebas/02_generar_carga.ps1`: consolidación de los comandos probados con dos clientes y espera configurable; no se ejecutó como archivo independiente.

## 4. P01 — Estado inicial

En terminal 2, abrir una sesión administrativa y mantenerla abierta para las mediciones comparables:

```powershell
docker exec -it cafeterias-analitica-mongodb-1 sh -c 'mongosh --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin'
```

Dentro de mongosh:

```javascript
db.runCommand({ connectionStatus: 1 })
db.getSiblingDB("cafeterias_uaa_analitica").getUsers()
db.serverStatus().connections
```

Se identificó el administrador y la cuenta de aplicación; conexiones iniciales: 6, activas: 2.

## 5. P02 — Carga concurrente

En terminal 1, desde la raíz, el procedimiento consolidado para futuras reproducciones es:

```powershell
.\database\mongodb\sesiones_dat20\pruebas\02_generar_carga.ps1
```

En la ejecución original se usaron dos `Start-Job` manuales, enviando `printjson(db.runCommand({connectionStatus:1})); sleep(90000);` por entrada estándar a `docker exec -i` con mongosh y las variables de aplicación del contenedor. Se corrigió así el error de comillas de `sh -c` con `--eval`. La espera ocurre en el cliente, no es una consulta activa permanente del servidor.

Mientras se ejecuta la carga, en terminal 2:

```javascript
db.serverStatus().connections
db.getSiblingDB("admin").aggregate([
  { $currentOp: { allUsers: true, idleConnections: true } },
  { $match: { "effectiveUsers.user": "cafeterias_analitica" } },
  { $project: { _id: 0, connectionId: 1, appName: 1, active: 1, effectiveUsers: 1 } }
]).toArray()
```

Resultados observados: 16 conexiones globales, 4 activas y seis conexiones identificadas con el usuario de aplicación (`active: false`). Dos clientes pueden generar varias conexiones físicas.

## 6. P03 — Autenticación incorrecta

En terminal 1:

```powershell
docker exec cafeterias-analitica-mongodb-1 mongosh --quiet --username cafeterias_analitica --password DAT20_PASSWORD_INVALIDA --authenticationDatabase cafeterias_uaa_analitica --eval "db.runCommand({connectionStatus:1})"
$LASTEXITCODE
```

Resultado observado: `MongoServerError: Authentication failed.`, código 1. El contador global `rejected` permaneció en cero; no equivale a fallos de autenticación.

## 7. P04 — Finalización

Esperar a que termine la carga. En la ejecución manual ambos trabajos finalizaron `Completed`, con `ok: 1` y rol `readWrite`.

En terminal 2:

```javascript
db.serverStatus().connections
db.getSiblingDB("admin").aggregate([
  { $currentOp: { allUsers: true, idleConnections: true } },
  { $match: { "effectiveUsers.user": "cafeterias_analitica" } },
  { $count: "conexiones_usuario_aplicacion" }
]).toArray()
```

Se observaron 6 conexiones globales, 2 activas y `[]` para conexiones del usuario de aplicación. Cerrar mongosh con `exit`. No eliminar el contenedor o volumen.

## 8. Verificación del archivo de monitoreo

Desde PowerShell en la raíz:

```powershell
Get-Content -Raw .\database\mongodb\sesiones_dat20\pruebas\01_consultar_conexiones.js | docker exec -i cafeterias-analitica-mongodb-1 sh -c 'mongosh --quiet --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin'
$LASTEXITCODE
```

Ejecutado correctamente después de cerrar la sesión interactiva: 4 conexiones, 1 activa, `[]` para el usuario de aplicación y código 0. Es una medición distinta de la comparación P01–P04.

## 9. Límites

Se comprobaron cuentas, conexiones físicas y su estado, no el inventario de sesiones lógicas de MongoDB. No se midió rendimiento, carga intensiva, sharding, replicación ni capacidad máxima. No se realizaron escrituras de negocio. El archivo consolidado de carga queda sin ejecución independiente. No mostrar contraseñas ni inspeccionar variables privadas en capturas.

Evidencias: `docs/ingenieria/evidencias_ingenieria/issue_79/` (09–18). El estado final y la ejecución del archivo de monitoreo se respaldan mediante salidas textuales de terminal.
