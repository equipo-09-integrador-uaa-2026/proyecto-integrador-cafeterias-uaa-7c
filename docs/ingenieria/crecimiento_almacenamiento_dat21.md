
# DAT-21 — Medición del crecimiento de almacenamiento de fragmentos y réplicas

## 1. Información general

| Campo | Información |
|---|---|
| Proyecto | Sistema de Cafeterías UAA |
| Materia | Ingeniería de Datos I |
| Actividad | DAT-21 |
| Entrega | Segunda entrega |
| Issue | #195 |
| Responsable | Vanessa Carolina Torres Rojas |
| Rama | `feature/dat21-almacenamiento-crecimiento` |
| Fecha de ejecución | 03/12/2026 |
| Estado técnico | Implementado y validado |

## 2. Objetivo

Generar cargas sintéticas progresivas y medir el tamaño y crecimiento del almacenamiento de los fragmentos y réplicas PostgreSQL correspondientes a la infraestructura distribuida experimental del proyecto Cafeterías UAA.

Complementar el análisis mediante mediciones de almacenamiento en MongoDB, verificando la distribución, integridad y consistencia de los eventos sintéticos almacenados.

## 3. Antecedentes

Para la implementación de DAT-21 se reutilizó la infraestructura desarrollada en actividades anteriores de Ingeniería de Datos.

| Actividad | Antecedente |
|---|---|
| DAT-11 / DAT-32 | Fragmentación horizontal PostgreSQL por campus. |
| DAT-15 | Replicación física PostgreSQL primario-secundario. |
| DAT-17 | Partición de red y recuperación de replicación. |
| DAT-18 | Recuperación y resincronización de nodos. |
| DAT-19 | Monitoreo de estado y conectividad. |
| DAT-20 | Comprobación de usuarios y sesiones durante cargas. |
| DAT-28 | Almacenamiento analítico MongoDB. |
| DAT-29 | Alimentación analítica MongoDB. |
| DAT-30 | Carga de 100 000 eventos sintéticos. |
| DAT-31 | Consultas distribuidas y conciliación PostgreSQL. |

Se conservaron los contenedores, redes, volúmenes y datos históricos existentes.

## 4. Alcance

La actividad comprende:

- Diagnóstico inicial de la infraestructura.
- Preparación de espacios de almacenamiento independientes.
- Medición inicial de las bases de datos.
- Generación determinista de eventos sintéticos.
- Inserción progresiva de 100 000 eventos.
- Medición del almacenamiento de tablas e índices.
- Medición del crecimiento de cada fragmento.
- Comparación del almacenamiento entre primario y réplica.
- Medición complementaria de almacenamiento MongoDB.
- Generación de archivos de resultados y gráficas.
- Verificación de integridad y conciliación.
- Conservación de los conteos históricos de DAT-30.

No se implementó una nueva arquitectura distribuida ni se modificó la topología de replicación existente.

## 5. Infraestructura experimental

### 5.1. Tecnologías utilizadas

- PostgreSQL 18.
- MongoDB 8.0.38.
- Docker y Docker Compose.
- Windows PowerShell.
- Python 3.13.
- Matplotlib 3.11.2.
- SQL.
- JavaScript mediante mongosh.
- Git y GitHub.
- Visual Studio Code.

### 5.2. Nodos PostgreSQL

| Laboratorio | Nodo | Contenedor | Base de datos | Función |
|---|---|---|---|---|
| DAT-11 | N0 | `cafeterias-dat11-n0` | `cafeterias_n0` | Referencia global. |
| DAT-11 | N1 | `cafeterias-dat11-n1` | `cafeterias_n1` | Fragmento Campus Central. |
| DAT-11 | N2 | `cafeterias-dat11-n2` | `cafeterias_n2` | Fragmento Posta Zootécnica. |
| DAT-11 | N3 | `cafeterias-dat11-n3` | `cafeterias_n3` | Fragmento Campus Sur. |
| DAT-17 | N1 | `cafeterias-dat17-n1` | `dat17_lab` | Primario. |
| DAT-17 | N1-R | `cafeterias-dat17-n1r` | `dat17_lab` | Réplica física. |

