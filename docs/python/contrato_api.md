# Contrato de API REST — Cafeterías UAA

> **Nota al cierre (29/11/2026):** este contrato es una fotografía del Issue #3 y NO describe por sí solo la API actual. PostgreSQL, MongoDB, login JWT, perfil, pedidos, comentarios y foros ya tienen implementaciones documentadas. El contrato operativo se encuentra en [`integracion_flutter_local.md`](integracion_flutter_local.md) y el estado final en [`cierre_tercera_entrega.md`](cierre_tercera_entrega.md).


> **Actualización del 25/11/2026:** este documento conserva
> el contrato inicial del prototipo con datos en memoria
> (Issue #3). El backend actual también admite PostgreSQL,
> UUID para productos y establecimientos, autenticación JWT
> y operaciones administrativas protegidas.
>
> El contrato actualizado de administración está en
> [administracion_catalogo_postgresql.md](administracion_catalogo_postgresql.md).
> Para la lectura PostgreSQL, consultar
> [integracion_postgresql_catalogo.md](integracion_postgresql_catalogo.md).

**Versión:** 0.1.0
**Fecha:** 2026-11-16
**Responsable:** Valeria Bernal Salcedo
**Issue relacionado:** #3
**Estado:** Prototipo funcional con datos sintéticos. Contrato pendiente de validación con el equipo Flutter.

## 1. Descripción general

La API REST proporciona servicios de consulta del catálogo del proyecto Cafeterías UAA mediante FastAPI.

La aplicación Flutter podrá utilizar estos servicios para consultar campus, cafeterías, establecimientos y productos.

**URL base de desarrollo:** `http://127.0.0.1:8000`

**Prefijo de los endpoints del catálogo:** `/api/v1`

**Formato de intercambio:** JSON.

**Documentación interactiva:** `/docs`

**Especificación OpenAPI:** `/openapi.json`

Los datos actuales son completamente sintéticos y se almacenan temporalmente en repositorios en memoria. No se ha integrado PostgreSQL ni MongoDB.

## 2. Endpoints disponibles

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/health` | Verifica el estado del backend |
| GET | `/api/v1/campus` | Lista los campus |
| GET | `/api/v1/cafeterias` | Lista y filtra cafeterías |
| GET | `/api/v1/establecimientos` | Lista y filtra establecimientos |
| GET | `/api/v1/productos` | Lista y filtra productos |
| GET | `/api/v1/productos/{id_producto}` | Consulta un producto específico |

Todos estos endpoints son de consulta. No existen todavía operaciones públicas para crear pedidos, modificar productos ni cambiar disponibilidad.

## 3. Parámetros de consulta

| Endpoint | Parámetro | Obligatorio | Descripción |
|---|---|---|---|
| `/cafeterias` | `id_campus` | No | Filtra cafeterías por campus |
| `/establecimientos` | `id_campus` | No | Filtra establecimientos por campus |
| `/establecimientos` | `id_cafeteria` | No | Filtra establecimientos por cafetería |
| `/productos` | `id_campus` | No | Filtra productos por campus |
| `/productos` | `id_establecimiento` | No | Filtra productos por establecimiento |
| `/productos/{id_producto}` | `id_campus` | Sí | Identifica el campus del producto |
| `/productos/{id_producto}` | `id_establecimiento` | Sí | Identifica el establecimiento |

Los identificadores deben ser enteros positivos. Los parámetros no obligatorios pueden omitirse para obtener listas sin ese filtro.

Un producto individual se identifica mediante la combinación de `id_campus`, `id_establecimiento` e `id_producto`, ya que los identificadores locales pueden repetirse entre establecimientos.

## 4. Modelos de respuesta

### CampusRespuesta

| Campo | Tipo | Descripción |
|---|---|---|
| `id_campus` | int | Identificador del campus |
| `nombre` | string | Nombre del campus |

### CafeteriaRespuesta

| Campo | Tipo | Descripción |
|---|---|---|
| `id_cafeteria` | int | Identificador de la cafetería |
| `id_campus` | int | Campus al que pertenece |
| `nombre` | string | Nombre de la cafetería |

### EstablecimientoRespuesta

| Campo | Tipo | Descripción |
|---|---|---|
| `id_establecimiento` | int | Identificador del establecimiento |
| `id_cafeteria` | int | Cafetería a la que pertenece |
| `id_campus` | int | Campus al que pertenece |
| `nombre` | string | Nombre del establecimiento |

### ProductoRespuesta

| Campo | Tipo | Descripción |
|---|---|---|
| `id_producto` | int | Identificador local del producto |
| `id_establecimiento` | int | Establecimiento propietario |
| `id_campus` | int | Campus del establecimiento |
| `nombre` | string | Nombre del producto |
| `precio_centavos` | int | Precio expresado en centavos de MXN |
| `disponible` | boolean | Disponibilidad publicada |
| `ingredientes` | array[string] | Ingredientes asociados |

Ejemplo de un producto de demostración:

`{"id_producto":1,"id_establecimiento":10,"id_campus":1,"nombre":"Sandwich de prueba","precio_centavos":4500,"disponible":true,"ingredientes":[]}`

Para mostrar el precio en pesos mexicanos, Flutter divide `precio_centavos` entre 100.

## 5. Ejemplos de consulta

**Listar campus:**
`GET /api/v1/campus`

**Consultar cafeterías del campus 1:**
`GET /api/v1/cafeterias?id_campus=1`

**Consultar establecimientos de la cafetería 100:**
`GET /api/v1/establecimientos?id_cafeteria=100`

**Consultar productos del establecimiento 10:**
`GET /api/v1/productos?id_campus=1&id_establecimiento=10`

**Consultar el producto 1 del establecimiento 10:**
`GET /api/v1/productos/1?id_campus=1&id_establecimiento=10`

Los listados devuelven arreglos JSON. La consulta individual de producto devuelve un objeto JSON.

## 6. Códigos de respuesta HTTP

| Código | Significado | Comportamiento |
|---|---|---|
| 200 | OK | Consulta procesada correctamente |
| 404 | Not Found | El producto individual no existe para los identificadores indicados |
| 422 | Unprocessable Entity | Faltan parámetros obligatorios o algún identificador es inválido |

Las consultas de listas sin resultados devuelven `200` y el arreglo vacío `[]`.

Cuando no existe un producto individual, la respuesta es:

`{"detail":"Producto no encontrado"}`

En las respuestas `422`, FastAPI devuelve información de validación en el campo `detail`. Su contenido exacto puede variar según el parámetro inválido y las versiones instaladas.

## 7. Datos de demostración

El prototipo contiene dos campus, dos cafeterías, dos establecimientos y tres productos ficticios.

Los identificadores de campus 1 y 2, las cafeterías 100 y 200 y los establecimientos 10 y 20 son exclusivamente demostrativos.

No deben interpretarse como identificadores oficiales de la UAA.

El almacenamiento actual es en memoria. La API no demuestra todavía persistencia, replicación ni fragmentación física entre servidores.

## 8. Integración con Flutter

Flutter deberá consumir los endpoints HTTP y transformar las respuestas JSON en sus modelos de datos.

El equipo debe validar los nombres de los campos, tipos, filtros y representación de precios antes de considerar definitivo este contrato.

La dirección `127.0.0.1` es válida cuando el cliente y el servidor están en la misma computadora. Los emuladores y dispositivos físicos necesitan una dirección de acceso apropiada para su entorno.

La configuración de CORS para Flutter web, HTTPS, autenticación y permisos quedará pendiente de la etapa de integración y seguridad.

## 9. Limitaciones actuales


El dominio valida actualmente que los precios sean Decimal, finitos, no negativos y compatibles con centavos.

Continúan pendientes la validación integral de relaciones entre entidades, los límites de negocio definitivos y la integración transaccional con PostgreSQL.


## 10. Verificación y referencias

**Pruebas de referencia:** 36 casos de pytest aprobados localmente, según la ejecución reportada para el Issue #3. Se deben conservar las evidencias.

**Análisis de estilo:** Ruff, con resultados registrados en las evidencias del repositorio.

**Decisiones relacionadas:** DEC-001, DEC-005, DEC-006, DEC-008 y DEC-012.

**Issue relacionado:** #3.

La aceptación final del contrato requiere revisión del equipo responsable de Flutter y de la integración de datos.