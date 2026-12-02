# Subida y consulta de imágenes de productos — FastAPI y PostgreSQL

**Proyecto:** Cafeterías Universitarias UAA
**Issue Python:** #138 — Subir imagen de producto desde galería a FastAPI
**Integración Flutter:** #135 (FL-24 y FL-25)
**Rama de desarrollo:** `feature/python-upload-imagen-producto`
**Fecha:** 01/12/2026 (pruebas locales; registros HTTP también fechados en UTC el 02/12/2026)
**Alcance:** prototipo local con datos sintéticos, no despliegue institucional.

## 1. Objetivo

Permitir que una persona con permisos administrativos sobre un establecimiento suba una imagen de un producto mediante `multipart/form-data`. La API valida el archivo, lo transforma a WebP, lo almacena localmente y actualiza únicamente `producto.imagen_url` en PostgreSQL. El catálogo público puede mostrarla mediante una URL de lectura.

## 2. Arquitectura y archivos

El flujo es: Flutter o Swagger → JWT de FastAPI → servicio de administración → validación de imagen con Pillow → almacenamiento en disco → repositorio PostgreSQL (autorización y actualización transaccional) → URL relativa devuelta al cliente.

Archivos del incremento:

- `backend/src/cafeterias_api/services/imagenes.py`: validación de contenido, dimensiones, transformación WebP, almacenamiento con nombres generados por servidor y limpieza del archivo nuevo.
- `backend/src/cafeterias_api/services/administracion.py`: coordinación del permiso, almacenamiento y actualización, con limpieza compensatoria ante error.
- `backend/src/cafeterias_api/repositories/administracion.py`: actualización SQL de `imagen_url` y autorización en la transacción.
- `backend/src/cafeterias_api/routers/imagenes.py`: POST autenticado y GET público.
- `backend/src/cafeterias_api/schemas/imagenes.py`: respuesta JSON.
- `backend/src/cafeterias_api/main.py`: registro del router.
- `backend/src/cafeterias_api/security/auditoria.py` y `security/manejadores_auditoria.py`: auditoría de la operación y errores.
- `backend/pyproject.toml`: dependencias `python-multipart` y Pillow.
- `.gitignore`: excluir `backend/uploads/`.
- `backend/tests/test_servicio_imagenes.py`, `test_imagen_producto_servicio.py` y `test_api_imagenes.py`: pruebas automatizadas.

## 3. Contrato HTTP para Flutter

### Subir una imagen

`POST /api/v1/admin/establecimientos/{id_establecimiento}/productos/{id_producto}/imagen`

- Encabezado: `Authorization: Bearer <JWT>`.
- Cuerpo: `multipart/form-data`, archivo binario en el campo **`imagen`**.
- Formatos aceptados: JPEG (`image/jpeg`), PNG (`image/png`) y WebP (`image/webp`); se comprueba el contenido real.
- Límite de archivo: **2 MiB (2 097 152 bytes)**. Además, dimensiones máximas de 4096 píxeles por lado y 12 millones de píxeles en total; no se admiten animaciones.
- Éxito: **HTTP 200**, JSON como:

```json
{
  "imagen_url": "/media/productos/<nombre-seguro-generado>.webp"
}
```

El nombre es generado por el servidor, no deriva del nombre original. La respuesta utiliza **ruta relativa a la raíz de la API**, por lo que Flutter debe resolverla con el origen real de FastAPI. Por ejemplo, si la API corre en `http://127.0.0.1:8000`, la URL completa será `http://127.0.0.1:8000` + `imagen_url`. No debe resolverse contra el origen de Flutter (`:8080`).

### Leer una imagen

`GET /media/productos/{nombre}`

La lectura es pública porque se trata de imágenes del catálogo, y devuelve `image/webp`. Solo se sirven nombres con el patrón generado por la aplicación. La ruta no requiere JWT.

### Errores relevantes

| HTTP | Motivo |
|---|---|
| 401 | JWT ausente o inválido |
| 403 | Usuario sin autorización en el establecimiento |
| 404 | Producto inexistente, ajeno o compartido; imagen pública inexistente |
| 413 | Archivo excede el límite |
| 415 | Tipo o contenido de imagen no admitido |
| 422 | Campo faltante, UUID inválido o dimensiones/animación no permitidas |
| 503 | Fallo transitorio de base de datos o transacción |

## 4. Reglas de seguridad y almacenamiento

- Se reutiliza `DATABASE_URL_WRITE` con el usuario técnico `cafeterias_writer`, sin exponerlo a Flutter.
- Se valida el JWT y la pertenencia administrativa al establecimiento. El repositorio vuelve a comprobar permisos dentro de la misma transacción en PostgreSQL.
- El producto debe estar asociado al establecimiento solicitado mediante `menu`; como `imagen_url` pertenece a `producto`, se impide reemplazarla si el producto está compartido con otros establecimientos.
- Se comprueba el formato real mediante Pillow, se limita el tamaño, dimensiones y número de fotogramas, y se vuelve a codificar en WebP sin conservar los metadatos originales.
- Los nombres de archivos son UUID generados por el servidor; no se aceptan rutas suministradas por el cliente.
- Por defecto los archivos se guardan en `backend/uploads/productos/`, excluida de Git; la ruta se puede configurar mediante `CAFETERIAS_UPLOAD_DIR`.
- Si falla la escritura SQL, el servicio intenta eliminar el archivo nuevo. La imagen anterior no se elimina automáticamente.
- Disco y PostgreSQL **no comparten una transacción**: un error excepcional durante la limpieza puede dejar archivos huérfanos. Una futura tarea puede reconciliar archivos con URLs referenciadas en la BD.
- CORS autoriza exclusivamente los orígenes configurados mediante `CAFETERIAS_CORS_ORIGINS` (por ejemplo `http://localhost:8080`). CORS no sustituye HTTPS.
- El almacenamiento local no está compartido entre equipos/nodos y requiere respaldos y volúmenes persistentes para despliegue real. El tamaño total del HTTP multipart debe limitarse además en un servidor/proxy si se abre a Internet.

