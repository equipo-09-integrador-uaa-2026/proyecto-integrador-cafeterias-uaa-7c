# Manejo de errores y validaciones — Backend Python

**Proyecto:** Cafeterías UAA
**Fecha:** 2026-11-16
**Responsable:** Valeria Bernal Salcedo
**Issue relacionado:** #4
**Rúbrica:** PY-04, PY-06, PY-07 y PY-08

## 1. Objetivo

Implementar mecanismos de validación, manejo de excepciones y pruebas automatizadas para mejorar la confiabilidad del backend Python.

Se utilizan excepciones personalizadas, validaciones en las clases del dominio, manejo controlado de errores HTTP y procesamiento de archivos JSON.

## 2. Excepciones personalizadas

El archivo `domain/excepciones.py` define una jerarquía de errores del negocio.

| Excepción | Propósito | Estado |
|---|---|---|
| `ErrorDominio` | Clase base para excepciones del negocio | Implementada |
| `ProductoNoEncontrado` | Indica que un producto no existe | Implementada y utilizada |
| `AlimentoNoDisponible` | Impide validar un producto agotado para un futuro pedido | Implementada y utilizada en el servicio |
| `CafeteriaCerrada` | Representa una cafetería que no admite pedidos | Definida, pendiente de integración |

La excepción `ErrorLecturaDatos` se define por separado en `etl/lectura_json.py`, ya que corresponde a problemas de lectura o importación de archivos.

## 3. Manejo de errores HTTP

El servicio `ServicioCatalogo` lanza `ProductoNoEncontrado` cuando no encuentra un producto utilizando los identificadores de campus, establecimiento y producto.

El router captura esa excepción y devuelve HTTP 404 con la siguiente respuesta:

`{"detail":"Producto no encontrado"}`

Esta separación permite mantener la lógica de negocio independiente de FastAPI.

Las validaciones de parámetros mediante FastAPI producen HTTP 422 cuando se reciben identificadores inválidos.

La validación de disponibilidad todavía es interna. No existen endpoints públicos para crear pedidos o modificar productos.

## 4. Validaciones monetarias

La clase `Alimento`, definida en `domain/models.py`, utiliza `Decimal` para representar precios.

Las validaciones implementadas comprueban que:

- El precio sea un objeto `Decimal`.
- El importe sea finito.
- El precio no sea negativo.
- El importe no contenga fracciones de centavo.
- La cantidad utilizada para calcular subtotales sea un entero positivo.

Se rechazan importes como `NaN`, `Infinity`, precios negativos y valores con precisión monetaria inválida.

El contrato REST continúa representando los precios mediante `precio_centavos`, de acuerdo con DEC-006.

## 5. Manejo de archivos JSON

El archivo `etl/lectura_json.py` implementa la función `cargar_registros_json()`.

Esta utiliza:

- `try`: intenta abrir y procesar el archivo JSON.
- `except`: captura errores de lectura, codificación y sintaxis JSON.
- `else`: valida que el contenido sea una lista de objetos.
- `finally`: registra la finalización del intento de lectura mediante logging.
- `with`: garantiza el cierre del archivo.

Los errores de importación se transforman en `ErrorLecturaDatos`.

La operación es interna y todavía no está expuesta mediante la API REST.

## 6. Pruebas automatizadas

Se utiliza pytest para comprobar las operaciones válidas e inválidas del sistema.

Entre los casos cubiertos se encuentran:

- Búsqueda de productos inexistentes.
- Verificación de disponibilidad.
- Validación de precios negativos, no finitos y con fracciones de centavo.
- Rechazo de cantidades incorrectas.
- Lectura de archivos JSON válidos.
- Detección de archivos inexistentes.
- Detección de JSON malformado.
- Validación de estructuras JSON incorrectas.
- Ejecución del bloque `finally` cuando ocurre una excepción.
- Respuesta HTTP 404 sin revelar detalles internos.

Comandos de verificación:

`python -m pytest -v`

`python -m ruff check .`

`python -m pytest --cov=cafeterias_api --cov-report=term-missing`

**Resultados locales:** 57 pruebas aceptadas, cobertura del 100% de pruebas

Las evidencias se almacenan en `docs/python/evidencias_python/`.

## 7. Limitaciones y trabajo pendiente

El manejo de disponibilidad todavía no está integrado en un flujo de pedidos.

`CafeteriaCerrada` permanece definida, pero no se utiliza para validar horarios, ya que aún no se han establecido las reglas definitivas de apertura y cierre.

La lectura JSON es una utilidad interna. En el siguiente issue se ampliará el manejo de archivos y procesamiento de datos.

El almacenamiento continúa siendo sintético y en memoria. La validación de transacciones y la integración con PostgreSQL están pendientes.

## 8. Conclusión

La implementación permite distinguir errores de dominio, errores de importación y errores HTTP.

También fortalece las validaciones del catálogo y proporciona pruebas automatizadas para comprobar su funcionamiento, manteniendo la separación de responsabilidades del backend.

**Referencias:** Issue #4; DEC-006, DEC-011 y DEC-012.