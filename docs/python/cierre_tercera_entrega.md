# Cierre técnico de Python — Tercera entrega

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Programación en Python  
**Responsable:** Valeria Bernal Salcedo  
**Corte documental:** 29 de noviembre de 2026  
**Repositorio:** [Proyecto Cafeterías UAA](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c)  
**Alcance:** implementación verificada del backend en entorno local y consolidación de documentación para tercera entrega; no equivale a un despliegue institucional.

## 1. Resumen del incremento respecto de la segunda entrega

En la segunda entrega, Python tenía un catálogo REST modular sobre datos sintéticos, ETL y un generador de eventos, mientras PostgreSQL y Flutter se ensayaban principalmente por separado. En el corte actual, FastAPI dispone de lectura y escritura reales en PostgreSQL, autenticación mediante Argon2 y JWT, perfil por roles, pedidos con historial y comentarios, y foros generales y por establecimiento. Además, se añadió analítica con MongoDB y tres gráficas Matplotlib a partir de eventos sintéticos. La API conserva la separación por **dominio, repositorios, servicios, esquemas y routers**.

Las verificaciones de backend se realizaron localmente y están documentadas. La conexión de Flutter con el catálogo y con el login/perfil está probada en actividades del equipo; **la operación completa del carrito, los pedidos y los foros desde la interfaz Flutter sigue pendiente**. La captura de eventos productivos y la coordinación automática de bases distribuidas también están pendientes.

## 2. Funcionalidades de Python implementadas

| Área | Implementación disponible | Evidencia principal |
|---|---|---|
| Estructura y POO | Modelos de dominio, servicios, repositorios intercambiables, routers, esquemas Pydantic; validaciones y pruebas de encapsulamiento/SOLID. | Issues #2, #71; PR #75. |
| Catálogo PostgreSQL | Consulta de campus, cafeterías, establecimientos, categorías y productos, con UUID, filtros y precios en centavos. | Issue #61; PR #62, #63, #86. |
| Administración | Creación/edición de productos y menús, precio/disponibilidad por establecimiento, permisos y transacciones SQL. | Issue #64; PR #65. |
| Identidad | Login con Argon2/JWT y `GET /api/v1/auth/me` para nombre, roles y establecimientos administrables. | PR #65, #89, #95. |
| Pedidos | Registro por establecimiento, precio obtenido desde `menu`, total calculado por trigger, historial, consulta propia y transición de estado autorizada. | Issue #76; PR #91. |
| Comentarios | Campo opcional por línea de producto, validado (hasta 500 caracteres), almacenado y recuperado de `detalle_pedido`. | PR #94. |
| Foros | Tres consultas públicas y dos publicaciones protegidas sobre `foro`, `pregunta` y `respuesta`, con permisos por rol/establecimiento. | Issue #76; PR #101. |
| MongoDB y análisis | Repositorio PyMongo, importación idempotente, procesamiento pandas de 100 000 eventos sintéticos y tres gráficas Matplotlib. | Issue #67; PR #70. |
| Calidad y seguridad de código | pytest/cobertura, Ruff, Bandit, pip-audit, pruebas de parametrización SQL/NoSQL y workflow GitHub Actions. | Issues #7, #71; PR #14, #75 y pruebas locales finales. |

### 2.1. Contratos de la API relevantes para Flutter

| Operación | Endpoint | Protección |
|---|---|---|
| Catálogo | `GET /api/v1/campus`, `/cafeterias`, `/establecimientos`, `/productos`, `/categorias` | Lectura pública. |
| Sesión | `POST /api/v1/auth/login`, `GET /api/v1/auth/me` | Login y JWT para perfil. |
| Pedidos | `POST /api/v1/pedidos`; `GET /api/v1/pedidos/mios`; `GET /api/v1/pedidos/{id_pedido}` | JWT y propiedad del pedido. |
| Estado | `PATCH /api/v1/admin/pedidos/{id_pedido}/estado` | Gestor asignado o administrador general. |
| Foros | `GET /api/v1/foros`; `GET /api/v1/foros/{id_foro}/preguntas`; `GET /api/v1/preguntas/{id_pregunta}/respuestas` | Públicos. |
| Publicaciones | `POST /api/v1/foros/{id_foro}/preguntas`; `POST /api/v1/preguntas/{id_pregunta}/respuestas` | JWT; las respuestas además verifican rol y ámbito. |

