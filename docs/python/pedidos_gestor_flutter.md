# Consulta administrativa de pedidos para Flutter

**Materia:** Programación Python / Integración móvil
**Dependencias previas:** `DATABASE_URL_INDICADORES`, autenticación JWT, consulta de permisos de administrador y transiciones de estado en dominio.

## Objetivo

Permitir a un `ADMIN_ESTABLECIMIENTO` asignado o `ADMIN_GENERAL` consultar los pedidos de un establecimiento activo sin exponer los pedidos de otros establecimientos ni necesitar permisos SQL de escritura.

**Ruta:** `GET /api/v1/admin/establecimientos/{id_establecimiento}/pedidos`.

Autenticación: cabecera `Authorization: Bearer <JWT>`. Query opcional: `limite=50` (1–100) y `desplazamiento=0` (>=0). Se devuelve una **lista**; puede ser `[]`.

## Contrato de ejemplo (datos ficticios)

```json
[
  {
    "id_pedido": "70000000-0000-4000-8000-000000000101",
    "fecha_hora": "2026-12-03T12:00:00+00:00",
    "estado": "PENDIENTE",
    "total_centavos": 7100,
    "productos": [
      {
        "id_producto": "50000000-0000-4000-8000-000000000101",
        "nombre": "Molletes DEMO",
        "cantidad": 2
      }
    ],
    "transiciones_permitidas": ["ACEPTADO", "CANCELADO"]
  }
]
```

La fecha es ISO 8601 y puede contener una zona horaria distinta de la local; Flutter la convierte si necesita mostrar hora de México. El total ya está expresado en **centavos** igual que otras rutas de pedidos. Los productos muestran el nombre **actual** del catálogo, no un nombre histórico congelado.

Los resultados se ordenan por `fecha_hora DESC, id_pedido DESC` (más recientes primero), con hasta 50 por defecto. Para la siguiente página, por ejemplo, usar `?limite=50&desplazamiento=50`.

## Transiciones de estado verificadas en el dominio

| Estado actual | `transiciones_permitidas` |
|---|---|
| `PENDIENTE` | `ACEPTADO`, `CANCELADO` |
| `ACEPTADO` | `EN_PREPARACION`, `CANCELADO` |
| `EN_PREPARACION` | `LISTO_PARA_RECOGER`, `CANCELADO` |
| `LISTO_PARA_RECOGER` | `ENTREGADO`, `NO_RECOGIDO` |
| `ENTREGADO` | Vacío |
| `CANCELADO` | Vacío |
| `NO_RECOGIDO` | Vacío |

**Cambio real de estado:** `PATCH /api/v1/admin/pedidos/{id_pedido}/estado`, cuerpo `{"estado":"ACEPTADO"}`. La API verifica la transición y permisos otra vez al ejecutar el PATCH, de modo que los botones solo son sugerencias del estado capturado al leer el listado. HTTP 409 si el estado cambió o la transición está prohibida.

## Seguridad y aislamiento

- JWT ausente/inválido: 401.
- Actor que no administra el establecimiento activo: 403.
- Parámetros inválidos: 422.
- Conexión SQL/privilegios insuficientes: 503.
- Se verifica autorización mediante `CONSULTA_PERMISO_ADMINISTRAR` **antes de consultar pedidos**.
- Consulta de detalles en una única consulta adicional usando exclusivamente los IDs de pedidos ya filtrados; evita N+1 y mezcla de otros establecimientos.
- `Cache-Control: private, no-store` para reducir persistencia HTTP de información privada.
- No se devuelve `id_usuario`, correo ni otros datos del consumidor.
- Se reutiliza la cuenta lectora `cafeterias_indicadores`; el script `permisos_pedidos_gestor.sql` solo añade `SELECT` para `pedido.total`.

## Componentes

- `repositories/pedidos_gestor.py`: autorización y dos SELECT parametrizados.
- `services/pedidos_gestor.py`: mapeo de productos, total en centavos y transiciones reutilizadas.
- `schemas/pedidos_gestor.py`: respuesta validada con Pydantic.
- `routers/pedidos_gestor.py`: endpoint HTTP protegido.
- `dependencies.py` y `main.py`: inyección e inclusión del router (edición mínima).
- Tres pruebas automatizadas: API, servicio y repositorio.

## Evidencias a completar tras pruebas reales

- Ruff: Sin errores.
- Pytest específico y suite global: 23 aprobadas.
- PostgreSQL: rol de lectura y consulta real: Correcto.
- Swagger: HTTP 200/401/403/422: Correcto.
- Docker: imagen nueva y contenedor healthy: Correcto.

## Limitaciones

- La lista tiene paginación por desplazamiento, sin conteo global ni instantánea entre páginas concurrentes.
- La foto del pedido refleja su estado actual; los cambios de estado se envían por el PATCH existente.
- Los nombres de producto se obtienen del catálogo actual.
- Si un pedido no contiene detalles consultables, `productos` se devuelve vacío.
- No demuestra por sí solo integración real con Flutter o nodo PostgreSQL distribuido.
