# DAT-29 — Integración de alimentación analítica

**Materia:** Ingeniería de Datos I. **Entrega:** tercera (27/11/2026). **Ejecución local:** 30/11/2026–01/12/2026. **Issue:** #125. **Rama:** `feature/dat29-alimentacion-analitica-mongodb`.

## Objetivo

Definir cómo llegan registros a MongoDB para análisis sin alterar transacciones. El entregable es el proceso de integración y validación. Se reutiliza la implementación Python del Issue #67 / PR #70, el modelo de DAT-28 (Issue #118 / PR #120 / DEC-034) y los antecedentes de volumen DAT-30 (Issue #110 / PR #111 / DEC-030). No se reemplaza PostgreSQL ni se modifica el backend.

## Flujo y responsabilidades

![Flujo de alimentación](diagramas/flujo_alimentacion_analitica_dat29.svg)

El origen comprobado es un CSV temporal de 20 eventos sintéticos deterministas; la captura automática desde Flutter/FastAPI es una posibilidad futura, no implementada. El flujo de laboratorio es independiente de las transacciones PostgreSQL. El ETL `backend/src/cafeterias_api/etl/analitica_mongodb.py` valida el archivo completo antes de escribir, comprueba encabezados, campos no vacíos, enteros, fechas UTC, tipos permitidos, resultados y duplicados. Lee por lotes de cinco, convierte fechas a datetime y números a enteros. `repositories/mongodb.py` valida cada lote mediante `schemas/eventos.py` (Pydantic), usa `UpdateOne` con `$set` y `upsert=True`, índice único `id_evento_unico` y compuesto `campus_tipo_evento`. La reimportación del mismo contenido es idempotente; un mismo ID con contenido diferente puede actualizarse. No se garantiza atomicidad del archivo frente a fallos durante escrituras por lotes ni entrega exactamente una vez.

Destino: `cafeterias_dat29_lab.eventos_consulta`. Se conserva el contrato de ocho campos: id_evento, fecha_hora_utc, id_campus, id_establecimiento, id_producto, tipo_evento, duracion_ms, resultado. Identificadores enteros sintéticos; no se usa la extensión UUID de DAT-28 ni se comprueba integridad referencial con PostgreSQL. No se acredita instalación del validador JSON Schema de DAT-28 en la nueva colección; las validaciones comprobadas son del ETL/Pydantic y los índices del repositorio.

## P01 — Diagnóstico

| Recurso | Resultado |
|---|---|
| MongoDB | 8.0.38-noble, contenedor cafeterias-analitica-mongodb-1, puerto 127.0.0.1:27018 |
| Volumen | cafeterias-analitica_mongo_datos_analiticos en /data/db |
| PostgreSQL | 18.7, cafeterias-dat18-n1r, dat18_lab, usuario dat18 |
| Rol PostgreSQL | primario (pg_is_in_recovery = f), réplica n1 streaming async |
| Python | 3.13.15, .venv en raíz |
| Dependencias | PyMongo 4.20.2, pandas 2.3.3, Pydantic 2.14.4, Matplotlib 3.11.2, Psycopg 3.3.9 |
| Conexión | ping mongosh y PyMongo ok: 1 |
| Cuenta analítica | dat29_etl, readWrite limitado a cafeterias_dat29_lab, SCRAM-SHA-1/SHA-256 |

Se identificaron cuatro registros de prueba DAT-18. Inicialmente se encontraron 6 + 6 documentos DAT-28, 0 DAT-29 y 100000 DAT-30. La importación de PyMongo falló inicialmente en el Python global; activar `.venv` resolvió el problema sin instalar paquetes. Un comando `--eval` falló por comillas de PowerShell/sh; se utilizó mongosh interactivo. En PostgreSQL, POSTGRES_USER y POSTGRES_DB no estaban disponibles en el contenedor recuperado; los usuarios `-d` y `postgres` fueron rechazados. Se consultó el README y Compose de DAT-18 y se accedió con `dat18` / `dat18_lab`. Estas incidencias iniciales se respaldan con las salidas de consola del chat, no con capturas individuales.

