# PY-23 — Foros generales y por establecimiento con FastAPI y PostgreSQL

**Proyecto:** Cafeterías UAA
**Materia:** Programación en Python
**Issue:** #76 (PY-23)
**Dependencia del esquema:** #80 — consolidación PostgreSQL
**Rama de desarrollo:** `feature/python-foros-postgresql`
**Entorno de referencia:** Python 3.14, FastAPI, Psycopg y PostgreSQL 18
**Fecha:** 27/11/2026

## 1. Objetivo y alcance

Implementar lectura y publicación de preguntas y respuestas en foros universitarios, utilizando los objetos `foro`, `pregunta` y `respuesta` del esquema consolidado de Ingeniería de Datos. Sustituye las referencias del diseño anterior a FAQ: se trata de conversaciones de usuarios y administradores, no de un catálogo estático de preguntas frecuentes.

El prototipo permite consultar foros y mensajes sin sesión. La creación de preguntas exige una cuenta autenticada y las respuestas requieren autorización administrativa por ámbito.

## 2. Modelo relacional y comportamiento

- `foro`: `id_foro` UUID, `id_establecimiento` UUID nullable y `fecha_creacion`. Existe un único foro general (`id_establecimiento IS NULL`) y un foro por establecimiento. Los foros particulares se crean automáticamente al registrar un establecimiento.
- `pregunta`: `id_pregunta`, `id_foro`, `id_usuario`, `id_campus` nullable, `contenido`, `fecha_creacion`, `fecha_edicion`. `id_campus` solo aplica a preguntas del foro general; las particulares derivan su campus del establecimiento.
- `respuesta`: `id_respuesta`, `id_pregunta`, `id_usuario`, `contenido`, `fecha_creacion`, `fecha_edicion`.
- La base valida contenido no vacío y protege los foros obligatorios; la **API** debe verificar identidades y permisos. Los foros de establecimientos inactivos se conservan en la base, pero se omiten del listado y no admiten publicaciones por los endpoints implementados.

La API devuelve UUID como cadenas JSON y fechas ISO 8601; no expone hashes, credenciales ni cadenas de conexión. Los nombres de autores se incluyen en los listados públicos: son adecuados para cuentas de demostración, pero requieren una decisión de privacidad si se usan cuentas reales.

## 3. Arquitectura Python

| Archivo | Función |
|---|---|
| `domain/foros.py` | `ForoResumen`, `PreguntaForo`, `RespuestaForo` |
| `domain/excepciones.py` | Errores `ForoNoEncontrado`, `PreguntaNoEncontrada`, `ClasificacionCampusInvalida`, `UsuarioForoNoEncontrado` y `PermisoDenegado` |
| `schemas/foros.py` | Contratos de entrada, salida y normalización de `contenido` |
| `repositories/foros.py` | SELECT de foros y mensajes con cuenta SQL de lectura |
| `repositories/publicaciones_foro.py` | INSERT y verificación de permisos en transacciones |
| `services/foros.py` | Servicio de consultas |
| `services/publicaciones_foro.py` | Servicio de publicaciones |
| `routers/foros.py` | Tres GET públicos y dos POST autenticados |
| `dependencies.py` | Crea servicios a partir de `DATABASE_URL_FOROS` y `DATABASE_URL_FOROS_WRITE` |
| `main.py` | Registro de router de foros |

## 4. Contrato de endpoints

| Método | Ruta | Requiere JWT | Resultado |
|---|---|---|---|
| GET | `/api/v1/foros` | No | HTTP 200, lista de foros |
| GET | `/api/v1/foros/{id_foro}/preguntas` | No | HTTP 200, lista de hasta 100 preguntas |
| GET | `/api/v1/preguntas/{id_pregunta}/respuestas` | No | HTTP 200, lista de hasta 100 respuestas |
| POST | `/api/v1/foros/{id_foro}/preguntas` | Sí | HTTP 201, pregunta creada |
| POST | `/api/v1/preguntas/{id_pregunta}/respuestas` | Sí | HTTP 201, respuesta creada |

### 4.1. Foros

`GET /api/v1/foros` devuelve objetos con `id_foro`, `id_establecimiento`, `nombre_establecimiento` e `id_campus`. En el foro general, todos los campos salvo `id_foro` son `null`. Solo se incluyen los establecimientos activos.

### 4.2. Preguntas

`GET /api/v1/foros/{id_foro}/preguntas` admite `?id_campus=1` **solo para el foro general**. Si se usa en un foro particular devuelve HTTP 422. Un foro inexistente o de establecimiento inactivo devuelve HTTP 404.

`POST /api/v1/foros/{id_foro}/preguntas` recibe:

```json
{
  "contenido": "¿Habrá opciones vegetarianas esta semana?",
  "id_campus": 1
}
```

Para el foro particular se omite `id_campus` o se envía `null`. El autor se obtiene del JWT; no se permite `id_usuario` en la solicitud. La respuesta es un objeto `PreguntaRespuesta` con UUID, autor, contenido y fecha de creación.

