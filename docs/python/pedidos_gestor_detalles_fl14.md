# Pedidos del gestor: nombre de cliente y comentario por producto

Issue #228. Estado: propuesta de cambio, pendiente de CI y validación real en PostgreSQL.

## Contrato

`GET /api/v1/admin/establecimientos/{id_establecimiento}/pedidos` conserva su estructura, autenticación, autorización, paginación y transiciones. Agrega `nombre_cliente` (cadena) a cada pedido y `comentario` (cadena o `null`) a cada elemento de `productos`.

Ejemplo sintético:

```json
[{"id_pedido":"70000000-0000-4000-8000-000000000101","nombre_cliente":"Ana Cliente","fecha_hora":"2026-12-03T12:00:00Z","estado":"PENDIENTE","total_centavos":7100,"productos":[{"id_producto":"50000000-0000-4000-8000-000000000101","nombre":"Molletes","cantidad":2,"comentario":"Sin cebolla"}],"transiciones_permitidas":["ACEPTADO","CANCELADO"]}]
```

No incluye `correo`, `password_hash`, ni `id_usuario` en la respuesta. El campo `comentario` debe renderizarse como texto, no HTML.

## Persistencia y permisos

Los campos proceden de `usuario.nombre` y `detalle_pedido.comentario`. La consulta de autorización se ejecuta antes del listado y en la misma transacción. SQL parametrizado, `Cache-Control: private, no-store`.

Para instalaciones nuevas se actualizaron `database/postgresql/seguridad/permisos_indicadores.sql` y `database/integracion_int04/postgresql/02_permisos_fragmentos.sql`. Para bases existentes el administrador debe revisar y ejecutar `database/postgresql/seguridad/ampliar_lectura_detalle_pedidos_gestor.sql` **en cada base autorizada**, sin usar N0 ni N1-R como destino. Se conceden únicamente las columnas `usuario.nombre`, `pedido.id_usuario`, `pedido.total` y `detalle_pedido.comentario`, sin conceder lectura de correo ni hash. El script no modifica los registros.

En modo distribuido, el nombre procede de la referencia del usuario sincronizada al fragmento al registrar el pedido y no de una consulta directa a N0; los cambios posteriores del nombre podrían no reflejarse inmediatamente.

## Validación pendiente

```powershell
cd backend
python -m ruff check .
python -m pytest tests/test_repositorio_pedidos_gestor.py tests/test_servicio_pedidos_gestor.py tests/test_api_pedidos_gestor.py -q
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
```

Comprobar en PostgreSQL real con un gestor autorizado y uno ajeno: nombre visible, comentario de producto presente y ausente, HTTP 403 al acceso cruzado y ausencia de correo en JSON. Reconstruir Docker antes de la verificación de la app. Registrar luego resultados de GitHub Actions y bitácora IA. No considerar esta implementación probada hasta observar los resultados.

**Asistencia de IA:** ChatGPT apoyó revisión del contrato, consultas, permisos mínimos, esquema y pruebas; la aprobación de código y aplicación de SQL corresponden al equipo.
