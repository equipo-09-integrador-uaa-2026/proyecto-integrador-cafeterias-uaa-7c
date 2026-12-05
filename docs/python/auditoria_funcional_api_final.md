# Auditoría funcional de pedidos, pagos y OpenAPI — cierre Python

**Proyecto:** Cafeterías UAA  
**Alcance:** comprobación del código de `main`, sin crear nuevas funcionalidades ni conectar a infraestructura privada.  
**Fecha:** 04/12/2026.  
**Clasificación:** implementado, comprobado por prueba automatizada, o pendiente de verificación real.

## Hallazgos

| Punto del plan Python 1.1 | Estado sustentado | Comprobación y decisión |
|---|---|---|
| Pagos en efectivo y tarjeta simulada | **Implementados; pruebas complementarias incorporadas** | `PedidoCrearSolicitud.metodo_pago` admite exclusivamente `EFECTIVO` y `TARJETA_SIMULADA` (por defecto, efectivo); se propaga al repositorio y se inserta en `pedido.metodo_pago`. Se añadieron pruebas de aceptación/rechazo HTTP. **No hay procesamiento bancario real**. Falta demostrar ambos métodos contra PostgreSQL real para cerrar la casilla de verificación integral |
| Cargos pendientes | **Esquema SQL presente; ciclo completo NO implementado** | `database/postgresql/crear_bd.sql` define `cargo_pendiente` con estados `PENDIENTE`, `LIQUIDADO` y `ANULADO`, e integridad de propietario. No se localizaron rutas FastAPI ni servicios para generar, consultar o liquidar cargos. Decidir alcance con el equipo antes de desarrollarlos |
| Consumidor, gestor y administrador realizan pedidos | **Diseño de API permite JWT de cualquier rol; verificación con tres cuentas pendiente** | `POST /api/v1/pedidos` exige JWT firmado e identifica al usuario por `sub`, sin filtrar por rol. El repositorio verifica establecimiento, disponibilidad y productos; `CONSULTA_PERMISO_ADMINISTRAR` limita únicamente operaciones administrativas a gestores asignados y administradores generales. Falta prueba con cuentas reales de los tres perfiles y flujo Flutter |
| Gráficas generales | **Tres gráficas Matplotlib y su ejecución con MongoDB implementadas** | `etl/graficas_mongodb.py` y `scripts/ejecutar_analitica_mongodb.py` generan PNG a partir de agregaciones. No hay endpoint público de esos PNG. No crear uno salvo que lo requieran expresamente la rúbrica o la integración Flutter |
| Contrato de la API | **OpenAPI autogenerado; pruebas adicionales de contrato incorporadas** | `app.openapi()` incluye rutas de pedidos, permisos JWT, indicadores del gestor, salud y métodos de pago. Se añadió `test_contrato_api_final.py`. Falta comprobar de manera conjunta rutas y formatos usados por Flutter, antes de declarar concluida la casilla general |
| Swagger | **Implementado** | La app conserva `/docs` con recursos propios y CSP, deshabilita `/redoc`. Existen pruebas de recursos locales y de seguridad. La auditoría incluye pruebas adicionales de OpenAPI; una comprobación manual en Docker es suficiente para el cierre visual |

## Matriz de rutas revisadas

| Método | Ruta | Propósito |
|---|---|---|
| POST | `/api/v1/pedidos` | Crear pedido con pago simulado; requiere JWT |
| GET | `/api/v1/pedidos/mios` | Historial del propio consumidor autenticado |
| GET | `/api/v1/pedidos/{id_pedido}` | Detalle e historial privado |
| PATCH | `/api/v1/admin/pedidos/{id_pedido}/estado` | Cambiar estado mediante permisos de establecimiento |
| GET | `/api/v1/admin/establecimientos/{id_establecimiento}/pedidos` | Listar pedidos del responsable y transiciones permitidas |
| GET | `/api/v1/admin/establecimientos/{id_establecimiento}/indicadores` | Indicadores del responsable |
| GET | `/health` | Liveness, sin consultar base |
| GET | `/ready` | Readiness, verifica la conexión principal de PostgreSQL |

## Revisión automática sin capturas

Desde `backend/`:

```powershell
python -m ruff check .
python -m pytest tests/test_api_pedidos.py tests/test_contrato_api_final.py -q
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
```

Para revisar Swagger del contenedor local sin adjuntar capturas:

```powershell
(Invoke-WebRequest http://127.0.0.1:8001/docs -UseBasicParsing).StatusCode
(Invoke-WebRequest http://127.0.0.1:8001/openapi.json -UseBasicParsing).StatusCode
```

## Verificación ejecutada — 04/12/2026

Resultados confirmados mediante la salida de terminal compartida por la responsable para esta rama:

| Verificación | Resultado |
|---|---|
| Ruff | `All checks passed!` |
| Pruebas específicas | **45 passed**, 1 advertencia de deprecación |
| Pruebas completas | **705 passed**, 1 advertencia de deprecación |
| Cobertura | **94.23 %**; umbral mínimo 60 % satisfecho |
| Swagger | `GET /docs` → HTTP 200 |
| OpenAPI | `GET /openapi.json` → HTTP 200 |
| GitHub Actions del PR #216 | Ejecución `47418160177` completada satisfactoriamente: Ruff, pytest, cobertura, Bandit y pip-audit |

La advertencia conocida es `StarletteDeprecationWarning` por `httpx` en `starlette.testclient`; no produjo errores en la ejecución observada.

**Alcance preciso:** las 705 pruebas confirman el contrato y el comportamiento automatizado con entornos simulados para varias rutas, no una prueba de pagos reales, una conciliación bancaria ni una ejecución con tres cuentas reales y PostgreSQL para cada escenario. Las pruebas HTTP 200 de Swagger/OpenAPI se realizaron en la API de Docker local; ese resultado por sí solo no determina si la imagen desplegada contiene los últimos tests (los tests no se incorporan a la imagen).

## Pendientes que sí requieren evidencia externa

1. Probar con tres cuentas reales **usuario general, responsable y administrador general** la creación de un pedido permitido y la restricción de funciones administrativas.
2. Crear pedidos de prueba con ambos métodos de pago y comprobar `pedido.metodo_pago` desde los endpoints o consultas autorizadas. No registrar datos sensibles ni realizar cobros reales.
3. Confirmar con el equipo si se demostrará el ciclo de `cargo_pendiente`; si no forma parte del alcance acordado, documentar su exclusión en vez de inventar endpoints.
4. Hacer prueba integrada Flutter → FastAPI → PostgreSQL; no se sustituye con mocks.
5. Mantener independientes las pruebas de MongoDB, TLS y PostgreSQL distribuido: están en el bloque de integración posterior.

**IA:** ChatGPT revisó código existente, detectó diferencias entre esquema y aplicación, preparó pruebas complementarias y este informe. Los resultados de pytest y CI se agregan solo después de ejecutarse.

## Actualización de cierre Python — 05/12/2026

PR #216 integrado. Regresión de main `b134dc0` del 05/12/2026: 718 pruebas, 90.53 % local; CI 718 pruebas y 91.04 %. La bitácora registra que la rama del PR #229 comprobó la migración local de permisos y la respuesta real de nombre del cliente y comentario; CI de dicha rama 720 pruebas y 91.05 %. Al corte, el PR #229 permanece abierto y no forma parte de main. El ensayo completo de pedidos y pagos por los tres perfiles, la integración Flutter y el alcance de cargos pendientes se mantienen diferenciados de la regresión automatizada. Véase [cierre final](cierre_final_python.md).
