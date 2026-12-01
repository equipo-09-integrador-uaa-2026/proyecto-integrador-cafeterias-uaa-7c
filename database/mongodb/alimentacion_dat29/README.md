# DAT-29 — Alimentación analítica MongoDB

Issue #125. Laboratorio local. Ejecución: 30/11/2026–01/12/2026. Los tres scripts Python existentes se conservan sin cambios en este paquete de documentación.

## Requisitos

- Docker Desktop y contenedor `cafeterias-analitica-mongodb-1` (MongoDB 8.0.38, puerto local 27018).
- PostgreSQL `cafeterias-dat18-n1r`, usuario `dat18`, base `dat18_lab`, primario con los cuatro registros originales de DAT-18.
- Entorno `.venv` de la raíz, backend instalado; PyMongo, pandas y Pydantic. Activar desde la raíz con `.\.venv\Scripts\Activate.ps1`.
- Cuenta `dat29_etl` con rol `readWrite` únicamente en `cafeterias_dat29_lab`. Crear mediante administrador si no existe: `use cafeterias_dat29_lab`, `db.createUser({user:"dat29_etl",pwd:passwordPrompt(),roles:[{role:"readWrite",db:"cafeterias_dat29_lab"}]})`. No publicar claves ni `.env`.

## Secuencia histórica y reproducción

1. `python database/mongodb/alimentacion_dat29/01_alimentacion.py` ejecuta P02–P04. Requiere colección inicialmente vacía; no borrar datos para repetirlo. Genera 20 eventos deterministas y CSV temporales, usa el ETL existente y rechaza tres archivos inválidos. El código 0 acredita la ejecución observada.
2. `02_independencia_recuperacion.py` corresponde a P05–P06 y al intento inicial de P07. **No ejecutarlo nuevamente en el entorno recuperado:** detiene MongoDB y el arranque falló en la ejecución histórica. P05 y P06 terminaron satisfactoriamente; P07 se completó por separado. Su uso requiere autorización para interrumpir el servicio y una ventana de laboratorio.
3. `python database/mongodb/alimentacion_dat29/03_verificar_recuperacion.py` verifica P07 sin detener servicios. Reconstruye el CSV exacto, compara el contenido de los 20 documentos, revisa el índice único, reimporta y compara documentos completos antes/después. Su referencia de PostgreSQL contiene fechas y valores específicos de esta ejecución de DAT-18; no es una prueba portable a datos arbitrarios. Introducir contraseña mediante el prompt. Verificar `$LASTEXITCODE` (0 esperado).

## Incidencia de arranque y recuperación observada

El script 02 produjo `ServerSelectionTimeoutError` después de intentar arrancar MongoDB. `docker inspect` mostró `exited`; los logs indicaron `Failed to unlink socket file`, `/tmp/mongodb-27017.sock`, `Operation not permitted` y fatal assertion 40486. La causa inmediata fue el fallo al eliminar el socket, no solamente el timeout. No se determinó el origen del problema de permisos.

Verificar el volumen antes de cualquier recreación:

```powershell
$mongo = "cafeterias-analitica-mongodb-1"
docker inspect $mongo --format '{{json .Mounts}}' | ConvertFrom-Json | Format-Table Type,Name,Destination
docker volume inspect cafeterias-analitica_mongo_datos_analiticos --format '{{.Name}}'
Test-Path backend/mongodb/.env
```

Solo si el volumen original está montado en `/data/db`, la configuración Compose corresponde al proyecto `cafeterias-analitica`, el `.env` existe y no hay otras actividades usando MongoDB, se puede reproducir la recuperación observada:

```powershell
Set-Location backend/mongodb
docker compose up -d --force-recreate --no-deps --pull never mongodb
docker compose ps
docker inspect cafeterias-analitica-mongodb-1 --format '{{.State.Status}}'
docker inspect cafeterias-analitica-mongodb-1 --format '{{json .Mounts}}' | ConvertFrom-Json | Format-Table Type,Name,Destination
Set-Location ../..
```

No usar `down -v`, `volume rm` ni `volume prune`. Verificar ping y conteos mediante una sesión administrativa de mongosh, sin publicar credenciales. Los conteos esperados son 6 y 6 (DAT-28), 20 (DAT-29) y 100000 (DAT-30). Luego ejecutar únicamente el script 03. Si el servicio no arranca, revisar logs y detener la secuencia.

## Alcance

El flujo CSV → validación pandas/Pydantic → PyMongo → MongoDB reutiliza el backend existente. No modifica tablas operacionales ni acredita captura automática de eventos reales. La transacción de P06 fue un INSERT/COMMIT sobre una tabla temporal en el laboratorio DAT-18. Los conteos de DAT-28 y DAT-30 no son una comparación de contenido completo. Los archivos CSV se crean temporalmente. No repetir pruebas destructivas ni interrumpir servicios para obtener capturas faltantes.

Documento técnico: [alimentacion_analitica_dat29.md](../../../docs/ingenieria/alimentacion_analitica_dat29.md).

Evidencias: 25 capturas PNG en `docs/ingenieria/evidencias_ingenieria/issue_125/`. La captura 14 muestra P05/P06 y el inicio del traceback; 24–25 muestran el mismo resultado final P07. El log específico del socket se documenta a partir de la consola compartida.
