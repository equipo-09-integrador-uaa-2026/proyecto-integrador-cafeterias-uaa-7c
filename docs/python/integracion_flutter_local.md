# Integración local Flutter–FastAPI

**Proyecto:** Cafeterías UAA
**Issues relacionados:** Python #85 y Flutter #84

## API disponible

URL local de desarrollo: `http://127.0.0.1:8000`

Rutas principales:

- `GET /health`
- `GET /api/v1/campus`
- `GET /api/v1/cafeterias`
- `GET /api/v1/establecimientos`
- `GET /api/v1/productos`
- `GET /api/v1/categorias`
- `POST /api/v1/auth/login`
- Endpoints administrativos protegidos en `/api/v1/admin`

Los identificadores de cafeterías, establecimientos, productos y categorías se representan mediante UUID al utilizar PostgreSQL.

## Ejecución local

Desde `backend`:

```powershell
python -m pip install -e ".[dev]"
$env:CAFETERIAS_CORS_ORIGINS = "http://localhost:8080"
python -m uvicorn cafeterias_api.main:app --reload
```

Desde `app_flutter`:

```powershell
flutter run -d chrome --web-port 8080
```

Cada computadora que ejecute su propio backend puede utilizar `127.0.0.1:8000`.

## Selección de datos

`CATALOGO_DATA_SOURCE=demo` utiliza información sintética en memoria.

`CATALOGO_DATA_SOURCE=postgres` requiere `DATABASE_URL` con acceso de lectura a PostgreSQL.

Las credenciales no deben versionarse en Git.

## Autenticación

El login utiliza PostgreSQL mediante `DATABASE_URL_AUTH` y requiere `CAFETERIAS_JWT_SECRET`.

No existe actualmente un usuario de inicio de sesión integrado al modo demo.

La contraseña se verifica utilizando hashes Argon2. Los tokens JWT firmados tienen una duración de 30 minutos.

## Configuración CORS

El origen de Flutter web para desarrollo es `http://localhost:8080`.

La variable `CAFETERIAS_CORS_ORIGINS` permite configurar explícitamente otros orígenes autorizados cuando sea necesario.

La API no permite automáticamente todos los orígenes.

## Limitaciones

- Las bases PostgreSQL locales no se sincronizan automáticamente.
- Los datos sintéticos no son oficiales.
- Los pedidos y foros todavía están pendientes de integración.
- Las pruebas reales desde Flutter web requieren comprobar el cliente y el backend ejecutándose conjuntamente.
