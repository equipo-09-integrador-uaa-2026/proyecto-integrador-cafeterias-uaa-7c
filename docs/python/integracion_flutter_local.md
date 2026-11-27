# Integración local Flutter–FastAPI

**Proyecto:** Cafeterías UAA
**Issues relacionados:** Python #85 y #76; Flutter #84; Ingeniería de Datos #80.

## API disponible

URL local de desarrollo: `http://127.0.0.1:8000` (cuando Flutter y FastAPI se ejecutan en la misma computadora).

| Método | Ruta | Propósito |
|---|---|---|
| GET | `/health` | Salud de la API |
| GET | `/api/v1/campus` | Listar campus |
| GET | `/api/v1/cafeterias` | Consultar cafeterías |
| GET | `/api/v1/establecimientos` | Consultar establecimientos |
| GET | `/api/v1/productos` | Consultar productos |
| GET | `/api/v1/categorias` | Consultar categorías (UUID y nombre) |
| POST | `/api/v1/auth/login` | Iniciar sesión y obtener JWT |
| POST | `/api/v1/pedidos` | Registrar pedido autenticado |
| GET | `/api/v1/pedidos/mios` | Listar pedidos propios |
| GET | `/api/v1/pedidos/{id_pedido}` | Consultar detalle e historial propio |
| PATCH | `/api/v1/admin/pedidos/{id_pedido}/estado` | Cambiar estado con permisos administrativos |

Existen además endpoints para administrar productos y menús bajo `/api/v1/admin`.

Los identificadores de cafeterías, establecimientos, productos, categorías y pedidos se representan mediante UUID al utilizar PostgreSQL. En las respuestas de pedidos, los importes se expresan como enteros en **centavos**.

## Ejecución local

Desde `backend`:

```powershell
python -m pip install -e ".[dev]"
$env:CAFETERIAS_CORS_ORIGINS = "http://localhost:8080"
python -m uvicorn cafeterias_api.main:app --reload
```

Desde `app_flutter`, en otra terminal:

```powershell
flutter run -d chrome --web-port 8080
```

Cada computadora que ejecute su propio backend puede utilizar `127.0.0.1:8000`. La base PostgreSQL de una integrante **no se sincroniza automáticamente** con la de otra.

## Selección de datos

- `CATALOGO_DATA_SOURCE=demo`: utiliza información sintética del catálogo en memoria.
- `CATALOGO_DATA_SOURCE=postgres`: exige `DATABASE_URL` con acceso de lectura a PostgreSQL.
- La autenticación y los pedidos **no** utilizan usuarios ni pedidos simulados en memoria: requieren una base PostgreSQL local y las conexiones que se indican abajo.

Para comenzar con una base vacía, se utiliza el esquema del proyecto `database/postgresql/crear_bd.sql`. Ese script está destinado a **bases nuevas**; no debe ejecutarse de nuevo sobre una base que ya contiene tablas y datos. Los datos sintéticos del catálogo pueden cargarse con `backend/examples/catalogo_postgresql_demo.sql` sobre un esquema compatible.

## Configuración de conexiones y seguridad

| Variable | Rol / valor | Función |
|---|---|---|
| `DATABASE_URL` | `cafeterias_api` | Lectura de catálogo en modo PostgreSQL |
| `DATABASE_URL_AUTH` | `cafeterias_auth` | Verificación de credenciales |
| `DATABASE_URL_PEDIDOS` | `cafeterias_pedidos` | Registro y consultas privadas de pedidos |
| `DATABASE_URL_WRITE` | `cafeterias_writer` | Administración de catálogo y cambios de estado |
| `CAFETERIAS_JWT_SECRET` | Secreto local de al menos 32 bytes | Firma y validación de JWT |
| `CAFETERIAS_CORS_ORIGINS` | `http://localhost:8080` | Origen autorizado de Flutter web |

Las variables de conexión se establecen en la **misma terminal de PowerShell desde la que se inicia Uvicorn**. Nunca se deben subir contraseñas, secretos, JWT ni cadenas de conexión completas a Git.

La configuración del rol `cafeterias_pedidos` y los privilegios para estados se reproduce mediante:

- `database/postgresql/seguridad/permisos_pedidos.sql`
- `database/postgresql/seguridad/permisos_estados_pedido.sql`

Ejecutar cada script como administrador en una base de desarrollo compatible. Los scripts de permisos no sustituyen la instalación del esquema, de las funciones ni del trigger de actualización de totales. Los roles y contraseñas de conexión deben prepararse por separado en cada computadora.

Para iniciar el servidor con una clave JWT de desarrollo, puede generarse una clave aleatoria en PowerShell, si no hay otra configurada:

```powershell
if (-not $env:CAFETERIAS_JWT_SECRET) {
    $env:CAFETERIAS_JWT_SECRET = python -c "import secrets; print(secrets.token_urlsafe(48))"
}
```