Los laboratorios DAT-11 y DAT-17 son independientes.

La fragmentación horizontal se comprobó en DAT-11, mientras que la replicación física asíncrona se verificó en DAT-17.

### 5.3. MongoDB

| Elemento | Configuración |
|---|---|
| Contenedor | `cafeterias-analitica-mongodb-1` |
| Base experimental | `cafeterias_dat21_lab` |
| Colección | `eventos_sinteticos` |
| Topología | Standalone |
| Índices | 3 |

MongoDB se utilizó como complemento del análisis de almacenamiento, sin implementar replicación ni sharding.

### 5.4. Diagnóstico inicial

| Indicador | Resultado |
|---|---:|
| Contenedores existentes | 16 |
| Contenedores activos inicialmente | 1 |
| Contenedores activos después de la preparación | 8 |
| Redes Docker | 8 |
| Volúmenes Docker | 40 |
| Almacenamiento de imágenes Docker | 11.48 GB |
| Almacenamiento de volúmenes Docker | 3.43 GB |

No se eliminaron contenedores, imágenes ni volúmenes.

## 6. Diseño experimental

### 6.1. Aislamiento de datos

En PostgreSQL se creó el esquema independiente:

`dat21_lab`

Dentro del esquema se creó la tabla:

`dat21_lab.eventos_sinteticos`

En MongoDB se creó la base:

`cafeterias_dat21_lab`

Con la colección:

`eventos_sinteticos`

La separación de espacios de almacenamiento permitió realizar las pruebas sin sobrescribir las tablas y colecciones de actividades anteriores.

### 6.2. Estructura de eventos sintéticos

Se utilizó una estructura equivalente a la empleada en DAT-30.

| Campo | Descripción |
|---|---|
| `id_evento` | Identificador único del evento. |
| `fecha_hora_utc` | Fecha y hora del evento en UTC. |
| `id_campus` | Campus asociado. |
| `id_establecimiento` | Establecimiento asociado. |
| `id_producto` | Producto consultado. |
| `tipo_evento` | Tipo de consulta realizada. |
| `duracion_ms` | Duración sintética del evento. |
| `resultado` | Resultado de la operación. |

Los eventos fueron generados de manera determinista mediante SQL y JavaScript.

No se utilizaron datos personales ni transacciones reales.

### 6.3. Distribución por campus

La asignación de campus se realizó mediante la expresión:

`1 + ((id_evento - 1) % 3)`

Esta distribución permitió generar fragmentos aproximadamente equilibrados.

Los nodos N1, N2 y N3 incorporaron una restricción adicional denominada `chk_campus_fragmento`, encargada de limitar los registros al campus correspondiente.

### 6.4. Etapas de carga y medición

| Medición | Registros nuevos | Registros acumulados |
|---|---:|---:|
| M00 | 0 | 0 |
| M01 | 10 000 | 10 000 |
| M02 | 15 000 | 25 000 |
| M03 | 25 000 | 50 000 |
| M04 | 25 000 | 75 000 |
| M05 | 25 000 | 100 000 |
| M06 | 0 | 100 000 |

M00 corresponde a la línea base posterior a la creación de las estructuras experimentales.

M06 corresponde a una medición adicional sin inserciones, destinada a observar posibles variaciones posteriores a la carga final.

### 6.5. Métricas PostgreSQL

Las mediciones se realizaron mediante las funciones:

- `pg_database_size()`.
- `pg_relation_size()`.
- `pg_table_size()`.
- `pg_indexes_size()`.
- `pg_total_relation_size()`.

Se registraron los tamaños exactos en bytes.

### 6.6. Métricas MongoDB

Se utilizaron las siguientes métricas:

- `countDocuments()`.
- `size`.
- `storageSize`.
- `totalIndexSize`.
- `totalSize`.
- `nindexes`.

Se utilizó el comando `fsync` desde la base administrativa `admin` antes de registrar las mediciones.

### 6.7. Cálculo de crecimiento

El crecimiento absoluto se calculó mediante:

`Crecimiento absoluto = Tamaño final - Tamaño inicial`

El crecimiento porcentual se calculó mediante:

