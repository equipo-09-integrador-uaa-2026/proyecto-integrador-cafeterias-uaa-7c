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

## Preparación de usuarios locales para probar login

El inicio de sesión de Cafeterías UAA utiliza PostgreSQL, hashes Argon2 y tokens JWT firmados.

El modo de demostración del catálogo no incluye cuentas de inicio de sesión.

### Requisitos

Se necesita una base PostgreSQL local llamada `cafeterias_uaa_dev`, creada a partir del esquema del proyecto, y el establecimiento DEMO registrado si se desea crear una cuenta administradora.

Para preparar los datos sintéticos del catálogo se puede utilizar:

`backend/examples/catalogo_postgresql_demo.sql`

Este archivo debe ejecutarse únicamente sobre una base de desarrollo compatible.

### Configurar conexión de preparación

Desde PowerShell, en la carpeta `backend`:

```powershell
$secreto = Read-Host "Contrasena local de postgres" -AsSecureString
$credencial = [pscredential]::new("postgres", $secreto)
$clave = [uri]::EscapeDataString(
    $credencial.GetNetworkCredential().Password
)

$env:DATABASE_URL_SETUP = "postgresql://postgres:${clave}@127.0.0.1:5432/cafeterias_uaa_dev"

Remove-Variable secreto, credencial, clave
```

Esta conexión administrativa se utiliza exclusivamente para preparar las cuentas de desarrollo. No debe configurarse como conexión de FastAPI.

### Crear una cuenta de consumidor

```powershell
python scripts/crear_usuario_dev.py
```

El script solicitará nombre ficticio, correo terminado en `@example.invalid` y contraseña.

### Crear una cuenta de gestor

Antes debe existir el establecimiento DEMO con UUID:

`20000000-0000-4000-8000-000000000101`

Después:

```powershell
python scripts/crear_usuario_dev.py --gestor
```

El script asignará los roles de usuario general y administrador del establecimiento DEMO.

### Eliminar la conexión de preparación

```powershell
Remove-Item Env:DATABASE_URL_SETUP
```

### Configurar la API para login

La API requiere:

- `DATABASE_URL_AUTH`: conexión PostgreSQL mediante un rol autorizado para consultar credenciales.
- `CAFETERIAS_JWT_SECRET`: clave de firma con al menos 32 bytes.
- `CAFETERIAS_CORS_ORIGINS=http://localhost:8080`: origen permitido para Flutter web.

Las conexiones para catálogo y administración requieren además sus respectivas variables `DATABASE_URL` y `DATABASE_URL_WRITE`.

Las cuentas de conexión SQL y sus permisos deben configurarse en cada entorno. El esquema de tablas no crea automáticamente todas las cuentas de servicio.

### Comprobar el login

Iniciar:

```powershell
python -m uvicorn cafeterias_api.main:app --reload
```

Abrir `http://127.0.0.1:8000/docs` y ejecutar:

`POST /api/v1/auth/login`

Con credenciales correctas debe devolver HTTP 200 y un JWT con vencimiento de 30 minutos.

Con una contraseña incorrecta debe devolver HTTP 401.

### Seguridad y limitaciones

Las cuentas creadas son exclusivamente para desarrollo, no usuarios oficiales de la UAA.

Cada integrante debe preparar sus propias cuentas locales. No se deben versionar contraseñas, JWT, claves de firma ni cadenas de conexión.

La preparación requiere una base PostgreSQL compatible. Los usuarios almacenados en una computadora no aparecen automáticamente en las bases locales de otras integrantes.

Para enviar credenciales o tokens entre computadoras se debe utilizar HTTPS o un canal seguro.

Este script no representa un sistema de registro público ni sustituye los permisos administrativos de PostgreSQL.