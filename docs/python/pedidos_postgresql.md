# PY-23 — Registro, consulta y administración de pedidos con FastAPI y PostgreSQL

**Proyecto:** Cafeterías UAA
**Materia:** Programación en Python
**Issue:** #76 (PY-23; pedidos PR #91, comentarios PR #94 y foros PR #101)
**Rama:** `feature/python-pedidos-postgresql`
**Entorno verificado:** Python 3.14.7, FastAPI y PostgreSQL 18.7
**Fecha de pruebas:** 27/11/2026

## 1. Objetivo

Implementar un módulo REST para registrar pedidos de usuarios autenticados, consultar pedidos propios y administrar cambios de estado mediante autorización por roles. El módulo usa transacciones PostgreSQL y reutiliza el trigger de cálculo automático de totales desarrollado en Ingeniería de Datos.

## 2. Arquitectura

- `domain/pedidos.py`: modelos de dominio y transiciones permitidas.
- `domain/excepciones.py`: excepciones de negocio.
- `schemas/pedidos.py`: contratos de entrada y salida Pydantic.
- `services/pedidos.py`: servicio de registro y consulta.
- `services/estados_pedido.py`: servicio de cambios de estado.
- `repositories/pedidos.py`: acceso PostgreSQL transaccional para registro y consultas privadas.
- `repositories/estados_pedido.py`: cambio transaccional y autorizado de estados.
- `routers/pedidos.py`: endpoints del consumidor.
- `routers/administracion.py`: endpoint administrativo para actualizar estados.
- `dependencies.py`: construcción de servicios y lectura de variables de conexión.

La solución reutiliza la autenticación JWT, las consultas de roles y la arquitectura existentes en el backend.

## 3. Endpoints implementados

| Método | Ruta | Descripción | Autorización |
|---|---|---|---|
| POST | `/api/v1/pedidos` | Registrar pedido | JWT válido |
| GET | `/api/v1/pedidos/mios` | Listar hasta 100 pedidos recientes del usuario | JWT válido |
| GET | `/api/v1/pedidos/{id_pedido}` | Consultar detalle e historial | Propietario autenticado |
| PATCH | `/api/v1/admin/pedidos/{id_pedido}/estado` | Actualizar el estado y registrar historial | Gestor asignado al establecimiento o administrador general |

### 3.1. Registro de pedido

Ejemplo de solicitud:

```json
{
  "id_establecimiento": "20000000-0000-4000-8000-000000000101",
  "productos": [
    {
      "id_producto": "50000000-0000-4000-8000-000000000101",
      "cantidad": 2,
      "comentario": "Sin cebolla y sin salsa"
    }
  ],
  "metodo_pago": "EFECTIVO"
}
```

El usuario se identifica por el JWT y el campus se obtiene de la base. Se valida que el establecimiento exista y esté activo, que los productos correspondan a su menú y que estén disponibles. Los precios se obtienen del menú PostgreSQL, nunca de campos suministrados por Flutter.

Ejemplo de respuesta HTTP 201:

```json
{
  "id_pedido": "70000000-0000-4000-8000-000000000101",
  "estado": "PENDIENTE",
  "total_centavos": 7100
}
```

El UUID de esta respuesta es ilustrativo; PostgreSQL genera el identificador real.