### 4.3. Respuestas

`GET /api/v1/preguntas/{id_pregunta}/respuestas` devuelve objetos con UUID, autor, contenido y fecha. Una pregunta inexistente o no visible devuelve HTTP 404.

`POST /api/v1/preguntas/{id_pregunta}/respuestas` recibe:

```json
{
  "contenido": "Sí, habrá opciones vegetarianas (respuesta de demostración)."
}
```

La respuesta HTTP 201 devuelve `id_respuesta`, `id_pregunta`, `id_usuario`, `autor`, `contenido` y `fecha_creacion`.

## 5. Autenticación, autorización y validaciones

- Se usa `obtener_usuario_autenticado` del backend existente para validar firma, vencimiento, emisor y audiencia del JWT; el `sub` identifica al autor.
- Se verifica la existencia del usuario antes de publicar. Si la cuenta ya no existe, se rechaza con HTTP 401.
- Un usuario registrado puede publicar preguntas en el foro general o en un foro particular activo.
- **Política inicial de respuestas:** en el foro general únicamente `ADMIN_GENERAL` (rol 3); en el particular `ADMIN_GENERAL` o `ADMIN_ESTABLECIMIENTO` (rol 2) asignado al establecimiento activo. La autorización se consulta en PostgreSQL dentro de la transacción de inserción.
- Los usuarios generales sin autorización administrativa no pueden responder (HTTP 403).
- El campo `contenido` es obligatorio, `str` estricto, máximo 2000 caracteres; se eliminan espacios extremos y se rechazan vacíos y `\x00`.
- `id_campus` admite `NULL` o entero válido `1..32767`, únicamente en foro general. Un campus inexistente se rechaza por integridad referencial al insertar.
- Se rechazan campos JSON no declarados, incluido `id_usuario`.

| HTTP | Uso |
|---|---|
| 200 | Consulta correcta, lista posiblemente vacía |
| 201 | Publicación creada |
| 401 | Token ausente, inválido o autor inexistente |
| 403 | Usuario sin permiso para responder |
| 404 | Foro/pregunta inexistente o foro particular inactivo |
| 422 | Texto, identificador, campus o referencia inválidos |
| 503 | Conflicto de serialización o deadlock; `Retry-After: 1` |

Los errores conocidos se traducen a respuestas HTTP controladas, sin mostrar detalles de SQL a Flutter.

## 6. Conexiones SQL, privilegios y transacciones

| Variable de entorno | Rol PostgreSQL | Uso |
|---|---|---|
| `DATABASE_URL_FOROS` | `cafeterias_foros` | SELECT de foros, autores, preguntas y respuestas |
| `DATABASE_URL_FOROS_WRITE` | `cafeterias_foros_writer` | Validaciones de permisos e INSERT de preguntas/respuestas |
| `CAFETERIAS_JWT_SECRET` | Secreto de entorno | Validación de JWT |

Scripts de configuración ejecutados en `cafeterias_uaa_dev` como administrador:

1. `database/postgresql/seguridad/permisos_foros.sql` — crea el rol de lectura y concede SELECT limitado.
2. `database/postgresql/seguridad/permisos_publicaciones_foros.sql` — crea el rol de escritura y concede SELECT/INSERT por columnas, sin DELETE ni UPDATE generales.

Se establecen contraseñas de roles con `\password <rol>` en `psql`, sin versionarlas. Ningún endpoint debe conectarse con el rol `postgres` de administración.

El repositorio de publicaciones usa consultas parametrizadas y transacciones con aislamiento `SERIALIZABLE`. La lectura del autor, la comprobación de foro/pregunta, la autorización de respuestas y el INSERT ocurren dentro de la misma transacción. En caso de error, la conexión realiza rollback.

Las pruebas unitarias simulan fallos para revisar el rollback; las pruebas locales de Swagger y consulta SQL permiten constatar la persistencia, pero no demuestran concurrencia distribuida.

## 7. Pruebas y evidencia local

**Resultados finales de la implementación verificados localmente:** las cinco rutas, pruebas automatizadas, Swagger y consultas PostgreSQL se ejecutaron satisfactoriamente. La última suite compartida registró **310 pruebas aprobadas**, **93.83 % de cobertura**, Ruff sin errores, Bandit sin hallazgos medios/altos bajo `-ll -ii` y pip-audit sin vulnerabilidades conocidas entre dependencias auditables. No son resultados de una nueva ejecución de este cierre documental.