`Crecimiento porcentual = ((Tamaño final - Tamaño inicial) / Tamaño inicial) * 100`

Para representar los tamaños en MiB se utilizó:

`MiB = Bytes / 1 048 576`

## 7. Implementación

### 7.1. PostgreSQL

Los scripts se encuentran en:

`database/postgresql/almacenamiento_dat21/`

| Archivo | Función |
|---|---|
| `01_preparar_carga.sql` | Creación del esquema y tabla experimental. |
| `02_generar_carga.sql` | Generación determinista de eventos. |
| `03_medir_almacenamiento.sql` | Consulta de métricas de almacenamiento. |
| `04_verificar_integridad.sql` | Verificación de registros, distribución y hashes. |
| `05_ejecutar_mediciones.ps1` | Registro automatizado de mediciones. |
| `06_ejecutar_carga.ps1` | Ejecución controlada de cargas progresivas. |
| `07_ejecutar_serie.ps1` | Automatización de las etapas M02–M05. |
| `08_analizar_crecimiento.py` | Consolidación de métricas y generación de gráficas. |
| `09_hash_intermotor.sql` | Generación del hash canónico entre motores. |

### 7.2. MongoDB

Los scripts se encuentran en:

`database/mongodb/almacenamiento_dat21/`

| Archivo | Función |
|---|---|
| `01_preparar_carga.js` | Creación de colección e índices. |
| `02_generar_carga.js` | Generación y carga progresiva de eventos. |
| `03_medir_almacenamiento.js` | Consulta de métricas de almacenamiento. |
| `04_ejecutar_serie.ps1` | Automatización de cargas y mediciones. |
| `05_analizar_crecimiento.py` | Análisis y generación de gráficas. |
| `06_verificar_integridad.js` | Validación de documentos e índices. |
| `07_hash_intermotor.js` | Generación del hash canónico entre motores. |

## 8. Casos de prueba

| Prueba | Descripción | Resultado |
|---|---|---|
| P01 | Diagnóstico inicial de infraestructura. | Satisfactorio. |
| P02 | Preparación de esquemas y restricciones PostgreSQL. | Satisfactorio. |
| P03 | Registro de la línea base M00. | Satisfactorio. |
| P04 | Ejecución de cargas progresivas PostgreSQL. | Satisfactorio. |
| P05 | Análisis del crecimiento y replicación. | Satisfactorio. |
| P06 | Cargas y mediciones complementarias MongoDB. | Satisfactorio. |
| P07 | Integridad y conciliación final. | Satisfactorio. |

## 9. Resultados PostgreSQL

### 9.1. Almacenamiento previo a la preparación

| Nodo | Tamaño de base de datos (bytes) |
|---|---:|
| DAT11-N0 | 19 658 431 |
| DAT11-N1 | 12 187 327 |
| DAT11-N2 | 12 154 559 |
| DAT11-N3 | 12 154 559 |
| DAT17-N1 | 19 429 055 |
| DAT17-N1R | 19 084 991 |

### 9.2. Línea base M00

| Nodo | Registros | Base de datos (bytes) | Relación total (bytes) |
|---|---:|---:|---:|
| DAT11-N0 | 0 | 19 683 007 | 8 192 |
| DAT11-N1 | 0 | 12 211 903 | 8 192 |
| DAT11-N2 | 0 | 12 179 135 | 8 192 |
| DAT11-N3 | 0 | 12 179 135 | 8 192 |
| DAT17-N1 | 0 | 19 461 823 | 8 192 |
| DAT17-N1R | 0 | 19 117 759 | 8 192 |

Las tablas experimentales se encontraron inicialmente vacías.

El almacenamiento inicial de 8 192 bytes corresponde al índice de la llave primaria.

### 9.3. Distribución de registros