Los UUID se serializan como texto en JSON. Los precios REST se expresan en **centavos enteros**; PostgreSQL almacena importes como `NUMERIC(10,2)`. No se envían precios ni identificadores de autor en el cuerpo de una publicación o pedido para suplantar los datos del servidor. El usuario autenticado procede del JWT validado.

### 2.2. Bases de datos y servicios

- **PostgreSQL 18:** datos transaccionales del sistema (20 tablas, modelo consolidado por Ingeniería de Datos en el PR #90). Los servicios de Python consultan/escriben con Psycopg, roles separados y SQL parametrizado. Pedidos y publicaciones realizan validaciones e inserciones transaccionales; se reutiliza el trigger de totalización.
- **MongoDB:** colección analítica de eventos sintéticos. PyMongo y pandas permiten escritura por lotes, índices, agregaciones y Matplotlib; no reemplaza PostgreSQL como fuente de productos y pedidos.
- **Límite explícito:** no existe todavía un flujo automático que capture cada operación real de Flutter/FastAPI y la replique a MongoDB. Las pruebas de PostgreSQL y MongoDB corresponden a componentes y laboratorios documentados, no a una transacción distribuida entre motores.

## 3. Verificación del backend y calidad

Los siguientes resultados corresponden a la **última ejecución local compartida del módulo completo** tras integrar las publicaciones de foros; no representan una nueva ejecución al redactar este cierre:

| Comprobación | Resultado confirmado |
|---|---|
| `python -m ruff check .` | Sin errores. |
| `python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60` | **310 pruebas aprobadas**, **93.83 %** de cobertura; una advertencia de deprecación Starlette/httpx. |
| `python -m bandit -r src/cafeterias_api -ll -ii` | **0** hallazgos de severidad media o alta; las métricas registran **4** de severidad baja, no reportados por el umbral usado. |
| `python -m pip_audit --local` | Sin vulnerabilidades conocidas en paquetes auditables; el paquete local `cafeterias-uaa-api (0.1.0)` no pudo auditarse mediante PyPI. |
| Swagger + PostgreSQL | Registro de pedidos con comentario, foros y respuestas: persistencia corroborada; autorizaciones positivas y negativas verificadas en los casos documentados. |

La configuración de CI reside en `.github/workflows/python-ci.yml` y ejecuta Ruff, pytest con cobertura mínima del 60 %, Bandit y pip-audit. **Antes de cerrar definitivamente el issue debe comprobarse en GitHub que el último PR documental y `main` tienen las comprobaciones obligatorias en verde.** No se extrapolan los resultados locales a un despliegue remoto ni a una prueba end-to-end de Flutter.

## 4. Evidencias y documentación

| Tema | Ruta en el repositorio |
|---|---|
| Administración SQL | `docs/python/administracion_catalogo_postgresql.md` |
| Contrato de integración Flutter | `docs/python/integracion_flutter_local.md` |
| Pedidos y comentarios | `docs/python/pedidos_postgresql.md` y `docs/python/evidencias_python/` |
| Foros | `docs/python/foros_postgresql.md` y `docs/python/evidencias_python/py23_foro_*.png` |
| MongoDB y gráficas | `docs/python/analitica_mongodb.md` y `docs/python/evidencias_python/mongodb_analitica/` |
| Pruebas y CI | `docs/python/ci_seguridad_python.md`, `.github/workflows/python-ci.yml` |
| Bitácora de asistencia IA | `docs/bitacora_ia.md` |

**Rutas reales comprobadas en los PR:** las capturas de foros se versionaron directamente bajo `docs/python/evidencias_python/` (no bajo una subcarpeta `foros/`). Las capturas de comentarios están en `docs/python/evidencias_python/py23_comentario_postgresql.png` y `docs/python/py23_comentario_swagger.png`. Si el equipo reorganiza estos archivos, debe actualizar también las referencias de la documentación.

## 5. Trazabilidad GitHub de la tercera entrega

| Tema | Issue | Rama / PR fusionado a `main` | Commit de fusión (corto) |
|---|---|---|---|
| Lectura PostgreSQL | #61 | `feature/python-postgresql-catalogo` / #62; verificación real #63 | `b3b3abfe`, `a8f83522` |
| CRUD, JWT y roles | #64 | `feature/python-crud-productos-menu` / #65 | `a03acddd` |
| MongoDB/Matplotlib | #67 | `feature/python-analitica-mongodb-matplotlib` / #70 | `db58f978` |
| Encapsulamiento/SOLID/seguridad | #71 | `feature/python-seguridad-solid` / #75 | `ef1a9aee` |
| CORS/categorías para Flutter | #85 | PR #86 | `366ae86c` |
| Usuarios sintéticos de autenticación | #88 | PR #89 | `0913f6c2` |
| Pedidos y estados | #76 | `feature/python-pedidos-postgresql` / #91 | `10106541` |
| Comentarios | #76 | `feature/python-comentarios-pedidos` / #94 | `7d88d6f5` |
| Perfil `/auth/me` | Relacionado con FL-30 (#93) | `feature/python-auth-me-fl30` / #95 | `03d35e30` |
| Foros | #76 | `feature/python-foros-postgresql` / #101 | `ba70fa64` |

Dependencias de equipo: actualización del esquema PostgreSQL (#80, PR #90); consumo inicial de API desde Flutter (#84, PR #87); login y panel por rol de Flutter (#93, PR #100). Los vínculos de PR son verificables bajo la ruta `/pull/<numero>` del repositorio del encabezado.

## 6. Pendientes no incluidos en este cierre del backend

1. **Integración de interfaz:** finalizar consumo real desde Flutter del carrito/pedidos, historial de estados y consultas/publicaciones de foros. Flutter ya cuenta con consumo del catálogo y login/perfil por roles, pero los foros del cliente siguen utilizando datos de prueba.
2. **Analítica operativa:** acordar un contrato de eventos reales y alimentar MongoDB automáticamente desde operaciones de aplicación, manteniendo el modelo PostgreSQL como fuente principal.
3. **Distribución:** enrutar servicios a los nodos N0–N3 y demostrar el flujo completo bajo fragmentación, failover y recuperación; los laboratorios de Ingeniería de Datos son independientes de esta integración.
4. **Mejoras funcionales:** paginación, moderación y limitación de frecuencia en foros; idempotencia de pedidos; flujo automático `NO_RECOGIDO`; no hay pasarela de pagos real.
5. **Seguridad de despliegue:** pruebas Flutter ↔ API por HTTPS de entorno compartido, endurecimiento, detección de intrusos y controles de infraestructura; se trabajan en los requisitos de Seguridad, no se declaran completados por las auditorías del código Python.

## 7. Criterio de cierre para Python

Se considera **completado el alcance implementado del backend de la tercera entrega**, condicionado al cierre documental del Issue #76 después de integrar el PR de documentación y verificar GitHub Actions. Las dependencias de Flutter, integración distribuida y despliegue seguro quedan identificadas como trabajo posterior del equipo y no como funcionalidades ya demostradas.

**Uso de IA:** ChatGPT apoyó la revisión de trazabilidad, consolidación de estados y preparación de documentación. Los resultados de pruebas corresponden a ejecuciones previamente realizadas y validadas por la responsable del componente.
