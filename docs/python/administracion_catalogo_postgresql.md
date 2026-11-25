
# Administración de productos y menús con PostgreSQL

**Proyecto:** Cafeterías Universitarias UAA
**Issue:** #64 — PY-17, PY-18 y PY-25
**Entrega:** Tercera — 27/11/2026
**Fecha de validación:** 25/11/2026
**Estado:** Integración funcional validada en entorno local.

## 1. Objetivo

Implementar operaciones administrativas para registrar y
editar productos, así como actualizar sus precios y
disponibilidad por establecimiento mediante FastAPI y
PostgreSQL.

La implementación reutiliza los servicios, repositorios,
modelos y esquemas existentes, con separación de
responsabilidades y validaciones de entrada.

## 2. Arquitectura

El flujo de una operación administrativa es:

Flutter o Swagger
→ FastAPI
→ Verificación del JWT
→ ServicioAdministracionCatalogo
→ RepositorioAdministracionPostgres
→ PostgreSQL

La autenticación se realiza con credenciales almacenadas
como hashes Argon2. El JWT identifica al usuario; los roles
y asignaciones se comprueban en PostgreSQL.

Se utilizan tres conexiones con privilegios diferenciados:

- cafeterias_api: lectura del catálogo.
- cafeterias_auth: consulta de credenciales.
- cafeterias_writer: escritura del catálogo y lectura
  limitada de los datos necesarios para autorizar.

Las credenciales se proporcionan mediante variables de
entorno y no se almacenan en Git.

## 3. Organización de datos

Las operaciones utilizan el esquema relacional existente.

- producto: UUID, categoría, nombre, descripción,
  ingredientes, alérgenos e imagen.
- menu: relación entre establecimiento y producto,
  precio NUMERIC(10,2), disponibilidad y fecha
  de actualización.
- usuario, usuario_rol y usuario_establecimiento:
  cuentas, roles y asignaciones.

Los precios se reciben mediante precio_centavos,
representado como un entero, y se convierten a Decimal
antes de almacenarse en PostgreSQL.

No se modificó la estructura de las 18 tablas existentes.

## 4. Endpoints administrativos

Prefijo: /api/v1

| Método | Ruta | Función |
|---|---|---|
| POST | /auth/login | Validar credenciales y emitir JWT |
| POST | /admin/productos | Registrar producto y asociarlo a menú |
| PUT | /admin/establecimientos/{id_establecimiento}/productos/{id_producto} | Reemplazar datos generales |
| PATCH | /admin/establecimientos/{id_establecimiento}/productos/{id_producto}/menu | Modificar precio/disponibilidad |

Las operaciones administrativas requieren un JWT válido.

### Registro de producto

POST /api/v1/admin/productos

Ejemplo de solicitud:

```json
{
  "id_establecimiento": "20000000-0000-4000-8000-000000000101",
  "id_categoria": "40000000-0000-4000-8000-000000000101",
  "nombre": "Tostadas DEMO Issue64",
  "descripcion": "Producto sintético",
  "ingredientes": ["Tortilla", "Frijoles", "Queso"],
  "alergenos": "Leche",
  "imagen_url": null,
  "precio_centavos": 3790,
  "disponible": true
}
```

Respuesta esperada: HTTP 201 y el UUID del producto.

### Edición de datos generales

PUT /api/v1/admin/establecimientos/{id_establecimiento}/productos/{id_producto}

Se envían id_categoria, nombre, descripcion,
ingredientes, alergenos e imagen_url.

Respuesta satisfactoria: HTTP 204, sin cuerpo.

La edición se rechaza cuando el producto está asociado
a otro establecimiento. Se utiliza HTTP 404 para indicar
que el producto no existe o no es editable en ese contexto.

### Edición de menú

PATCH /api/v1/admin/establecimientos/{id_establecimiento}/productos/{id_producto}/menu

Ejemplo:

```json
{
  "precio_centavos": 4500,
  "disponible": false
}
```

Respuesta satisfactoria: HTTP 204, sin cuerpo.

## 5. Respuestas HTTP

| Código | Significado |
|---|---|
| 200 | Inicio de sesión o consulta correcta |
| 201 | Producto creado |
| 204 | Modificación completada |
| 401 | Autenticación ausente o inválida |
| 403 | Usuario sin permisos |
| 404 | Producto inexistente o no editable |
| 409 | Conflicto de integridad |
| 422 | Datos inválidos o referencia inexistente |
| 503 | Conflicto transaccional temporal |

## 6. Validaciones y transacciones

Se validan los UUID, nombre, ingredientes,
disponibilidad y precios en centavos.

Las operaciones SQL utilizan parámetros de Psycopg.

El registro de producto inserta en producto y menu
dentro de una misma transacción.

El repositorio verifica permisos dentro de la
transacción de escritura y configura aislamiento
SERIALIZABLE.

Se comprobó un rollback real provocando una
referencia inexistente. No quedó un producto huérfano.

## 7. Pruebas de integración real

Entorno utilizado:

- Windows y PowerShell.
- Python 3.14.7.
- PostgreSQL 18.7.
- Base local cafeterias_uaa_dev.
- Datos exclusivamente sintéticos.

Se verificaron:

| Operación | Resultado |
|---|---|
| Inicio de sesión válido | HTTP 200 |
| Crear producto | HTTP 201 |
| Editar información general | HTTP 204 |
| Modificar precio y disponibilidad | HTTP 204 |
| Consultar producto actualizado | HTTP 200 |
| Crear sin autenticación | HTTP 401 |
| Crear sin permiso | HTTP 403 |
| Editar producto compartido | HTTP 404 |
| Editar tras retirar asociación compartida | HTTP 204 |

Se comprobó que la tabla menu conserva los precios
y la disponibilidad propios de cada establecimiento.

El establecimiento temporal utilizado para probar
productos compartidos fue eliminado al finalizar.

## 8. Pruebas automatizadas

Resultado local del 25/11/2026:

- pytest: 176 pruebas aprobadas.
- Cobertura: 97.54 %.
- Ruff: All checks passed.
- git diff --check: sin errores.

Se observó una advertencia de deprecación
Starlette/httpx que no impidió las pruebas.

La ejecución de Bandit, pip-audit y GitHub Actions
deberá registrarse al finalizar las verificaciones.

## 9. Evidencias

Las capturas se encuentran en:

docs/python/evidencias_python/

Incluyen autenticación, creación, edición,
actualización, lectura y rechazos de acceso.

No deben incluir contraseñas, tokens JWT completos
ni cadenas de conexión privadas.

## 10. Limitaciones y pendientes

La implementación se validó localmente contra
una sola instancia PostgreSQL.

Todavía no se ha demostrado:

- Integración completa con las pantallas Flutter.
- Despliegue público con HTTPS configurado.
- Limitación de intentos de inicio de sesión.
- Revocación inmediata de JWT ya emitidos.
- Corrección bajo todas las carreras concurrentes
  de revocación de roles y cambios de asignación.
- Recuperación automática ante conflictos SERIALIZABLE.
- Distribución y replicación real entre N0 y N1–N3.
- Recuperación de contraseñas y sesiones completas.

Las cuentas y productos utilizados son sintéticos.
No representan datos oficiales de cafeterías UAA.

## 11. Uso de IA

ChatGPT apoyó el diseño, implementación guiada,
corrección de errores, preparación de pruebas y
documentación.

Las pruebas de integración, revisión de resultados
y decisiones de incorporación se realizaron
manualmente por la responsable de Python.