| Medición | N0 | N1 | N2 | N3 | Primario | Réplica |
|---|---:|---:|---:|---:|---:|---:|
| M00 | 0 | 0 | 0 | 0 | 0 | 0 |
| M01 | 10 000 | 3 334 | 3 333 | 3 333 | 10 000 | 10 000 |
| M02 | 25 000 | 8 334 | 8 333 | 8 333 | 25 000 | 25 000 |
| M03 | 50 000 | 16 667 | 16 667 | 16 666 | 50 000 | 50 000 |
| M04 | 75 000 | 25 000 | 25 000 | 25 000 | 75 000 | 75 000 |
| M05 | 100 000 | 33 334 | 33 333 | 33 333 | 100 000 | 100 000 |
| M06 | 100 000 | 33 334 | 33 333 | 33 333 | 100 000 | 100 000 |

### 9.4. Serie de almacenamiento

Tamaño total de cada relación experimental, incluyendo índices, expresado en bytes.

| Medición | N0 | N1 | N2 | N3 | Primario | Réplica |
|---|---:|---:|---:|---:|---:|---:|
| M00 | 8192 | 8192 | 8192 | 8192 | 8192 | 8192 |
| M01 | 1155072 | 401408 | 425984 | 401408 | 1163264 | 1163264 |
| M02 | 2818048 | 950272 | 1015808 | 942080 | 2818048 | 2818048 |
| M03 | 5578752 | 1851392 | 1982464 | 1835008 | 5578752 | 5578752 |
| M04 | 8339456 | 2752512 | 2949120 | 2727936 | 8339456 | 8339456 |
| M05 | 11108352 | 3645440 | 3899392 | 3612672 | 11108352 | 11108352 |
| M06 | 11108352 | 3645440 | 3899392 | 3612672 | 11108352 | 11108352 |

### 9.5. Crecimiento absoluto y porcentual

Comparación entre M00 y M06.

| Nodo | Crecimiento (bytes) | Crecimiento (MiB) | Crecimiento (%) |
|---|---:|---:|---:|
| DAT11-N0 | 11 100 160 | 10.5859 | 135500 |
| DAT11-N1 | 3 637 248 | 3.4688 | 44400 |
| DAT11-N2 | 3 891 200 | 3.7109 | 47500 |
| DAT11-N3 | 3 604 480 | 3.4375 | 44000 |
| DAT17-N1 | 11 100 160 | 10.5859 | 135500 |
| DAT17-N1R | 11 100 160 | 10.5859 | 135500 |

Los porcentajes elevados se explican por el reducido tamaño de almacenamiento inicial de las relaciones experimentales.

El fragmento N2 presentó un tamaño superior a N1 y N3, a pesar de almacenar una cantidad similar de registros. Esta diferencia se documentó como una característica observada de la distribución física, sin establecer una causa específica no comprobada.

### 9.6. Crecimiento de fragmentos

![Crecimiento de fragmentos PostgreSQL](resultados/dat21/01_crecimiento_fragmentos.png)

### 9.7. Crecimiento del primario y la réplica

![Crecimiento de replicación PostgreSQL](resultados/dat21/02_crecimiento_replicacion.png)

### 9.8. Composición del almacenamiento

![Composición del almacenamiento PostgreSQL](resultados/dat21/03_composicion_almacenamiento.png)

### 9.9. Crecimiento de las bases de datos

![Crecimiento de bases PostgreSQL](resultados/dat21/04_crecimiento_bases_datos.png)

### 9.10. Replicación física

| Indicador | Resultado |
|---|---|
| Modalidad | Física asíncrona. |
| Mecanismo | Streaming WAL. |
| Registros finales del primario | 100 000 |
| Registros finales de la réplica | 100 000 |
| Diferencia de tamaño de relación M00–M06 | 0 bytes en cada medición. |
| Retraso WAL final | 0 bytes |
| Estado final | Streaming |

La igualdad del tamaño de la relación experimental no implica que las bases de datos completas deban ocupar exactamente el mismo espacio.

La diferencia observada entre los tamaños completos del primario y la réplica se mantuvo diferenciada de la medición correspondiente a la tabla experimental.

## 10. Resultados MongoDB

### 10.1. Serie de mediciones