## P02–P04 — Alimentación, validación e idempotencia

Script `01_alimentacion.py`, código de salida 0 (captura 13). La cuenta se creó con contraseña mediante prompt, sin publicar su valor. La primera importación devolvió `(20,20,0)` (procesados, nuevos, existentes). El script comprobó IDs 1–20. Se rechazaron tres archivos que alteraban la última fila: tipo desconocido, identificador duplicado y producto vacío. Después de cada rechazo se comparó el contenido de los documentos sin `_id` con la referencia inicial. Reimportación: `(20,0,20)`, sin cambios en ese contenido.

| Tipo | Eventos | Duración media sintética (ms) |
|---|---:|---:|
| consulta_menu | 7 | 100 |
| consulta_producto | 7 | 110 |
| consulta_disponibilidad | 6 | 105 |

| Campus de laboratorio | Eventos | Éxitos | Errores sintéticos |
|---|---:|---:|---:|
| 1 | 7 | 6 | 1 |
| 2 | 7 | 5 | 2 |
| 3 | 6 | 5 | 1 |
| Total | 20 | 16 | 4 |

Los valores son de prueba, no estadísticas reales ni mediciones de rendimiento. Los cuatro resultados error son datos sintéticos, no fallos de importación.

## P05 — Independencia transaccional

El script `02_independencia_recuperacion.py` comparó los 20 documentos con los registros CSV reconstruidos, comprobó el rol primario y los cuatro registros de `prueba_resincronizacion_dat18`, ejecutó una reimportación `(20,0,20)` y comparó los registros completos PostgreSQL antes y después. Resultado satisfactorio respaldado por la consola compartida y la captura 14, que muestra la ejecución del script 02.

## P06 — Indisponibilidad analítica

El mismo script detuvo el contenedor MongoDB, verificó su estado y comprobó un `ServerSelectionTimeoutError` al intentar importar. Mientras MongoDB estaba detenido, PostgreSQL ejecutó `BEGIN`, creación de tabla temporal con `ON COMMIT PRESERVE ROWS`, `INSERT`, `COMMIT` y conteo de un registro. Se comprobó que los cuatro registros DAT-18 permanecieron iguales. La tabla temporal desaparece al cerrar la sesión. Resultado satisfactorio respaldado por la consola compartida y la captura 14; la captura 15 muestra posteriormente MongoDB detenido y el proyecto DAT-18 activo. No se prueba la transacción real de pedidos ni aislamiento absoluto de recursos.

## Incidencia de recuperación

El script 02 intentó arrancar MongoDB en `finally`, pero el ping posterior agotó los reintentos: `ServerSelectionTimeoutError`, WinError 10061. El contenedor quedó `exited`. Los logs compartidos mostraron `Failed to unlink socket file` en `/tmp/mongodb-27017.sock`, `Operation not permitted`, fatal assertion 40486. La causa inmediata del fallo de arranque fue el socket; no se determinó su propietario ni la causa raíz del permiso. La captura 14 muestra el inicio del traceback del script 02. El detalle final de la excepción y el log del socket se conservan en la salida textual compartida en la conversación. Una versión alternativa de espera prolongada fue propuesta y no ejecutada.

Se comprobó que el volumen original seguía montado en `/data/db`, el archivo `.env` existía y Compose correspondía a `backend/mongodb/compose.yaml`, proyecto `cafeterias-analitica`, servicio `mongodb`. Se ejecutó desde `backend/mongodb`:

```powershell
docker compose up -d --force-recreate --no-deps --pull never mongodb
```