El origen `http://localhost:8080` debe coincidir exactamente con el origen mostrado por el navegador. `CAFETERIAS_CORS_ORIGINS` admite varios orígenes separados por comas. El backend no permite usar `*` para autorizar cualquier origen.

## Preparación de usuarios locales para probar login

El login utiliza PostgreSQL, hashes Argon2 y JWT con vigencia de 30 minutos. **El modo demo del catálogo no incorpora usuarios de login**.

### Requisitos

Se requiere `cafeterias_uaa_dev` con el esquema del proyecto y, para un gestor, el establecimiento ficticio con UUID `20000000-0000-4000-8000-000000000101`.

### Configurar conexión administrativa de preparación

Desde `backend`:

```powershell
$secreto = Read-Host "Contrasena local de postgres" -AsSecureString
$credencial = [pscredential]::new("postgres", $secreto)
$clave = [uri]::EscapeDataString(
    $credencial.GetNetworkCredential().Password
)

$env:DATABASE_URL_SETUP = "postgresql://postgres:${clave}@127.0.0.1:5432/cafeterias_uaa_dev"

Remove-Variable secreto, credencial, clave
```

Esta conexión administrativa se usa **exclusivamente** para preparar cuentas; no debe emplearse como `DATABASE_URL_AUTH`, `DATABASE_URL_PEDIDOS` ni `DATABASE_URL_WRITE`.

### Crear cuentas ficticias

Usuario general:

```powershell
python scripts/crear_usuario_dev.py
```

Gestor asociado al establecimiento DEMO:

```powershell
python scripts/crear_usuario_dev.py --gestor
```

El script solicita nombre ficticio, correo con sufijo `@example.invalid` y contraseña introducida de forma privada. Las cuentas se guardan solamente en el PostgreSQL local.

Elimina la conexión administrativa de preparación después de usarla:

```powershell
Remove-Item Env:DATABASE_URL_SETUP
```

### Comprobar login

En `http://127.0.0.1:8000/docs`, ejecutar `POST /api/v1/auth/login` con una cuenta creada localmente. Una contraseña correcta debe devolver HTTP 200 con un JWT; una incorrecta debe producir HTTP 401.

## Integración de pedidos con Flutter

**Documentación técnica:** [`pedidos_postgresql.md`](pedidos_postgresql.md).

Para registrar un pedido, el cliente debe obtener un JWT mediante login y enviarlo como token Bearer en `Authorization`. El cuerpo de la solicitud contiene únicamente el UUID del establecimiento, UUID y cantidades de productos y método de pago; **no** se envían `id_usuario`, precio ni total calculado por Flutter.

Ejemplo de `POST /api/v1/pedidos`:

```json
{
  "id_establecimiento": "20000000-0000-4000-8000-000000000101",
  "productos": [
    {
      "id_producto": "50000000-0000-4000-8000-000000000101",
      "cantidad": 2
    }
  ],
  "metodo_pago": "EFECTIVO"
}
```

- Las cantidades aceptadas son enteros entre 1 y 20 por producto; no se admiten duplicados ni carritos vacíos.
- El registro devuelve HTTP 201, `id_pedido`, `estado` y `total_centavos`.
- `GET /api/v1/pedidos/mios` devuelve hasta 100 pedidos recientes del usuario autenticado.
- `GET /api/v1/pedidos/{id_pedido}` devuelve datos generales, productos, subtotales e historial; un pedido ajeno devuelve HTTP 404.
- El gestor asignado al establecimiento (o el administrador general) puede utilizar `PATCH /api/v1/admin/pedidos/{id_pedido}/estado` con un cuerpo como `{"estado":"ACEPTADO"}`. Las transiciones inválidas se rechazan.

El carrito actual de Flutter permite introducir comentarios por producto, pero **todavía no se persisten** en PostgreSQL ni forman parte del contrato de registro. Vanessa está revisando la incorporación de ese campo en el Issue #80; no se deben enviar campos adicionales hasta que se actualice el esquema y la API.

## Limitaciones

- Las bases PostgreSQL locales no se sincronizan automáticamente; cada integrante debe preparar su esquema, permisos, datos y usuarios de prueba.
- Los datos sintéticos no son oficiales.
- Los pedidos y la autenticación requieren PostgreSQL; los endpoints de catálogo pueden utilizar datos demo.
- El módulo de pedidos está implementado y probado en Swagger, pero **la conexión real del carrito desde Flutter sigue pendiente de validación conjunta**.
- Los pagos son simulados; no se cobra dinero real. No hay registro público de cuentas.
- No se guardan todavía comentarios por producto ni personalizaciones individuales.
- Los pedidos carecen de paginación, idempotencia de solicitudes repetidas y automatización de no recogidos.
- Los endpoints de foros esperan la consolidación del esquema PostgreSQL del Issue #80. El cliente Flutter mantiene temporalmente datos de prueba en foros.
- Para intercambiar credenciales y tokens entre dispositivos se requiere HTTPS o un canal privado seguro. CORS por sí solo no cifra las comunicaciones.