| Medición | Documentos | Datos lógicos (bytes) | Almacenamiento (bytes) | Índices (bytes) | Total (bytes) |
|---|---:|---:|---:|---:|---:|
| M00 | 0 | 0 | 4096 | 12288 | 16384 |
| M01 | 10000 | 1879666 | 487424 | 278528 | 765952 |
| M02 | 25000 | 4699166 | 1675264 | 897024 | 2572288 |
| M03 | 50000 | 9398338 | 3555328 | 1712128 | 5267456 |
| M04 | 75000 | 14097500 | 4530176 | 2220032 | 6750208 |
| M05 | 100000 | 18796666 | 5509120 | 3067904 | 8577024 |
| M06 | 100000 | 18796666 | 5509120 | 3067904 | 8577024 |

### 10.2. Resumen de crecimiento

| Indicador | Resultado |
|---|---:|
| Documentos finales | 100 000 |
| Datos lógicos finales | 18 796 666 bytes |
| Almacenamiento inicial | 16 384 bytes |
| Almacenamiento final | 8 577 024 bytes |
| Crecimiento absoluto | 8 560 640 bytes |
| Crecimiento en MiB | 8.1641 |
| Crecimiento porcentual | 52250 % |
| Índices | 3 |

### 10.3. Crecimiento de almacenamiento

![Crecimiento MongoDB](resultados/dat21/05_crecimiento_mongodb.png)

### 10.4. Composición del almacenamiento

![Composición del almacenamiento MongoDB](resultados/dat21/06_composicion_mongodb.png)

Se observó que el almacenamiento asignado a los documentos fue inferior a su tamaño lógico.

Esta diferencia es compatible con los mecanismos de almacenamiento y compresión del motor, aunque no se realizó una prueba específica para aislar la contribución de cada mecanismo.

## 11. Comparación descriptiva entre motores

![Comparación entre motores](resultados/dat21/07_comparacion_motores.png)

| Motor | Registros | Almacenamiento total final (bytes) |
|---|---:|---:|
| PostgreSQL N0 | 100 000 | 11 108 352 |
| MongoDB | 100 000 | 8 577 024 |

Ambos motores almacenaron los mismos eventos de negocio, verificados mediante un hash canónico.

Sin embargo, sus formatos de almacenamiento, estructuras internas, índices y mecanismos de compresión son diferentes.

Los resultados representan una comparación descriptiva del laboratorio y no permiten establecer una superioridad general de un motor sobre otro.

## 12. Verificación de integridad

### 12.1. Fragmentación PostgreSQL

Se comprobó:

- Existencia de 100 000 registros únicos en N0.
- Distribución correcta de los registros entre N1, N2 y N3.
- Ausencia de identificadores duplicados.
- Ausencia de identificadores fuera del intervalo esperado.
- Ausencia de eventos asociados a un campus incorrecto.
- Coincidencia de los hashes MD5 de los fragmentos con N0.

| Campus | Registros | MD5 |
|---|---:|---|
| Campus Central | 33334 | `74f6c6296899f4ca09f4d5612679a671` |
| Posta Zootécnica | 33333 | `f237858f06b81fa99fb03dd15c329798` |
| Campus Sur | 33333 | `3ed090ab3f5139264a464bb698fc62ea` |

Los tres hashes coincidieron con los correspondientes conjuntos de registros de N0.

### 12.2. Integridad primario-réplica

El hash SHA-256 global obtenido en N0, DAT17-N1 y DAT17-N1R fue:

`276c5b09f1371ee3c0ea37aa769b7340e63599124e0d1fc03b5de5fd03775234`

La coincidencia de los hashes permitió comprobar la consistencia del contenido de los eventos almacenados.

### 12.3. Integridad MongoDB

| Comprobación | Resultado |
|---|---|
| Documentos | 100 000 |
| Identificador mínimo | 1 |
| Identificador máximo | 100 000 |
| Duplicados | 0 |
| Campus incorrectos | 0 |
| Índices | 3 |
| Validación interna | `true` |
| Errores internos | 0 |
| Advertencias internas | 0 |

### 12.4. Conciliación entre motores

Se normalizaron los ocho campos de negocio utilizando:

- Orden ascendente por `id_evento`.
- Fechas UTC con precisión de milisegundos.
- Separación de campos mediante el carácter `|`.
- Separación de registros mediante saltos de línea.
- Codificación UTF-8.
- Algoritmo SHA-256.

