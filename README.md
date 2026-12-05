# Sistema de Cafeterías Universitarias UAA

Proyecto Integrador · 7° semestre · Ingeniería en Sistemas Computacionales
Universidad Autónoma de Aguascalientes · Agosto–Diciembre 2026

## Descripción
Plataforma multiplataforma que integra el menú, precios, ingredientes y
disponibilidad de las cafeterías de los campus de la UAA, y permite
realizar pedidos. Los datos están distribuidos por campus.

## Tecnologías
| Componente | Tecnología |
|---|---|
| Aplicación multiplataforma | Flutter / Dart (Android, Windows/Linux, Web) |
| API y análisis | Python, pandas, Matplotlib |
| Base relacional distribuida | PostgreSQL |
| Base de analítica | MongoDB |
| Infraestructura | Docker / Docker Compose, Git, GitHub Actions |

## Arquitectura general
Descripción: nodos N0 (central) y N1–N3 (campus),
API Gateway, fragmentación por campus, replicación, comunicación cifrada.

## Requisitos de instalación
- Git
- Docker y Docker Compose
- Python 3.14.7 y entorno virtual
- Flutter SDK 3.47.7 (Android SDK para Android; Visual Studio 2022 con "Desarrollo para escritorio con C++" para Windows)

## Instrucciones de ejecución

### Backend FastAPI con Docker Compose (Windows, laboratorio local)

El backend se despliega desde `backend/` y **no** desde la raíz del repositorio. Requiere Docker Desktop activo. PostgreSQL puede ejecutarse en el equipo Windows y no se recrea desde este Compose.

```powershell
cd backend
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
# Editar .env PRIVADO con CAFETERIAS_JWT_SECRET y la configuracion necesaria.
# Para catalogo de demostracion: CATALOGO_DATA_SOURCE=demo.
# Para PostgreSQL real: CATALOGO_DATA_SOURCE=postgres y DATABASE_URL;
# agregar DATABASE_URL_AUTH y las conexiones restringidas de cada servicio.
# Dentro del contenedor, PostgreSQL en Windows se alcanza con host.docker.internal.
docker compose config --quiet
docker compose build api
docker compose up -d api
docker compose ps
Invoke-RestMethod http://127.0.0.1:8001/health
```

Swagger: <http://127.0.0.1:8001/docs>. La publicación es `127.0.0.1:8001` en Windows y `8000` en el contenedor. No publicar archivos `.env`, claves JWT o contraseñas; no usar `docker compose down -v` si se desea conservar el volumen `cafeterias-python_imagenes_productos`.

El modo `demo` sirve catálogo sintético; autenticación, pedidos, foros y operaciones administrativas requieren PostgreSQL con sus roles y variables de conexión. `GET /health` comprueba el proceso HTTP, no la salud de PostgreSQL. `GET /ready` verifica la conexión principal de catálogo en modo `postgres`; en modo `postgres_distribuido`, N0 y las tres conexiones de pedidos. No verifica MongoDB ni todas las cuentas de servicio.

Para cambiar las variables de entorno en el contenedor:

```powershell
docker compose up -d --force-recreate api
```

### Ejecución alternativa de FastAPI sin Docker

```powershell
cd backend
python -m pip install -e ".[dev]"
# Configurar las variables privadas necesarias en esta sesion de PowerShell.
python -m uvicorn cafeterias_api.main:app --reload --host 127.0.0.1 --port 8000
```

### Validación y configuración final de Python

Desde `backend/`, en Windows, crear el entorno virtual solo si todavía no existe:

```powershell
if (-not (Test-Path .venv)) { python -m venv .venv }
.\.venv\Scripts\Activate.ps1
python -m pip install -e ".[dev]"
python -m ruff check .
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60 -q
python -m bandit -r src/cafeterias_api -ll -ii
python -m pip_audit --local
```

Para el entorno local TLS previamente configurado, utilizar `docker compose -f compose.yaml -f compose.tls.yaml up -d --build api` y consultar `/ready` en el puerto 8001. El overlay requiere la CA local existente; no publicar certificados privados, secretos ni borrar volúmenes. El modo distribuido `CATALOGO_DATA_SOURCE=postgres_distribuido` requiere los DSN y configuración privada descritos en [INT-04](docs/integracion/integracion_postgresql_distribuido_int04.md). No sustituir esa configuración por datos demo para ocultar fallas.

