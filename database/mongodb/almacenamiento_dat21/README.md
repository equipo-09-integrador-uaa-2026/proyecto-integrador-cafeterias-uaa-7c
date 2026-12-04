
# DAT-21 — Crecimiento de almacenamiento MongoDB

## Objetivo

Complementar las mediciones de almacenamiento PostgreSQL mediante cargas sintéticas progresivas en MongoDB, diferenciando el tamaño lógico de los documentos, el almacenamiento asignado y el espacio ocupado por los índices.

## Infraestructura

| Elemento | Configuración |
|---|---|
| Motor | MongoDB 8.0.38 |
| Contenedor | cafeterias-analitica-mongodb-1 |
| Base experimental | cafeterias_dat21_lab |
| Colección | eventos_sinteticos |
| Topología | Standalone |
| Índices | 3 |

Se reutiliza la infraestructura analítica existente, definida en `backend/mongodb/compose.yaml`.

## Requisitos

- Docker y Docker Compose.
- MongoDB y mongosh.
- PowerShell.
- Python 3.13.
- Matplotlib.
- Credenciales administrativas configuradas en el contenedor.

## Scripts

| Archivo | Función |
|---|---|
| `01_preparar_carga.js` | Crear colección e índices. |
| `02_generar_carga.js` | Generar cargas progresivas. |
| `03_medir_almacenamiento.js` | Consultar métricas de almacenamiento. |
| `04_ejecutar_serie.ps1` | Automatizar cargas y mediciones. |
| `05_analizar_crecimiento.py` | Consolidar resultados y gráficas. |
| `06_verificar_integridad.js` | Comprobar documentos, índices e integridad. |
| `07_hash_intermotor.js` | Generar hash canónico entre motores. |

## Procedimiento de reproducción

Ejecutar desde la raíz del repositorio.

### 1. Iniciar el contenedor existente

```powershell
docker start cafeterias-analitica-mongodb-1
docker ps
```

### 2. Copiar los scripts

```powershell
docker cp database/mongodb/almacenamiento_dat21/01_preparar_carga.js cafeterias-analitica-mongodb-1:/tmp/dat21_preparar.js

docker cp database/mongodb/almacenamiento_dat21/02_generar_carga.js cafeterias-analitica-mongodb-1:/tmp/dat21_carga.js

docker cp database/mongodb/almacenamiento_dat21/03_medir_almacenamiento.js cafeterias-analitica-mongodb-1:/tmp/dat21_medir.js
```

### 3. Preparar la base experimental

Ejecutar únicamente si la base experimental no contiene colecciones.

```powershell
docker exec -it cafeterias-analitica-mongodb-1 sh
```

Dentro del contenedor:

```bash
mongosh --quiet --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --file /tmp/dat21_preparar.js
```

Verificar cero documentos y tres índices.

### 4. Comprobar la medición inicial

```bash
mongosh --quiet --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --eval 'const medicion = "M00"; load("/tmp/dat21_medir.js");'
```

Regresar a PowerShell:

```bash
exit
```

### 5. Ejecutar la serie experimental

```powershell
.\database\mongodb\almacenamiento_dat21\04_ejecutar_serie.ps1
```

La automatización genera archivos JavaScript temporales y los ejecuta mediante `mongosh --file`, evitando problemas de interpretación de comillas y salidas interactivas.

El comando `fsync` se ejecuta desde la base administrativa `admin`.

### 6. Generar análisis y gráficas

```powershell
.venv\Scripts\Activate.ps1
python database/mongodb/almacenamiento_dat21/05_analizar_crecimiento.py
```

La gráfica de comparación entre motores requiere el archivo de mediciones PostgreSQL.

### 7. Verificar integridad

```powershell
docker cp database/mongodb/almacenamiento_dat21/06_verificar_integridad.js cafeterias-analitica-mongodb-1:/tmp/dat21_integridad.js

docker exec -it cafeterias-analitica-mongodb-1 sh
```

Dentro del contenedor:

```bash
mongosh --quiet --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --file /tmp/dat21_integridad.js
```

```bash
exit
```

### 8. Generar hash intermotor

```powershell
docker cp database/mongodb/almacenamiento_dat21/07_hash_intermotor.js cafeterias-analitica-mongodb-1:/tmp/dat21_hash_intermotor.js

docker exec -it cafeterias-analitica-mongodb-1 sh
```

```bash
mongosh --quiet --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --file /tmp/dat21_hash_intermotor.js
```

```bash
exit
```

## Resultados obtenidos

| Indicador | Resultado |
|---|---:|
| Mediciones | 7 |
| Operaciones de carga | 5 |
| Documentos finales | 100 000 |
| Datos lógicos finales | 18 796 666 bytes |
| Almacenamiento inicial | 16 384 bytes |
| Almacenamiento final | 8 577 024 bytes |
| Crecimiento absoluto | 8 560 640 bytes |
| Crecimiento porcentual | 52250 % |
| Índices | 3 |
| Duplicados | 0 |
| Campus incorrectos | 0 |
| Errores de validación | 0 |
| Advertencias de validación | 0 |

La validación interna de la colección fue satisfactoria.

El hash canónico SHA-256 coincidió con PostgreSQL:

`bf989f38f88dd5a26d1ea74fa817923d787d2d90ea5563c2c283ba8c8610a81f`

## Precauciones

- No eliminar bases ni colecciones históricas.
- No repetir la preparación sobre colecciones existentes.
- No repetir cargas confirmadas.
- No almacenar credenciales administrativas en los scripts o evidencias.
- Si una carga falla parcialmente, comprobar el conteo antes de continuar.
- La reproducción completa requiere un espacio experimental nuevo y archivos de resultados independientes.
- La verificación histórica depende de la colección DAT-30 existente.
- Las métricas corresponden a una instancia standalone.
- No interpretar esta actividad como una prueba de replicación o sharding MongoDB.

## Documentación

- [Documento principal DAT-21](../../../docs/ingenieria/crecimiento_almacenamiento_dat21.md)
- [Resultados](../../../docs/ingenieria/resultados/dat21/)
- [Evidencias](../../../docs/ingenieria/evidencias_ingenieria/issue_195/)
- Issue #195.