# Procesamiento de archivos y limpieza de datos con Python

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA
**Responsable:** Valeria Bernal Salcedo
**Fecha:** 2026-11-16
**Issue relacionado:** #5
**Rúbrica:** PY-09, PY-10 y PY-11

## 1. Objetivo

Implementar procesos de lectura, escritura, validación y limpieza de información del catálogo de cafeterías utilizando Python, archivos JSON y CSV, y la biblioteca pandas.

Los procesos permiten preparar registros para su posterior integración con el sistema de bases de datos, sin utilizar información personal ni datos oficiales de la UAA.

## 2. Organización de archivos

La implementación se distribuye en los siguientes componentes:

| Archivo | Responsabilidad |
|---|---|
| `etl/lectura_json.py` | Lectura y validación estructural de archivos JSON |
| `etl/archivos.py` | Lectura y escritura de JSON y CSV |
| `etl/limpieza.py` | Normalización, validación y depuración de registros mediante pandas |
| `scripts/demostrar_archivos.py` | Demostración de lectura y escritura de tres productos ficticios |
| `scripts/limpiar_catalogo.py` | Ejecución del proceso de limpieza y generación del CSV depurado |
| `examples/catalogo_sucio.csv` | Datos de entrada sintéticos con errores intencionales |
| `generated/catalogo_limpio.csv` | Resultado generado localmente, excluido del repositorio |

## 3. Lectura y escritura de JSON y CSV

La implementación utiliza gestores de contexto `with` para abrir y cerrar archivos correctamente.

Para los archivos JSON se utilizan las funcionalidades del módulo `json`. Para los archivos CSV se utiliza el módulo `csv`, incluyendo `DictReader` y `DictWriter`.

Se implementaron las funciones:

- `cargar_registros_json()`
- `guardar_registros_json()`
- `cargar_registros_csv()`
- `guardar_registros_csv()`

También se aplican validaciones para detectar errores de lectura, problemas de estructura y encabezados CSV incorrectos.

Los errores se representan mediante excepciones como `ErrorLecturaDatos` y `ErrorEscrituraDatos`.

## 4. Proceso de limpieza con pandas

La función principal es `limpiar_catalogo()`, ubicada en `etl/limpieza.py`.

El proceso realiza las siguientes operaciones:

1. Comprueba que existan todas las columnas requeridas.
2. Reemplaza valores nulos por cadenas vacías para identificar registros incompletos.
3. Elimina espacios sobrantes y normaliza nombres de productos.
4. Comprueba que los identificadores sean cadenas con formato de entero positivo.
5. Valida importes utilizando `Decimal`, rechazando precios negativos, no finitos o con fracciones de centavo.
6. Normaliza la disponibilidad a las cadenas `true` y `false`.
7. Detecta productos duplicados mediante la combinación de `id_campus`, `id_establecimiento` e `id_producto`.
8. Conserva los registros válidos y construye un resumen de descartes.

Los identificadores, precios y valores de disponibilidad quedan representados como cadenas normalizadas en el CSV de salida. La conversión definitiva a tipos de base de datos queda pendiente de la importación a PostgreSQL.

Cada fila descartada recibe un único motivo, determinado por el orden de las validaciones.

## 5. Datos sintéticos utilizados

Se creó un CSV de demostración con diez registros.

Algunos contienen errores intencionales: identificadores no numéricos, precios negativos, fracciones de centavo, nombres vacíos, productos duplicados y valores de disponibilidad desconocidos.

**Estos datos no representan información oficial de la UAA ni establecimientos reales.**

### Resultados esperados de la limpieza

| Concepto | Filas |
|---|---:|
| Registros de entrada | 10 |
| Registros válidos | 4 |
| Registros descartados | 6 |
| Campos faltantes | 1 |
| Identificadores inválidos | 1 |
| Precios inválidos | 2 |
| Disponibilidad inválida | 1 |
| Duplicados | 1 |

Estos resultados deben comprobarse mediante la ejecución local de `scripts/limpiar_catalogo.py`.

### Registros que deben conservarse

| Campus | Establecimiento | Producto | Nombre | Precio | Disponible |
|---|---|---|---|---|---|
| 1 | 10 | 1 | Sandwich de prueba | 45.00 | true |
| 1 | 10 | 2 | Agua de prueba | 18.00 | true |
| 2 | 20 | 1 | Ensalada de prueba | 55.00 | false |
| 2 | 20 | 2 | Cafe de prueba | 27.00 | true |

Es correcto conservar ambos productos con `id_producto=1`, ya que pertenecen a campus y establecimientos diferentes.

## 6. Ejecución reproducible

Desde la carpeta `backend`, con el entorno virtual activado:

**Demostración JSON/CSV:**

`python scripts/demostrar_archivos.py`

**Limpieza con pandas:**

`python scripts/limpiar_catalogo.py`

**Pruebas automatizadas:**

`python -m pytest -v`

**Revisión de estilo:**

`python -m ruff check .`

**Medición de cobertura:**

`python -m pytest --cov=cafeterias_api --cov-report=term-missing`

Los archivos de salida se generan en `backend/generated/`, que está excluido de Git.

## 7. Pruebas y evidencias

Se incorporaron pruebas para:

- Lectura y escritura correcta de JSON y CSV.
- Archivos inexistentes o con formatos incorrectos.
- Detección de columnas faltantes.
- Normalización de nombres y disponibilidad.
- Precios válidos e inválidos.
- Identificación de productos duplicados.
- Conservación de identificadores locales en diferentes campus.
- Tratamiento de valores nulos y tablas vacías.

**Resultados locales:** pruebas aprobadas: 80 passed, cobertura: 99%

Las capturas de ejecución se conservan en `docs/python/evidencias_python/`.

## 8. Relación con la arquitectura del sistema

Este ETL constituye una utilidad interna del backend Python. No está conectado todavía a los endpoints REST ni importa registros automáticamente a PostgreSQL.

La clave lógica compuesta utilizada para detectar duplicados es compatible conceptualmente con la separación del catálogo por campus y establecimiento.

No obstante, los scripts de demostración no sustituyen las restricciones de integridad, claves foráneas ni transacciones que deberán establecerse en la base relacional.

## 9. Limitaciones y próximos pasos

El proceso trabaja con datos sintéticos de volumen pequeño y permite generar resultados reproducibles.

No se han implementado todavía validaciones contra un catálogo real de campus, cafeterías y establecimientos.

La limpieza no demuestra por sí misma fragmentación, replicación o disponibilidad de los nodos de PostgreSQL.

En el Issue #6 se implementará un generador de 100 000 eventos sintéticos para realizar pruebas de volumen independientes de este catálogo de ejemplo.

## 10. Conclusión

Se implementaron herramientas de lectura y escritura JSON/CSV y un proceso ETL de limpieza con pandas.

El resultado permite identificar registros inválidos, normalizar información y generar un CSV de salida preparado para procesos posteriores de integración.

La implementación contribuye al cumplimiento de PY-09, PY-10 y PY-11 de la rúbrica y conserva la separación entre código fuente, datos sintéticos y archivos generados.

**Referencias:** Issue #5, DEC-006, DEC-007 y DEC-008.