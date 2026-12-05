# Pedidos del gestor: nombre del cliente y comentarios — Issue #228

## Contrato ampliado

Ruta existente: `GET /api/v1/admin/establecimientos/{id_establecimiento}/pedidos`.

Campos **nuevos**:

- `nombre_cliente`: string en cada pedido. Proviene de `usuario.nombre`.
- `productos[].comentario`: string o `null` si la persona no agregó instrucciones. Proviene de `detalle_pedido.comentario`.

Se conservan `id_pedido`, `fecha_hora`, `estado`, `total_centavos`, `productos[].id_producto`, `productos[].nombre`, `productos[].cantidad` y `transiciones_permitidas`.

**Ejemplo sintético**:

```json
[
  {
    "id_pedido": "70000000-0000-4000-8000-000000000101",
    "nombre_cliente": "Ana Cliente",
    "fecha_hora": "2026-12-04T12:00:00Z",
    "estado": "PENDIENTE",
    "total_centavos": 7100,
    "productos": [
      {
        "id_producto": "50000000-0000-4000-8000-000000000101",
        "nombre": "Molletes",
        "cantidad": 2,
        "comentario": "Sin cebolla"
      }
    ],
    "transiciones_permitidas": ["ACEPTADO", "CANCELADO"]
  }
]
```

## Seguridad

La API mantiene JWT, permiso por establecimiento evaluado antes de consultar pedidos, parámetros SQL y `Cache-Control: private, no-store`. No incluye correo, teléfono, identificador de cliente ni hash de contraseña. El permiso SQL para `cafeterias_indicadores` se amplía únicamente a las columnas necesarias: nombre del usuario, id de usuario del pedido, total y comentario del detalle, sin conceder acceso al correo o al hash. En modo distribuido se mantiene la sincronización de la referencia de usuario y la autorización de cada establecimiento.

## Migración SQL sin modificar datos

Los scripts de referencia quedan en:

- `database/postgresql/seguridad/permisos_indicadores.sql`: instalación local.
- `database/integracion_int04/postgresql/02_permisos_fragmentos.sql`: fragmentos.
- `database/postgresql/seguridad/ampliar_lectura_detalle_pedidos_gestor.sql`: migración aditiva para instalaciones existentes.

Aplicar la migración **solo en bases autorizadas**, con revisión del responsable de datos y sin modificar N1-R. Desde `backend/`, si está configurada una sesión administrativa local de psql:

```powershell
psql -X -v ON_ERROR_STOP=1 -d cafeterias_uaa_dev -f ../database/postgresql/seguridad/ampliar_lectura_detalle_pedidos_gestor.sql
```

No ejecutar sobre bases ajenas ni sustituir contraseñas. Reconstruir la API con el código ya integrado después de aplicar los permisos y verificar un pedido con comentario, otro sin comentario, un gestor autorizado (200), sin JWT (401) y sin permiso (403).

## Pruebas

Desde `backend/`:

```powershell
python -m ruff check .
python -m pytest tests/test_repositorio_pedidos_gestor.py tests/test_servicio_pedidos_gestor.py tests/test_api_pedidos_gestor.py -q
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
```

Registrar resultados reales únicamente después de ejecutarlos. Los tests de contrato comprueban los campos nuevos, comentarios nulos y ausencia de correo en la respuesta. El flujo Flutter deberá incorporar los campos en su modelo y pantalla; esta rama modifica únicamente el backend.

## Coordinación

Para Flutter: leer `pedido.nombre_cliente` y `pedido.productos[i].comentario` y mostrar el comentario solo si no es `null` ni vacío. No hay nueva ruta y los pagos acordados siguen siendo **en efectivo**.

El trabajo de Seguridad queda pausado; al concluir este Issue se retoma la revisión de SEG-32, HTTPS/TLS, SSH y túnel SSH.

**IA:** asistencia de ChatGPT para revisión de código, contratos, privilegios y pruebas; fusión y comprobación real bajo control del equipo.
