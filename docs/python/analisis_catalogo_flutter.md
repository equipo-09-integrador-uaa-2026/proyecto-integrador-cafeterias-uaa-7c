# Integración del análisis del catálogo: FastAPI, Matplotlib y Flutter

**Estado:** incremento en rama `feature/integracion-analisis-catalogo-flutter`; pendiente de validación local, revisión y fusión.

## Objetivo y origen de los datos

La API obtiene campus, establecimientos activos y entradas de menú vigentes de la PostgreSQL usada por FastAPI, mediante repositorios de solo lectura. Usa pandas para agrupar resultados y Matplotlib para generar tres PNG: `establecimientos_por_campus`, `disponibilidad_menu_por_campus` y `precio_promedio_por_campus`. No simula ventas ni modifica pedidos. Algunos registros de catálogo pueden ser de demostración y se identifican como tales en la documentación.

## Endpoint protegido

`GET /api/v1/admin/analisis-catalogo`

- **Autenticación:** JWT `Authorization: Bearer ...`.
- **Autorización:** consulta `usuario_rol` en PostgreSQL y exige `id_rol = 3` (`ADMIN_GENERAL`). No basta con ocultar la opción en Flutter.
- **Datos:** JSON con `total_campus`, `total_establecimientos_activos`, `total_productos_menu` y `graficas` (tres cadenas PNG codificadas en base64).
- **Seguridad:** `Cache-Control: private, no-store`, HTTP 401 sin token, 403 sin rol y 503 cuando PostgreSQL no está disponible. No publicar JWT, credenciales ni resultados privados en Git.
- **Ejecución:** genera los PNG en un directorio temporal; no guarda archivos permanentes en la raíz de Docker y no modifica los volúmenes.
- **Actualización:** cada solicitud vuelve a consultar PostgreSQL y recrea las imágenes; el botón *Actualizar análisis* de Flutter solicita datos nuevos.

La API exige `CATALOGO_DATA_SOURCE=postgres`, `DATABASE_URL` y `DATABASE_URL_INDICADORES` ya configuradas; la cuenta de indicadores necesita únicamente los permisos SQL de lectura existentes sobre `usuario_rol`. No deben ampliarse permisos ni crear otra base de datos.

## Integración de Flutter

- **Panel del responsable → Indicadores:** se mantienen las dos gráficas originales, alimentadas con pedidos reales mediante `GET /api/v1/admin/establecimientos/{id}/indicadores`.
- **Panel de administración general → Análisis del catálogo:** nueva pantalla que muestra tres `Image.memory`, decodifica los PNG recibidos y permite actualizarlos.
- **Modo demo:** no se inventan métricas de catálogo; se muestra un mensaje que explica que hace falta el entorno API/PostgreSQL.

## Verificación previa a fusionar

Desde `backend`: `python -m ruff check .`, pruebas específicas y `python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60`.

Desde `app_flutter`: `flutter analyze` y `flutter test`.

Para la prueba real, reconstruir Docker con Compose TLS y abrir Flutter conectado a `http://127.0.0.1:8001` en Chrome. Iniciar sesión con **una cuenta administradora general real del entorno de prueba**, entrar a *Administración general → Análisis del catálogo* y comprobar tres imágenes. Después comprobar que una cuenta gestora sin ese rol obtiene 403 y que el botón de actualización vuelve a consultar el catálogo.

**Limitaciones:** la API opera sobre PostgreSQL local configurada, no acredita de manera automática consultas distribuidas. En Android físico, `127.0.0.1` apunta al teléfono; la configuración de red de prueba debe ajustarse de manera segura si se realiza la demo en ese dispositivo.