## 5. Configuración local

Desde `backend`:

```powershell
python -m pip install -e ".[dev]"
$env:CATALOGO_DATA_SOURCE = "postgres"
$env:CAFETERIAS_CORS_ORIGINS = "http://localhost:8080,http://127.0.0.1:8080"
python -m uvicorn cafeterias_api.main:app --reload --host 127.0.0.1 --port 8000
```

Las variables privadas `DATABASE_URL_AUTH`, `DATABASE_URL_WRITE`, `DATABASE_URL` y `CAFETERIAS_JWT_SECRET` se configuran por separado en la **misma terminal** sin versionar sus valores. No ejecutar `crear_bd.sql` sobre una base existente; no se necesita migración, pues la columna `imagen_url` ya existe.

## 6. Pruebas y evidencias

**Resultados automatizados efectivamente reportados:**

- `python -m ruff check .`: **All checks passed!**
- `python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60`: **459 passed, 1 warning**; **93.41 % de cobertura**, frente al mínimo de 60 %.
- La advertencia se refiere a la deprecación `httpx` / `starlette.testclient` y no interrumpe pytest.
- Casos de imagen: **12** pruebas del servicio de almacenamiento, **9** del servicio/repositorio y **16** pruebas HTTP; hay verificaciones automáticas de formatos, lectura GET, CORS, permisos, limitaciones y errores.

**Integración real confirmada en las salidas compartidas:**

- Subida multipart en Swagger con JPEG: **HTTP 200** y `imagen_url` relativa bajo `/media/productos/`.
- Descarga GET con encabezado `Origin: http://localhost:8080`: **HTTP 200**, `Content-Type: image/webp`, `Access-Control-Allow-Origin: http://localhost:8080`.

**Requieren capturas o consulta local antes de afirmar comprobación manual:** persistencia de `imagen_url` en PostgreSQL, la imagen visible en navegador y los rechazos 401, 403, 404, 413, 415 y 422 con datos reales. Las pruebas automatizadas no sustituyen todas las pruebas de integración.

**Por incorporar tras su ejecución:** resultados de Bandit, pip-audit y GitHub Actions del PR. No declarar estas verificaciones aprobadas antes de observarlas.

Evidencias: `docs/python/evidencias_python/imagenes_producto/`. Conservar únicamente imágenes sintéticas o autorizadas y capturas sin JWT, contraseñas, cadenas de conexión ni datos personales reales.

## 7. Integración Flutter y restricciones

Flutter puede escoger una imagen desde la galería/cámara/selector de archivos según plataforma y enviarla como archivo multipart bajo el nombre **`imagen`**. Tras obtener 200, debe actualizar el estado de producto con la URL devuelta. Si después ejecuta el PUT general de edición del producto, no debe enviar `imagen_url: null`, pues sobrescribiría la nueva URL: conviene guardar primero los datos y luego subir la imagen.

El Issue de Flutter #135 documenta vista previa y manejo de permisos del dispositivo; la existencia de la API no demuestra todavía integración extremo a extremo desde Flutter. Android y equipos remotos necesitan usar una dirección del backend accesible desde el dispositivo, no `127.0.0.1` salvo que ambos procesos estén en el mismo equipo.

## 8. Trazabilidad y uso de IA

- Python: Issue #138; rama `feature/python-upload-imagen-producto`; PR por incorporar cuando se cree.
- Flutter: Issue #135 (FL-24/FL-25).
- ChatGPT apoyó la revisión de arquitectura, diseño de validación de imágenes, generación de código, pruebas y documentación. La responsable ejecutó las pruebas locales y validará los resultados finales antes de hacer el PR.

### Corrección de vulnerabilidades detectadas en Pillow

Durante la revisión de seguridad del Issue #138, Bandit no identificó hallazgos de severidad media ni alta. Se registraron cuatro hallazgos de severidad baja, excluidos por los filtros utilizados.

La primera ejecución de `pip-audit` identificó 42 avisos de vulnerabilidad asociados a `Pillow 12.3.0`, utilizada para validar y procesar imágenes de productos.

Para corregir esta situación, se actualizó el rango permitido en `backend/pyproject.toml` a `Pillow>=13.0.0,<14`, siguiendo la versión correctiva indicada por la auditoría.

Después de actualizar la dependencia se repitieron las verificaciones de seguridad y las pruebas automatizadas.

**Resultados posteriores a la corrección:** registrar aquí la versión instalada, la salida final de `pip-audit`, Ruff, pytest y cobertura.

La revisión corresponde al entorno local del proyecto y no sustituye una auditoría de seguridad de producción.