La solicitud admite únicamente los métodos de pago simulados `EFECTIVO` y `TARJETA_SIMULADA`. No se procesa un cargo real. El campo `comentario` es opcional por línea de producto, admite hasta 500 caracteres, recorta espacios extremos y almacena un comentario vacío como `NULL` (PR #94).

### 3.2. Consultas privadas

`GET /api/v1/pedidos/mios` devuelve los 100 pedidos más recientes del usuario autenticado, ordenados por fecha y UUID; actualmente no hay paginación.

`GET /api/v1/pedidos/{id_pedido}` devuelve el objeto `pedido`, las líneas de `productos` y el `historial` de estados, incluyendo cantidades, precios unitarios y subtotales expresados en centavos.

El repositorio verifica la propiedad del pedido con el UUID extraído del JWT **antes de consultar productos e historial**. Si el pedido no existe o pertenece a otra cuenta, la API devuelve HTTP 404.

### 3.3. Cambios de estado

Flujo permitido:

`PENDIENTE → ACEPTADO → EN_PREPARACION → LISTO_PARA_RECOGER → ENTREGADO`

También se admite `LISTO_PARA_RECOGER → NO_RECOGIDO` y cancelar desde `PENDIENTE`, `ACEPTADO` o `EN_PREPARACION`. Los estados finales no permiten nuevas transiciones.

Ejemplo de solicitud administrativa:

```json
{
  "estado": "ACEPTADO"
}
```

El gestor autorizado puede cambiar el estado del pedido correspondiente a su establecimiento. La API registra cada transición en `historial_pedido` dentro de la misma transacción en que cambia `pedido.estado`. Las transiciones inválidas devuelven HTTP 409 y las solicitudes no autenticadas HTTP 401.

## 4. Seguridad y permisos PostgreSQL

| Variable de entorno | Rol | Propósito |
|---|---|---|
| `DATABASE_URL_AUTH` | `cafeterias_auth` | Validar credenciales de login |
| `DATABASE_URL_PEDIDOS` | `cafeterias_pedidos` | Registrar pedidos y consultar pedidos propios |
| `DATABASE_URL_WRITE` | `cafeterias_writer` | Autorizar y actualizar estados de pedidos |
| `CAFETERIAS_JWT_SECRET` | Secreto de entorno | Firmar y validar JWT |

Los permisos de desarrollo se reproducen con:

- `database/postgresql/seguridad/permisos_pedidos.sql`
- `database/postgresql/seguridad/permisos_estados_pedido.sql`

Los scripts no contienen contraseñas ni reemplazan la instalación de tablas, funciones, procedimientos y triggers. Se ejecutan en la base de desarrollo con un administrador autorizado.

Se comprobó que `cafeterias_pedidos` puede insertar encabezados, detalles e historial y actualizar la columna `total`, **pero no actualizar `estado` ni consultar `usuario`**. Los cambios de estado usan otro rol: `cafeterias_writer`, con comprobación de roles y asignación de establecimientos en la propia transacción.

Las consultas SQL usan parámetros Psycopg. El servidor obtiene el UUID del usuario de un JWT validado, no de un identificador arbitrario enviado por el cliente. Los errores de autorización y de negocio se devuelven mediante respuestas HTTP controladas, sin exponer las consultas SQL.

## 5. Integridad y transacciones

- Se comprueba el establecimiento activo, los productos del menú y su disponibilidad.
- Se permiten cantidades enteras de 1 a 20 por producto; se rechazan productos duplicados y carritos vacíos.
- No se aceptan campos adicionales como precios, total o `id_usuario`.
- El registro de `pedido`, `detalle_pedido` e `historial_pedido` se efectúa en una transacción PostgreSQL con aislamiento `SERIALIZABLE`.
- El trigger `trg_actualizar_total_pedido` reutiliza el procedimiento `actualizar_total_pedido` y la función `calcular_total_pedido` de Ingeniería de Datos; la API consulta el total calculado.
- Los cambios de estado son atómicos: se modifica `pedido.estado` y se inserta el movimiento histórico dentro de la misma transacción.
- Las pruebas de rollback automatizadas utilizan conexiones simuladas; la prueba real con la cuenta restringida comprobó el trigger y un `ROLLBACK` explícito sobre un pedido sintético.

## 6. Validaciones, resultados y auditorías

**Ejecución local del primer incremento de pedidos (PR #91), confirmada el 27/11/2026:**

| Verificación | Resultado |
|---|---|
| `python -m ruff check .` | `All checks passed!` |
| `python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60` | **252 pruebas aprobadas**, 1 advertencia, **94.50 %** de cobertura |
| `python -m bandit -r src/cafeterias_api -ll -ii` | Sin hallazgos reportables con severidad media/alta; métricas: 4 de severidad baja, 0 media y 0 alta |
| `python -m pip_audit --local` | `No known vulnerabilities found` entre los paquetes auditables; el paquete local `cafeterias-uaa-api (0.1.0)` fue omitido por no encontrarse en PyPI |

La advertencia única de pytest es `StarletteDeprecationWarning` sobre el uso de `httpx` con `starlette.testclient`; no provocó fallos.

**Pruebas manuales mediante Swagger y PostgreSQL:**

- `POST /api/v1/pedidos`: HTTP 201 con pedido ficticio registrado.
- `GET /api/v1/pedidos/mios`: HTTP 200.
- `GET /api/v1/pedidos/{id_pedido}` con propietario: HTTP 200.
- Consulta de un pedido ajeno: HTTP 404.
- `PATCH /api/v1/admin/pedidos/{id_pedido}/estado` con gestor autorizado: HTTP 200.
- Se registró captura de consulta SQL del historial y estado actual para contraste con la respuesta HTTP.

Estas verificaciones corresponden al incremento de pedidos; la suite global posterior a pedidos, comentarios, perfil y foros alcanzó **310 pruebas y 93.83 % de cobertura**, según las ejecuciones locales compartidas. No se ha probado aún desde Flutter el flujo completo del carrito y los pedidos.

## 7. Integración con Flutter

Flutter debe enviar UUID de establecimiento y productos, cantidades y método de pago. No debe enviar usuario, precios ni total. El importe se presenta en centavos enteros en las respuestas de la API.

Para llamadas autenticadas se utiliza `Authorization: Bearer <token>`, obtenido mediante `POST /api/v1/auth/login`. Los JWT caducan a los 30 minutos.

URL local: `http://127.0.0.1:8000`, cuando Flutter y FastAPI se ejecutan en la misma computadora. En Flutter web debe permitirse el origen `http://localhost:8080` mediante `CAFETERIAS_CORS_ORIGINS`.

La guía de configuración general y cuentas locales está en [`integracion_flutter_local.md`](integracion_flutter_local.md).

## 8. Limitaciones y trabajo pendiente

- No se procesan pagos electrónicos reales ni existe registro público de usuarios.
- Los listados de pedidos se limitan a 100 registros sin paginación.
- No se implementó idempotencia para reintentos, ni una transición automática a `NO_RECOGIDO`.
- **Comentarios por producto: implementados y probados** en PostgreSQL y Swagger (PR #94). Son opcionales por línea y no por cada unidad.
- **Foros generales y por establecimiento: implementados y probados** en Python y PostgreSQL (PR #101), con permisos según rol.
- La integración de extremo a extremo del carrito, pedidos, estados y foros desde Flutter debe probarse conjuntamente; no se declara concluida por disponer de los endpoints.
- Las transacciones se verificaron con una sola base de desarrollo: el enrutamiento automático a nodos distribuidos no está integrado.

## 9. Evidencias

Capturas guardadas en `docs/python/evidencias_python/pedidos/`:

| Archivo | Evidencia |
|---|---|
| `py23_swagger_crear_pedido.png` | `POST /api/v1/pedidos` — HTTP 201 |
| `py23_pedidos_propios.png` | `GET /api/v1/pedidos/mios` — HTTP 200 |
| `py23_detalle_historial.png` | Consulta de pedido propio y su historial |
| `py23_pedido_ajeno_404.png` | Rechazo de consulta de pedido ajeno — HTTP 404 |
| `py23_gestor_estado_200.png` | Cambio administrativo autorizado — HTTP 200 |
| `py23_historial_postgresql.png` | Consulta SQL del historial y estado actual |

**Evidencias posteriores del PR #94:** `docs/python/evidencias_python/py23_comentario_postgresql.png` (persistencia) y `docs/python/py23_comentario_swagger.png` (respuesta de API). Se conservan sus rutas reales en GitHub.

Las evidencias se conservarán sin exponer contraseñas, JWT ni cadenas de conexión. En la evidencia SQL debe verificarse que el UUID consultado sea el mismo pedido cuyo estado se modificó en Swagger.

**Uso de IA:** ChatGPT apoyó el diseño, la implementación guiada, la preparación de pruebas y la documentación. La responsable ejecutó y verificó las pruebas en su entorno local.
