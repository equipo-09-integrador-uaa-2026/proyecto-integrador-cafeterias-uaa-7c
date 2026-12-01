# DAT-28 — Modelo documental MongoDB para analítica

**Materia:** Ingeniería de Datos I. **Entrega:** tercera (27/11/2026). **Ejecución local:** 30/11/2026. **Issue:** #118. **Rama:** `feature/dat28-modelo-analitico-mongodb`.

## Objetivo y alcance

Diseñar colecciones y eventos semiestructurados vinculados a cafeterías y productos, con ejemplos sintéticos reproducibles. PostgreSQL conserva la responsabilidad operacional; MongoDB complementa la analítica. Se reutiliza la infraestructura de Python (Issue #67, PR #70) y se conserva la carga de DAT-30 (Issue #110, PR #111, DEC-030). La base de pruebas `cafeterias_dat28_lab` es independiente de `cafeterias_uaa_analitica` y `cafeterias_dat30_lab`.

## P01 — Infraestructura

Se localizaron los contenedores mediante la etiqueta exacta `mongo:8.0.38-noble`. El contenedor `cafeterias-analitica-mongodb-1` estaba detenido con código 255 (causa no determinada); conservaba el volumen `cafeterias-analitica_mongo_datos_analiticos` montado en `/data/db` y el puerto local 27018. Se inició el contenedor existente; `ping` devolvió `ok: 1`, versión 8.0.38. El `.env` existe y está excluido de Git. Los intentos de autenticación manual fallaron según la salida compartida; se logró acceder con variables del contenedor sin publicar sus valores. La base analítica de Python no tenía colecciones en esta instancia; existían los usuarios `cafeterias_analitica` (readWrite) y `cafeterias_mongo_lector` (read) sobre esa base. No se modificaron sus roles. DAT-30 tenía 100 000 documentos antes de las pruebas.

## P02 — Contrato documental y decisiones de diseño

Se revisaron `backend/src/cafeterias_api/schemas/eventos.py`, `repositories/mongodb.py`, `etl/generador_sintetico.py`, `etl/analitica_mongodb.py` (rutas relativas a `backend/src/cafeterias_api/`), `backend/mongodb/compose.yaml`, `docs/python/analitica_mongodb.md` y `database/postgresql/crear_bd.sql`. Python usa ocho campos obligatorios, rechaza campos adicionales y emplea enteros sintéticos para establecimiento y producto. PostgreSQL utiliza SMALLINT para campus y UUID para cafetería, establecimiento y producto. Se mantiene un modelo de consulta compatible estructuralmente con Python y otro complementario que expresa referencias UUID como cadenas, sin alterar el contrato existente.

| Campo | eventos_consulta | eventos_interaccion |
|---|---|---|
| _id | ObjectId generado por MongoDB | ObjectId generado por MongoDB |
| id_evento | int/long positivo | string con patrón DAT28-[0-9]+ |
| fecha_hora_utc | date | date |
| id_campus | int/long positivo | int, 1/2/3 |
| id_cafeteria | No admitido | string UUID obligatorio |
| id_establecimiento | int/long positivo | string UUID obligatorio |
| id_producto | int/long positivo obligatorio | string UUID opcional |
| tipo_evento | enum | enum |
| duracion_ms | int/long no negativo | int/long no negativo |
| resultado | ok/error | ok/error |
| sintetico | No admitido | true obligatorio |
| contexto | No admitido | objeto opcional |

Los tres tipos admitidos son `consulta_menu`, `consulta_producto` y `consulta_disponibilidad`. Si existe `contexto`, requiere `plataforma` (movil/web/escritorio); `filtros` es opcional y permite `disponible` booleano y `precio_maximo` numérico no negativo. Los dos validadores restringen propiedades adicionales. Los UUID son ficticios; la validación de formato no comprueba existencia ni relaciones en PostgreSQL. No se impone producto obligatorio condicionado al tipo de evento. La colección de Python usa dos campus demo; la complementaria representa los tres campus mediante el mapeo de laboratorio 1 Central, 2 Posta Zootécnica, 3 Sur.

## P03 y P04 — Colecciones, validadores e índices

El script `01_crear_colecciones.js` versión 3 terminó con código 0. Ambas colecciones utilizan `$jsonSchema`, `validationLevel: strict` y `validationAction: error`. Hay ocho y nueve campos de negocio obligatorios, respectivamente.

| Índice | Claves | Consulta | Interacción |
|---|---|---|---|
| _id_ | _id | Sí | Sí |
| id_evento_unico | id_evento | Único | Único |
| campus_tipo_evento | id_campus, tipo_evento | Sí | Sí |
| cafeteria_establecimiento_producto | id_cafeteria, id_establecimiento, id_producto | No | Sí |

Siete índices en total, incluidos los dos índices automáticos `_id_`. No se midió rendimiento ni se ejecutó explain para demostrar su utilización.

## P05 — Ejemplos sintéticos

El script `02_insertar_ejemplos.js` almacenó seis documentos por colección, doce en total, con código 0. La salida indica almacenamiento sin sobrescribir. No se ejecutó una segunda importación para comprobar idempotencia. Ejemplos observados (se omite `_id`):

```javascript
{ id_evento: NumberInt(1), fecha_hora_utc: ISODate('2026-11-30T15:00:01Z'), id_campus: NumberInt(1), id_establecimiento: NumberInt(10), id_producto: NumberInt(1), tipo_evento: 'consulta_menu', duracion_ms: NumberInt(100), resultado: 'ok' }
```

```javascript
{ id_evento: 'DAT28-002', fecha_hora_utc: ISODate('2026-11-30T15:00:02Z'), id_campus: NumberInt(1), id_cafeteria: '00000000-0000-4000-8000-000000000101', id_establecimiento: '00000000-0000-4000-8000-000000000201', id_producto: '00000000-0000-4000-8000-000000000301', tipo_evento: 'consulta_producto', duracion_ms: NumberInt(200), resultado: 'ok', sintetico: true, contexto: { plataforma: 'movil', filtros: { disponible: true, precio_maximo: 100 } } }
```

## P06 — Consultas analíticas

`03_consultas_analiticas.js` ejecutó agregaciones por campus, establecimiento, producto y tipo en ambas colecciones y por cafetería en la complementaria. Código 0. Las duraciones son valores sintéticos, no tiempos de ejecución de consultas a la base.

| Colección | Campus | Total | Éxitos | Promedio ms |
|---|---:|---:|---:|---:|
| eventos_consulta | 1 | 3 | 3 | 300 |
| eventos_consulta | 2 | 3 | 2 | 400 |
| eventos_interaccion | 1 | 2 | 2 | 150 |
| eventos_interaccion | 2 | 2 | 2 | 350 |
| eventos_interaccion | 3 | 2 | 1 | 550 |

En ambas colecciones: consulta_menu 2 eventos/2 éxitos/250 ms; consulta_producto 2/2/350 ms; consulta_disponibilidad 2/1/450 ms. En la complementaria cada una de las tres cafeterías y establecimientos tiene dos eventos. La agrupación por producto incluye dos documentos sin referencia (grupo null), dos productos con un evento cada uno y otro con dos eventos. Los tipos BSON observados fueron int para los campos numéricos de ejemplo, date para fecha, string para identificadores de la colección complementaria y object o missing para contexto. En la complementaria cuatro documentos contienen producto y cuatro contienen contexto; los otros dos de cada campo carecen de él.

## P07 — Integridad y pruebas negativas

`04_verificar_integridad.js` terminó con 20 aprobadas, 0 fallidas y código de salida 0. Se revisó el script v3: cada prueba de rechazo utiliza un ObjectId nuevo; si una inserción inválida fuese aceptada, retira ese documento de prueba y reporta fallo. Las pruebas negativas esperan código 121 para validación y 11000 para duplicidad.

| Verificación | Consulta | Interacción |
|---|---|---|
| Seis ejemplos | OK | OK |
| validate full: valid true, cero documentos inválidos | OK | OK |
| Campo obligatorio ausente | Rechazado | Rechazado |
| Tipo BSON incorrecto | Rechazado | Rechazado |
| Tipo de evento no permitido | Rechazado | Rechazado |
| Campo adicional no permitido | Rechazado | Rechazado |
| Identificador duplicado | Rechazado | Rechazado |
| Documentos completos conservados (EJSON antes/después) | OK | OK |
| UUID inválido | No aplica | Rechazado |
| Campos opcionales presentes y ausentes | No aplica | OK |
| Tres campus sintéticos | No aplica | OK |

La comprobación adicional de conteo de DAT-30 fue satisfactoria (100 000). Son 8 verificaciones de consulta, 11 de interacción y 1 de DAT-30. No se realizó un hash del contenido completo de DAT-30 ni una nueva comprobación final de la base de Python. No se ejecutó una prueba negativa específica sobre filtros anidados; se comprobó su presencia en ejemplos válidos y su configuración en el validador.

## Incidencias y reproducción

El primer script falló con `assert.commandWorked is not a function` (salida 1, capturas 17–18); una corrección parcial produjo `assert.eq is not a function` (salida 1 compartida en el chat, sin captura diferenciada en el ZIP). La versión 3 sustituyó las funciones de comprobación por comparaciones y errores explícitos. La búsqueda local de `assert` no devolvió coincidencias. Se copiaron los cuatro scripts corregidos al contenedor y se ejecutaron en orden. Los cuatro terminaron con código 0. No se eliminaron bases anteriores para resolver las incidencias.

Usar los scripts definitivos v3 de `database/mongodb/analitica_dat28/`, siguiendo su README, desde la raíz del repositorio. Reutilizar el contenedor existente y verificar su volumen antes del arranque. Copiar los cuatro JS a `/tmp/dat28` y ejecutar cada uno mediante mongosh autenticado, comprobando `$LASTEXITCODE` antes de avanzar. No publicar las credenciales. Los scripts de prueba operan sobre el laboratorio, no sobre la colección de producción; el verificador también lee el conteo DAT-30.

## Evidencias y cumplimiento

| ID | Resultado | Capturas |
|---|---|---|
| P01 | Diagnóstico satisfactorio | 01–13 |
| P02 | Compatibilidad estructural revisada en código, no integración real | 02–03, 11 y fuentes versionadas |
| P03 | Colecciones e índices creados | 14–24 |
| P04 | Validadores configurados y rechazo comprobado | 20–24, 32 |
| P05 | Doce documentos de ejemplo | 25–27 |
| P06 | Agregaciones satisfactorias | 28–31 |
| P07 | 20/20 comprobaciones | 32 |

Se conservan 32 capturas PNG originales renombradas cronológicamente en `evidencias_ingenieria/issue_118/`. Las capturas 17 y 18 muestran el mismo tipo de error en momentos distintos. No se incluye índice de evidencias adicional. El ZIP recibido no contiene scripts; el documento se basa en las capturas, las salidas compartidas, los archivos de Python previamente revisados y el paquete v3. No se observaron contraseñas explícitas en las capturas; sí aparecen nombres de cuentas y UUID internos de laboratorio.

## Limitaciones y conclusión

Laboratorio local, datos exclusivamente sintéticos, sin captura automática desde Flutter/FastAPI ni prueba de PyMongo sobre la nueva base. Compatibilidad estructural del primer modelo, no integración efectiva de la segunda colección con Python. No hay claves foráneas entre motores ni validación de existencia de UUID en PostgreSQL. La validación de fechas BSON no acredita la zona horaria original de una entrada. No se acredita réplica MongoDB, producción, benchmark ni revisión independiente de otra integrante. Los siete grupos de pruebas quedan cubiertos dentro de este alcance. Se diseñaron dos colecciones, doce ejemplos y siete índices, se ejecutaron consultas por las dimensiones solicitadas y se aprobaron veinte comprobaciones de integridad. El conteo de DAT-30 se conservó.
