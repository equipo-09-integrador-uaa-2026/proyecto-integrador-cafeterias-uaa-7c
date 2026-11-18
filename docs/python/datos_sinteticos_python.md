# Generación y verificación de 100 000 eventos sintéticos con Python

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA

**Responsable:** Valeria Bernal Salcedo

**Fecha:** 2026-11-16

**Issue relacionado:** #6

**Rúbrica:** PY-36

## 1. Objetivo

Implementar un generador configurable de eventos sintéticos mediante Python que permita producir al menos 100 000 registros, comprobar la cantidad generada y analizar su distribución lógica por campus.

El objetivo es demostrar la capacidad de generar y procesar información de prueba de forma reproducible, sin utilizar datos personales ni registros operativos reales.

## 2. Organización de archivos

| Archivo | Responsabilidad |
|---|---|
| `src/cafeterias_api/etl/generador_sintetico.py` | Generación y verificación de eventos |
| `scripts/generar_datos_sinteticos.py` | Interfaz de ejecución mediante argumentos de terminal |
| `tests/test_generador_sintetico.py` | Pruebas automatizadas del generador |
| `generated/eventos_sinteticos.csv` | Dataset generado localmente, excluido de Git |

El código utiliza módulos de la biblioteca estándar de Python: `csv`, `random`, `datetime`, `pathlib`, `collections`, `argparse` y `time`.

No es necesario incorporar información personal ni conectar una base de datos para ejecutar el generador.

## 3. Parámetros de configuración

El script admite tres argumentos:

| Parámetro | Valor utilizado | Función |
|---|---|---|
| `--cantidad` | `100000` | Número de eventos |
| `--semilla` | `2026` | Inicialización del generador seudoaleatorio |
| `--salida` | `generated/eventos_sinteticos.csv` | Ruta del archivo de salida |

Comando de reproducción, ejecutado desde `backend`:

`python scripts/generar_datos_sinteticos.py --cantidad 100000 --semilla 2026 --salida generated/eventos_sinteticos.csv`

El uso de la misma semilla, el mismo código y un entorno compatible permite reproducir los resultados. La prueba automatizada compara el contenido de dos archivos generados con parámetros idénticos.

## 4. Estructura del dataset

Los eventos utilizan los siguientes campos:

| Campo | Descripción |
|---|---|
| `id_evento` | Identificador consecutivo desde 1 |
| `fecha_hora_utc` | Fecha y hora ficticia en formato ISO 8601 UTC |
| `id_campus` | Identificador del campus de demostración |
| `id_establecimiento` | Establecimiento ficticio asociado |
| `id_producto` | Producto ficticio asociado |
| `tipo_evento` | Tipo de consulta simulada |
| `duracion_ms` | Duración simulada en milisegundos |
| `resultado` | Resultado simulado: `ok` o `error` |

La fecha inicial configurada es el 1 de noviembre de 2026 a las 00:00 UTC. Cada evento posterior avanza un segundo respecto al anterior.

Los tipos de eventos posibles son `consulta_menu`, `consulta_producto` y `consulta_disponibilidad`.

Las duraciones simuladas se generan entre 20 y 3000 milisegundos. El resultado también es simulado y no representa mediciones de rendimiento de una API real.

## 5. Distribución por campus

El generador utiliza dos campus ficticios, coherentes con los datos de demostración del backend:

| Campus | Establecimiento | Productos asociados | Eventos esperados |
|---|---|---|---:|
| 1 | 10 | 1 y 2 | 50 000 |
| 2 | 20 | 1 | 50 000 |
| **Total** | | | **100 000** |

El algoritmo alterna los identificadores de campus para garantizar una distribución equilibrada cuando la cantidad es par.

Esta distribución es lógica y simulada. No representa la fragmentación física de tablas ni la replicación entre servidores PostgreSQL.

## 6. Estrategia de generación

La función `generar_eventos_csv()` crea los eventos progresivamente.