La recreación conservó el volumen original y el servicio volvió a `running` (capturas 16–18). No se eliminaron volúmenes. Se verificaron ping y conteos mediante mongosh y posteriormente autenticación con PyMongo (capturas 19–21). No se volvió a provocar la interrupción.

## P07 — Recuperación e integridad

`03_verificar_recuperacion.py` reconstruyó el CSV temporal con los mismos 20 valores y comparó todos los campos de negocio con los documentos recuperados. Confirmó el índice único, reimportó `(20,0,20)` y comparó los documentos completos (incluyendo `_id`) antes/después de este reintento. Verificó los cuatro registros PostgreSQL contra la referencia anterior al fallo y el rol primario. Código de salida 0 (capturas 24–25). La captura 23 muestra el código del script 02; la captura 22 explica la ausencia de CSV persistente; los scripts utilizan `TemporaryDirectory`.

| Colección | Antes de DAT-29 | Después de recuperación |
|---|---:|---:|
| DAT-28 eventos_consulta | 6 | 6 |
| DAT-28 eventos_interaccion | 6 | 6 |
| DAT-29 eventos_consulta | 0 | 20 |
| DAT-30 eventos_sinteticos | 100000 | 100000 |
| Total | 100012 | 100032 |

Los conteos finales se observan en captura 20. La conservación de DAT-28 y DAT-30 se acredita por conteo, no por hash o comparación de contenido completo. DAT-29 se compara contra el CSV y contra su snapshot posterior a la recuperación; no se acredita identidad de `_id` antes del fallo. Los registros PostgreSQL se comparan con los cuatro valores previos documentados.

## Resumen de pruebas y evidencias

| Prueba | Resultado | Fuente |
|---|---|---|
| P01 | Satisfactorio | PNG 01–12 |
| P02 | 20 nuevos | PNG 13 |
| P03 | Tres archivos rechazados | PNG 13 |
| P04 | 0 nuevos, 20 existentes | PNG 13 |
| P05 | Registros PostgreSQL sin cambios | PNG 14 y consola compartida |
| P06 | Fallo analítico detectado; INSERT/COMMIT temporal correcto | PNG 14–15 y consola compartida |
| P07 | Recuperación y reintento satisfactorios, salida 0 | PNG 16–25; PNG 23 es revisión de código |

Se conservan las 25 capturas originales renombradas en `evidencias_ingenieria/issue_125/`. Las tres capturas adicionales muestran la ejecución P05/P06 y el inicio del traceback, la revisión del código del script 02 y una segunda imagen del resultado P07. Las dos imágenes finales muestran la misma ejecución, no dos pruebas independientes. El log de arranque específico se respalda con la salida textual facilitada durante el desarrollo. Las capturas se ordenaron por secuencia de actividad, no por hora de captura. Los scripts existentes fueron compartidos en el chat; este paquete no los sustituye. Las capturas muestran nombres de cuentas y rutas locales, no se observaron contraseñas explícitas. El acceso administrativo mediante variables de entorno en argumentos puede ser visible a procesos privilegiados; no publicar valores.

## Limitaciones y conclusión

Se cubrieron siete grupos de pruebas en laboratorio local. El proceso analítico reutiliza el ETL existente y no ejecuta escrituras sobre las tablas operacionales; la prueba PostgreSQL se realizó sobre DAT-18 y una tabla temporal. No se acredita integración automática Flutter/FastAPI, captura de eventos reales, sincronización automática PostgreSQL/MongoDB, colas, transacción distribuida, entrega exactamente una vez, producción, benchmark ni revisión independiente. No se verificó una denegación de acceso con la nueva cuenta a otras bases, aunque su rol asignado está limitado a DAT-29. El script 02 no terminó satisfactoriamente como ejecución integral; su P07 se completó por recuperación manual y el script 03. Se recomienda no repetir la interrupción sobre el contenedor compartido salvo en una ventana controlada. El resultado satisface el proceso de integración y validación experimental solicitado en DAT-29, con las limitaciones anteriores.