Hash obtenido en PostgreSQL y MongoDB:

`bf989f38f88dd5a26d1ea74fa817923d787d2d90ea5563c2c283ba8c8610a81f`

Ambos hashes coincidieron.

La conciliación comprende los ocho campos de negocio y excluye los identificadores internos generados por MongoDB.

## 13. Conservación de datos históricos

Se verificaron los conteos de los registros correspondientes a DAT-30 después de concluir las cargas DAT-21.

| Nodo | Registros históricos conservados |
|---|---:|
| DAT11-N0 | 100 000 |
| DAT11-N1 | 33 334 |
| DAT11-N2 | 33 333 |
| DAT11-N3 | 33 333 |
| DAT17-N1 | 100 000 |
| DAT17-N1R | 100 000 |
| MongoDB DAT-30 | 100 000 |

Los conteos históricos permanecieron sin modificaciones.

No se ejecutaron operaciones de eliminación ni sobrescritura sobre los espacios de almacenamiento utilizados por DAT-30.

La comprobación histórica realizada corresponde a conteos de registros y no a una nueva comparación de todos sus hashes.

## 14. Incidencias y soluciones

| Incidencia | Solución |
|---|---|
| Matplotlib no disponible en el Python global. | Activación del entorno virtual `.venv`, donde se encontraba instalado Matplotlib 3.11.2. |
| Archivos JavaScript no localizados por Docker. | Verificación de rutas, guardado de archivos y copia al contenedor. |
| Error ENOENT al ejecutar scripts MongoDB. | Comprobación de la existencia de los scripts dentro del contenedor. |
| Error de ejecución de `fsync`. | Ejecución del comando desde la base administrativa `admin`. |
| Pérdida de comillas durante la ejecución desde PowerShell. | Generación de un archivo JavaScript temporal y ejecución mediante `mongosh --file`. |
| Salida interactiva incompatible con JSON. | Eliminación del modo interactivo y extracción de la línea JSON correspondiente. |
| Fragmentos de resultados interpretados como comandos PowerShell. | Continuación desde la terminal sin modificar la infraestructura ni los datos. |

Las incidencias fueron corregidas y las operaciones correspondientes se ejecutaron satisfactoriamente.

## 15. Resultados y archivos generados

Los resultados se almacenan en:

`docs/ingenieria/resultados/dat21/`

| Archivo | Contenido |
|---|---|
| `mediciones_postgresql.csv` | 42 mediciones PostgreSQL. |
| `cargas_postgresql.csv` | 25 operaciones de carga PostgreSQL. |
| `resumen_crecimiento_postgresql.csv` | Crecimiento absoluto y porcentual por nodo. |
| `comparacion_replicacion.csv` | Comparación del primario y la réplica. |
| `mediciones_mongodb.csv` | 7 mediciones MongoDB. |
| `cargas_mongodb.txt` | Registro de las cinco cargas MongoDB. |
| `resumen_crecimiento_mongodb.csv` | Resumen de crecimiento MongoDB. |
| `01_crecimiento_fragmentos.png` | Crecimiento de fragmentos PostgreSQL. |
| `02_crecimiento_replicacion.png` | Crecimiento del primario y la réplica. |
| `03_composicion_almacenamiento.png` | Composición del almacenamiento PostgreSQL. |
| `04_crecimiento_bases_datos.png` | Crecimiento de las bases PostgreSQL. |
| `05_crecimiento_mongodb.png` | Crecimiento de almacenamiento MongoDB. |
| `06_composicion_mongodb.png` | Composición del almacenamiento MongoDB. |
| `07_comparacion_motores.png` | Comparación descriptiva entre motores. |

## 16. Evidencias de ejecución

Las evidencias correspondientes al Issue #195 se encuentran en:

[evidencias_ingenieria/issue_195/](evidencias_ingenieria/issue_195/)