Se utiliza `csv.DictWriter` para escribir directamente cada registro en el archivo mediante un administrador de contexto `with`.

Esto evita conservar simultáneamente los 100 000 eventos en una lista de Python.

Para construir datos variables se utiliza `random.Random(semilla)`, que permite repetir la secuencia seudoaleatoria bajo las mismas condiciones.

El generador valida que la cantidad sea un entero positivo y que la semilla sea un entero.

## 7. Verificación de resultados

La función `resumir_eventos_csv()` vuelve a leer el archivo mediante `csv.DictReader`.

Durante este proceso se comprueban los encabezados, se detectan filas incompletas y se valida que cada registro corresponda a uno de los campus ficticios definidos.

La función devuelve el total de registros leídos y un resumen por campus.

El script principal compara el total recuperado con la cantidad solicitada y produce un error si no coinciden.

### Resultados de la ejecución local

- **Cantidad solicitada:** 100 000 eventos.
- **Cantidad verificada:** 100 000 eventos.
- **Campus demo 1:** 50 000.
- **Campus demo 2:** 50 000.
- **Semilla:** 2026.
- **Tiempo de generación y verificación:** 1.066 s.
- **Tamaño del CSV:**  6,150,735 bytes.
- **Archivo:** `backend/generated/eventos_sinteticos.csv`.

El tiempo registrado incluye tanto la escritura como la lectura de verificación del archivo.

## 8. Pruebas automatizadas

Se implementaron pruebas con pytest para comprobar:

- Generación de la cantidad solicitada.
- Encabezados e identificadores secuenciales.
- Reproducibilidad con la misma semilla.
- Diferencias cuando se utilizan semillas distintas.
- Distribución entre campus con cantidades impares.
- Coherencia entre campus, establecimiento y producto.
- Rechazo de cantidades y semillas inválidas.
- Detección de encabezados incorrectos y filas incompletas.
- Generación y verificación real de 100 000 registros.

Comandos de comprobación:

`python -m pytest tests/test_generador_sintetico.py -v`

`python -m pytest -v`

`python -m ruff check .`

`python -m pytest --cov=cafeterias_api --cov-report=term-missing`

**Resultados locales:**

- Pruebas aprobadas: 92.
- Ruff: All checks passed!.
- Cobertura: 98%.

Las capturas correspondientes se almacenan en `docs/python/evidencias_python/`.

## 9. Gestión de archivos y privacidad

Los datos son completamente sintéticos.

No contienen nombres de consumidores, correos electrónicos, teléfonos, contraseñas ni datos de pedidos reales.

El archivo de 100 000 registros se genera en `backend/generated/`, una carpeta excluida de Git mediante `.gitignore`.

Para reproducir los resultados, cualquier integrante del equipo puede ejecutar el script con los mismos argumentos.

Solo se versionan el generador, sus pruebas y la documentación. El CSV masivo no se incorpora al repositorio.

## 10. Limitaciones

Los eventos representan consultas ficticias al catálogo y no deben interpretarse como pedidos universitarios reales.

Los valores de duración no corresponden a tiempos medidos de FastAPI ni de PostgreSQL.

La distribución por campus es una regla del generador, no una demostración del funcionamiento de nodos distribuidos.

Tampoco se han medido tiempos de replicación, transacciones, recuperación de fallos ni rendimiento de consultas SQL.

La validación del CSV comprueba su estructura básica y los conteos por campus, pero no constituye una validación exhaustiva de todos los campos de cada evento.

## 11. Conclusión

Se implementó un mecanismo reproducible para generar y comprobar un volumen de 100 000 eventos sintéticos mediante Python.

La solución permite configurar la cantidad, la semilla y el destino del archivo, así como obtener métricas de ejecución y distribución por campus.

El desarrollo proporciona evidencia para el requisito PY-36 y prepara datos ficticios para futuras pruebas, sin confundir la simulación con la infraestructura real de bases de datos distribuidas.

**Referencias:** Issue #6; DEC-007 y DEC-008.