| Validación | Resultado documentado |
|---|---|
| `python -m ruff check .` | `All checks passed!` en la ejecución local compartida |
| Pruebas GET (`test_api_foros.py`, `test_foros_postgresql.py`) | Aprobadas dentro de la suite final |
| Pruebas POST (`test_api_publicaciones_foros.py`, `test_publicaciones_foros_postgresql.py`) | Aprobadas dentro de la suite final |
| Suite completa pytest | 310 pruebas aprobadas, sin fallos y con una advertencia de deprecación Starlette/httpx. |
| Cobertura global |93.83 %, superando el mínimo configurado del 60 %. |
| Bandit `-ll -ii` | sin hallazgos reportables con severidad media o alta. Métricas: 4 hallazgos de severidad baja, 0 media y 0 alta, utilizando -ll -ii. |
| `pip-audit --local` | No known vulnerabilities found entre las dependencias auditables. El paquete local cafeterias-uaa-api (0.1.0) fue excluido por no encontrarse en PyPI. |
| Swagger: pregunta con JWT | HTTP 201 según comprobación local |
| Swagger: respuesta de gestor asignado | HTTP 201 según comprobación local |
| Swagger: intento de respuesta de usuario general | HTTP 403 según comprobación local |
| PostgreSQL: consulta `pregunta`/`respuesta` | Persistencia comprobada según reporte local |

**Evidencias** del PR #101, versionadas directamente en `docs/python/evidencias_python/`:

- `py23_foro_pregunta_201.png`
- `py23_foro_respuesta_201.png`
- `py23_foro_publicaciones_postgresql.png`

### Reproducción de pruebas

Desde `backend`:

```powershell
python -m ruff check .
python -m pytest tests/test_api_foros.py tests/test_foros_postgresql.py tests/test_api_publicaciones_foros.py tests/test_publicaciones_foros_postgresql.py -v
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
python -m bandit -r src/cafeterias_api -ll -ii
python -m pip_audit --local
```

Para revisar publicaciones reales, en `psql` como administrador:

```sql
SELECT
    p.id_pregunta,
    f.id_establecimiento,
    p.id_campus,
    u.nombre AS autor_pregunta,
    p.contenido AS pregunta,
    r.id_respuesta,
    ur.nombre AS autor_respuesta,
    r.contenido AS respuesta
FROM public.pregunta AS p
JOIN public.foro AS f ON f.id_foro = p.id_foro
JOIN public.usuario AS u ON u.id_usuario = p.id_usuario
LEFT JOIN public.respuesta AS r ON r.id_pregunta = p.id_pregunta
LEFT JOIN public.usuario AS ur ON ur.id_usuario = r.id_usuario
ORDER BY p.fecha_creacion DESC
LIMIT 10;
```

No adjuntar JWT, credenciales, cadenas completas de conexión ni capturas con secretos.

## 8. Contrato e integración Flutter

El cliente Flutter alojado en `main` todavía tenía `int idPregunta` y un repositorio que devolvía preguntas simuladas con `autor`, `texto` y `respuestas` anidadas. La API ahora usa UUID como **cadenas JSON** y mantiene endpoints distintos para preguntas y respuestas. Se requiere revisar:

- `app_flutter/lib/modelos/pregunta.dart`: usar `String` para UUID y adaptar campos de lectura.
- `app_flutter/lib/repositorios/catalogo_repositorio_api.dart`: sustituir `_foros` de prueba por peticiones a las rutas GET.
- El almacenamiento del token y el envío de `Authorization` solo para POST.
- La visibilidad del botón de respuesta según `GET /api/v1/auth/me`, **sin** sustituir la comprobación real en la API.
- Carga asíncrona, manejo de HTTP 401/403/404/422/503, autor visible y representación del campus.

La lectura anónima no requiere JWT. Las consultas incluyen `autor` (nombre de usuario); no se debe asumir que puedan mostrarse datos personales reales sin revisión de privacidad.

## 9. Limitaciones y trabajo futuro

- Reglas de respuesta sujetas a la aceptación del equipo (inicialmente responden solo administradores autorizados).
- Sin edición, borrado, moderación, bloqueo de abuso, límites de frecuencia ni paginación; consultas limitadas a 100 registros.
- No hay pruebas de estrés, concurrencia distribuida, replicación ni aplicación en nodos fragmentados.
- La inclusión de `id_campus` en foro particular está rechazada; el campus se infiere del establecimiento.
- Los datos y cuentas usados en el entorno son sintéticos.
- Las integraciones completas de Flutter deben ejecutarse y documentarse de forma coordinada.
- Los resultados de pruebas y auditorías están registrados. Falta la actualización y cierre formal del Issue #76 después de fusionar el PR documental de cierre.

## 10. Trazabilidad

- Issue: #76 (PY-23).
- Esquema PostgreSQL: Issue #80, PR #90.
- Pedidos e historial: PR #91.
- Comentarios de pedidos: PR #94.
- Perfil autenticado para Flutter: PR #95.
- PR de foros: **#101**, fusionado en `main` (commit `ba70fa64c282c501c0fe3d78b21914131e006acb`).

**Uso de IA:** ChatGPT apoyó el diseño de capas, política inicial de autorización, implementación guiada, pruebas y documentación. Las comprobaciones fueron ejecutadas por la responsable en su entorno local.