[Resultados, cumplimiento y guía de cierre Python](docs/python/cierre_final_python.md).

### Flutter y MongoDB

Flutter web en el mismo equipo puede consumir FastAPI Docker mediante `http://127.0.0.1:8001` (su origen web debe estar autorizado en CORS). Si consume el Uvicorn directo de Windows, normalmente utilizará `http://127.0.0.1:8000`. En el emulador Android la dirección del anfitrión es distinta; un teléfono físico no puede acceder al puerto Docker ligado solo a loopback sin configurar una solución de red segura.

El entorno MongoDB analítico utiliza un archivo **independiente**: `backend/mongodb/compose.yaml` (proyecto `cafeterias-analitica`). La responsable de Ingeniería de Datos administra sus credenciales, contenedores y volúmenes. El Compose de FastAPI no inicia, recrea ni elimina MongoDB.

**Guía con arquitectura, pruebas, evidencias y límites:** [Despliegue de FastAPI mediante Docker](docs/python/docker_fastapi.md).

### Aplicación Flutter

La app está en `app_flutter/`. Sin `URL_API` usa los **datos de prueba** incluidos en la app; con `URL_API` consume la API FastAPI.

```bash
cd app_flutter
flutter pub get

# Modo de prueba (sin API)
flutter run -d chrome

# Con la API local (Uvicorn en el puerto 8000)
flutter run -d chrome --web-port 8080 --dart-define=URL_API=http://127.0.0.1:8000
flutter run -d windows --dart-define=URL_API=http://127.0.0.1:8000
flutter run --dart-define=URL_API=http://10.0.2.2:8000   # emulador Android
```

Para un teléfono Android conectado por USB, primero ejecutar `adb reverse tcp:8000 tcp:8000` y usar `URL_API=http://127.0.0.1:8000`. Flutter web debe usar un puerto autorizado en `CAFETERIAS_CORS_ORIGINS` (por ejemplo, 8080).

Cuentas de la versión de prueba (ficticias): `cliente@example.invalid`, `gestor@example.invalid` y `admin@example.invalid`, con la contraseña `contrasena-de-prueba`.

**Pruebas y compilación:**

```bash
flutter analyze
flutter test
flutter build web --release
flutter build apk --release
flutter build windows   # solo en Windows
```

El flujo `.github/workflows/flutter-web-pages.yml` ejecuta el análisis y las pruebas, compila la versión web y la publica en GitHub Pages al integrar cambios de `app_flutter/` en `main`.

**Versiones publicadas (datos de prueba):**
- Web: <https://equipo-09-integrador-uaa-2026.github.io/proyecto-integrador-cafeterias-uaa-7c/>
- APK de Android y ZIP de Windows: [Release v1.0.0](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/releases/tag/v1.0.0), con instrucciones de instalación.

**Documentación de Flutter:** [pruebas funcionales por plataforma](docs/flutter/pruebas_funcionales.md) y [recursos del dispositivo](docs/flutter/recursos_dispositivo.md).

## Flujo de trabajo en GitHub
- `main` solo recibe cambios mediante Pull Request revisado por otro integrante.
- Ramas: `feature/`, `fix/`, `docs/`, `test/`.
- Tareas y errores se registran como Issues con responsable y criterios de terminado.
- Commits con código asistido por IA indican al final: `IA: asistido` o `IA: generado y revisado`.

## Integrantes y responsabilidades
| Integrante | GitHub | Componente principal |
|---|---|---|
| Valeria Bernal Salcedo | @vabersal05 | Servicios Python |
| Valeria Paola Chávez Flores | @Valerroska | Aplicación Flutter |
| Vanessa Carolina Torres Rojas | @carii-tr | Ingeniería de Datos |
| Todas | @vabersal05 @Valerroska @carii-tr | Seguridad |

## Documentación
- [Bitácora de uso de IA](docs/bitacora_ia.md)
- [Registro de decisiones](docs/registro_decisiones.md)
- [Cierre técnico de Python](docs/python/cierre_final_python.md)
- [Cierre técnico de Seguridad](docs/seguridad/cierre_final_seguridad.md)