# DAT-28 — Modelo documental MongoDB

Issue #118. Laboratorio aislado `cafeterias_dat28_lab`. MongoDB 8.0.38. No modifica la base de Python ni los documentos DAT-30. `eventos_consulta` reproduce los ocho campos, tres tipos de evento e índices del contrato Python del PR #70; los enteros son sintéticos. `eventos_interaccion` es un diseño complementario no consumido por Python: UUID ficticios en cadenas, tres campus, contexto anidado y producto opcional. No acredita referencias reales a PostgreSQL ni captura automática de eventos. Los seis ejemplos de cada colección son sintéticos. El validador de consulta admite BSON int/long y fecha BSON; no verifica la zona horaria original, que corresponde a Python.

## Ejecución desde PowerShell, raíz del repositorio

Usar el contenedor existente iniciado. Copiar solamente los cuatro scripts al contenedor:

```powershell
$mongo = 'cafeterias-analitica-mongodb-1'
docker exec $mongo mkdir -p /tmp/dat28
Get-ChildItem database/mongodb/analitica_dat28/*.js | ForEach-Object { docker cp $_.FullName "${mongo}:/tmp/dat28/$($_.Name)" }
```

Ejecutar uno a uno, con las credenciales administrativas existentes (no imprimir secretos):

```powershell
docker exec -it $mongo sh -c 'mongosh --quiet --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --file /tmp/dat28/01_crear_colecciones.js'
$LASTEXITCODE
```

Repetir sustituyendo el nombre por `02_insertar_ejemplos.js`, `03_consultas_analiticas.js`, `04_verificar_integridad.js`. Detenerse ante un error. Las credenciales se expanden dentro del contenedor y pueden ser visibles a procesos privilegiados durante la ejecución; no es un mecanismo para producción.

01 crea validadores estrictos e índices, sin sustituir colecciones existentes. 02 inserta ejemplos sin sobrescribir identificadores; si difieren, detiene la ejecución. 03 solo consulta; agrupación de producto ausente aparece como null. 04 intenta inserciones inválidas y duplicadas únicamente en el laboratorio; si alguna se acepta, retira el documento temporal por su propio ObjectId. Verifica conservación del contenido y conteo DAT-30. No elimina colecciones ni volúmenes. Esperados: 6 documentos por colección y 20 verificaciones aprobadas, 0 fallidas (8 por colección, 3 adicionales de interacción y 1 conteo DAT-30).

## Compatibilidad mongosh

Versión 3: comprobaciones JavaScript propias, sin métodos assert del shell legado. Si una colección ya existe, 01 compara su validador y configuración antes de continuar; no la elimina ni sustituye.
