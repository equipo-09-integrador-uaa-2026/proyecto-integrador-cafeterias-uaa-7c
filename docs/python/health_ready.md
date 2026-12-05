# Health y readiness del backend — cierre de Python

**Issue:** #210  
**Alcance:** salud de proceso y disponibilidad de la conexión principal de catálogo PostgreSQL.  
**Implementación:** `backend/src/cafeterias_api/routers/health.py` y `backend/tests/test_health.py`.

## Contratos HTTP

- `GET /health`: **liveness**, siempre HTTP 200 si FastAPI responde, sin abrir conexiones. Informa el modo real de `CATALOGO_DATA_SOURCE`: `demostracion` (`demo`), `postgresql` (`postgres`) o `configuracion_invalida`. `persistencia` indica si se configuró `DATABASE_URL`, **no** si la base está disponible. `Cache-Control: no-store`.
- `GET /ready`: **readiness de catálogo**. En modo `demo`, HTTP 200 con `postgresql: no_requerido`. En modo `postgres`, consulta `SELECT 1` mediante `DATABASE_URL` con `connect_timeout=3`. Si responde correctamente, HTTP 200. Sin configuración, con modo inválido o con conexión fallida, HTTP 503. No publica URL, credenciales ni excepciones SQL. `Cache-Control: no-store`.

**Limitación importante:** `/ready` **no** acredita por sí solo las nueve conexiones SQL ni MongoDB ni el entorno distribuido; comprueba exclusivamente la conexión principal de lectura del catálogo a PostgreSQL. `/health` no sustituye `/ready`.

## Comprobación en Windows (PowerShell)

Después de actualizar la rama y desde `backend/`:

```powershell
python -m ruff check .
python -m pytest tests/test_health.py -q
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
docker compose config --quiet
docker compose build api
docker compose up -d --force-recreate api
docker compose ps
Invoke-RestMethod http://127.0.0.1:8001/health
Invoke-WebRequest -Uri http://127.0.0.1:8001/ready -UseBasicParsing | Select-Object StatusCode, Content
```

Si `/ready` devuelve HTTP 503 en modo PostgreSQL, comprobar configuración/servicio sin compartir el contenido privado de `.env`. No ajustar `CATALOGO_DATA_SOURCE` a `demo` solo para forzar verde: eso ocultaría el problema de integración.

Para comprobar TLS deben realizarse **pruebas independientes** sobre las conexiones y el entorno TLS previsto en `compose.tls.yaml`. Docker usa `/health` para saber si el proceso sigue respondiendo: el arranque de un contenedor no certifica conectividad SQL.

## Evidencia sin capturas

Registrar los **resultados reales** de Ruff, pytest, cobertura, `docker compose ps`, `GET /health` y `GET /ready`; indicar qué conexión y modo se probaron sin publicar secretos. GitHub Actions verifica el código automáticamente, pero no sustituye una prueba con la PostgreSQL local.

## Pendientes del Issue #210

Después de este primer incremento: hardening de Compose, persistencia de imágenes, TLS de conexiones PostgreSQL, conectividad MongoDB y distribuida; validar de forma coordinada, sin alterar nodos ajenos. La integración y el video de Flutter se cierran por separado.

**IA:** ChatGPT asistió en revisión del repositorio, endpoints, pruebas y guía; la validación real debe ejecutarla la responsable.

## Reproducibilidad de dependencias (04/12/2026)

El CI obtuvo una versión más nueva de FastAPI que introdujo telemetría nativa y provocó fallos en manejo de excepciones por `get_logger()` de OpenTelemetry. Aunque el entorno local respondió correctamente, el CI falló con 21 pruebas. Se limita temporalmente FastAPI a `>=0.115,<0.142`, anterior a la incorporación de telemetría nativa, sin cambiar ni desactivar el módulo de auditoría del proyecto. El rango debe reevaluarse tras verificar compatibilidad de dependencias actualizadas. La corrección requiere ejecutar nuevamente CI, pruebas locales y reconstrucción Docker, sin dar por aprobado ningún resultado no observado.

## Actualización de cierre Python — 05/12/2026

INT-04 (PR #223 integrado) incorporó el modo `postgres_distribuido`: `/health` informa configuración de N0 y los tres DSN de pedidos; `/ready` realiza `SELECT 1` en esas cuatro conexiones. No comprueba todas las cuentas de servicio ni MongoDB. El 05/12/2026, la API Docker recreada sobre `b134dc0` respondió `/ready`: listo/postgresql/disponible, en modo local. Véase [cierre final](cierre_final_python.md).