| Evidencias | Contenido |
|---|---|
| 01–14 | Diagnóstico y preparación PostgreSQL. |
| 15–31 | Cargas progresivas y mediciones PostgreSQL. |
| 32–33 | Matplotlib y análisis PostgreSQL. |
| 34–44 | Preparación e incidencias MongoDB. |
| 45–51 | Cargas y mediciones MongoDB. |
| 52–54 | Consolidación de resultados y generación de gráficas. |
| 55–60 | Integridad de fragmentos, primario y réplica. |
| 61 | Estado final de replicación WAL. |
| 62–63 | Integridad MongoDB. |
| 64–65 | Conciliación SHA-256 entre motores. |

Total: 65 imágenes PNG.

Las capturas se encuentran organizadas cronológicamente y utilizan la nomenclatura:

`issue195_XX_descripcion.png`

## 17. Limitaciones

- La arquitectura utilizada corresponde a laboratorios experimentales independientes.
- No existe una réplica física individual para cada fragmento de campus.
- MongoDB utiliza una topología standalone.
- Las cargas corresponden a eventos sintéticos y no a usuarios reales.
- No se evaluó el crecimiento bajo cargas concurrentes de producción.
- No se realizó una prueba de capacidad máxima de almacenamiento.
- No se incluyó el tamaño total de archivos WAL dentro de la métrica de tamaño de relación.
- Las métricas de bases de datos completas pueden incluir estructuras ajenas a DAT-21.
- Los motores utilizan mecanismos de almacenamiento diferentes.
- Los porcentajes de crecimiento dependen del reducido tamaño de la línea base experimental.

## 18. Resultados generales

| Indicador | Resultado |
|---|---:|
| Nodos PostgreSQL evaluados | 6 |
| Instancias MongoDB evaluadas | 1 |
| Etapas de medición | 7 |
| Mediciones PostgreSQL | 42 |
| Mediciones MongoDB | 7 |
| Mediciones totales | 49 |
| Operaciones de carga PostgreSQL | 25 |
| Operaciones de carga MongoDB | 5 |
| Operaciones de carga totales | 30 |
| Eventos sintéticos únicos | 100 000 |
| Hashes de fragmentos coincidentes | 3/3 |
| Diferencia final de tamaño de relación primario-réplica | 0 bytes |
| Retraso WAL final | 0 bytes |
| Conciliación entre motores | Satisfactoria |
| Gráficas generadas | 7 |
| Archivos de resultados | 14 |
| Evidencias de ejecución | 65 |

## 19. Conclusiones

La implementación de DAT-21 permitió medir y documentar el crecimiento del almacenamiento de los fragmentos PostgreSQL y del laboratorio de replicación física mediante cargas sintéticas progresivas.

Se realizaron 49 mediciones distribuidas entre PostgreSQL y MongoDB, junto con 30 operaciones de carga satisfactorias.

Los tres fragmentos PostgreSQL conservaron una distribución equilibrada y consistente con el conjunto global de 100 000 eventos.

El primario y la réplica presentaron tamaños iguales de la relación experimental durante las siete etapas de medición, con coincidencia de los hashes de contenido y un retraso WAL final de cero bytes.

MongoDB permitió complementar el análisis mediante métricas de tamaño lógico, almacenamiento asignado e índices.

La conciliación SHA-256 entre PostgreSQL y MongoDB confirmó la coincidencia de los ocho campos de negocio de los eventos sintéticos.

Los resultados obtenidos permiten considerar satisfecho el objetivo técnico de DAT-21 dentro del alcance experimental implementado.

## 20. Trazabilidad

| Elemento | Referencia |
|---|---|
| Actividad | DAT-21 |
| Issue | [#195](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/issues/195) |
| Rama | `feature/dat21-almacenamiento-crecimiento` |
| Implementación PostgreSQL | `database/postgresql/almacenamiento_dat21/` |
| Implementación MongoDB | `database/mongodb/almacenamiento_dat21/` |
| Resultados | `docs/ingenieria/resultados/dat21/` |
| Evidencias | `docs/ingenieria/evidencias_ingenieria/issue_195/` |
| Bitácora IA | `docs/bitacora_ia.md` |
| Registro de decisiones | `docs/registro_decisiones.md` — DEC-057 |
| Commit de implementación | `af8b4e4` |
| Pull Request | [#198](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/198) |