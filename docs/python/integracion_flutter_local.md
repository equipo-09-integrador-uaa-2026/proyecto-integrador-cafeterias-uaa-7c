# Integración local Flutter–FastAPI

**Proyecto:** Cafeterías UAA
**Issues relacionados:** Python #85 y #76; Flutter #84 y #93 (FL-30); Ingeniería de Datos #80.

## API disponible

URL local de desarrollo: `http://127.0.0.1:8000` (cuando Flutter y FastAPI se ejecutan en la misma computadora).

**Estado de este documento:** contrato de API disponible para integración; las pruebas de interfaz Flutter con los foros siguen pendientes de coordinación con el equipo.

**Corte de integración (29/11/2026):** Flutter ya consume catálogo y realizó pruebas reales de login y panel según `/auth/me` (PR #87 y #100). Permanecen pendientes pruebas de extremo a extremo del carrito, pedidos, estados y consumo de los foros desde la interfaz. Esta distinción evita confundir la disponibilidad de endpoints FastAPI con pantallas Flutter integradas.

| Método | Ruta | Propósito |
|---|---|---|
| GET | `/health` | Salud de la API |
| GET | `/api/v1/campus` | Listar campus |
| GET | `/api/v1/cafeterias` | Consultar cafeterías |
| GET | `/api/v1/establecimientos` | Consultar establecimientos |
| GET | `/api/v1/productos` | Consultar productos |
| GET | `/api/v1/categorias` | Consultar categorías (UUID y nombre) |
| POST | `/api/v1/auth/login` | Iniciar sesión y obtener JWT |
| POST | `/api/v1/auth/registro` | Registrar una cuenta nueva con rol USUARIO_GENERAL (público) |
| GET | `/api/v1/auth/me` | Consultar perfil, roles y establecimientos activos administrables (JWT) |
| POST | `/api/v1/pedidos` | Registrar pedido autenticado |
| GET | `/api/v1/pedidos/mios` | Listar pedidos propios |
| GET | `/api/v1/pedidos/{id_pedido}` | Consultar detalle e historial propio |
| PATCH | `/api/v1/admin/pedidos/{id_pedido}/estado` | Cambiar estado con permisos administrativos |
| GET | `/api/v1/foros` | Listar foros disponibles (público) |
| GET | `/api/v1/foros/{id_foro}/preguntas` | Leer preguntas; `id_campus` opcional solo en el general (público) |
| POST | `/api/v1/foros/{id_foro}/preguntas` | Publicar pregunta (JWT) |
| GET | `/api/v1/preguntas/{id_pregunta}/respuestas` | Leer respuestas (público) |
| POST | `/api/v1/preguntas/{id_pregunta}/respuestas` | Responder con autorización administrativa (JWT) |
| GET | `/api/v1/admin/usuarios?correo=...` | Buscar una cuenta registrada (ADMIN_GENERAL) |
| GET | `/api/v1/admin/establecimientos/{id_establecimiento}/administradores` | Listar responsables del establecimiento |
| POST | `/api/v1/admin/establecimientos/{id_establecimiento}/administradores` | Asignar responsable (ADMIN_GENERAL) |
| DELETE | `/api/v1/admin/establecimientos/{id_establecimiento}/administradores/{id_usuario}` | Revocar responsable (ADMIN_GENERAL) |
| POST | `/api/v1/admin/establecimientos/{id_establecimiento}/productos/{id_producto}/imagen` | Subir imagen JPG, PNG o WebP con JWT |
| GET | `/media/productos/{nombre}` | Obtener imagen pública en WebP |

Existen además endpoints para administrar productos y menús bajo `/api/v1/admin`.

Los identificadores de cafeterías, establecimientos, productos, categorías, pedidos, foros, preguntas y respuestas se representan mediante UUID al utilizar PostgreSQL. En las respuestas de pedidos, los importes se expresan como enteros en **centavos**.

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
| `DATABASE_URL_REGISTRO` | `cafeterias_registro` | Registro público mediante función SQL restringida |
| `DATABASE_URL_PEDIDOS` | `cafeterias_pedidos` | Registro y consultas privadas de pedidos |
| `DATABASE_URL_WRITE` | `cafeterias_writer` | Administración de catálogo y cambios de estado |
| `DATABASE_URL_FOROS` | `cafeterias_foros` | Lectura pública de foros, preguntas y respuestas |
| `DATABASE_URL_FOROS_WRITE` | `cafeterias_foros_writer` | Publicaciones autenticadas de preguntas y respuestas |
| `CAFETERIAS_JWT_SECRET` | Secreto local de al menos 32 bytes | Firma y validación de JWT |
| `CAFETERIAS_CORS_ORIGINS` | `http://localhost:8080` | Origen autorizado de Flutter web |
| `DATABASE_URL_RESPONSABLES` | `cafeterias_responsables` | Gestión restringida de responsables de establecimientos |

Las variables de conexión se establecen en la **misma terminal de PowerShell desde la que se inicia Uvicorn**. Nunca se deben subir contraseñas, secretos, JWT ni cadenas de conexión completas a Git.

La configuración de roles y privilegios de pedidos, perfil y foros se reproduce mediante:

- `database/postgresql/seguridad/permisos_pedidos.sql`
- `database/postgresql/seguridad/permisos_estados_pedido.sql`
- `database/postgresql/seguridad/permisos_perfil_usuario.sql`
- `database/postgresql/seguridad/permisos_foros.sql`
- `database/postgresql/seguridad/permisos_publicaciones_foros.sql`
- `database/postgresql/seguridad/permisos_registro_usuarios.sql`
- `database/postgresql/seguridad/permisos_responsables.sql`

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

Esta conexión administrativa se usa **exclusivamente** para preparar cuentas; no debe emplearse como ninguna de las conexiones de la API (`DATABASE_URL_AUTH`, `DATABASE_URL_PEDIDOS`, `DATABASE_URL_WRITE`, `DATABASE_URL_FOROS` o `DATABASE_URL_FOROS_WRITE`).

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

### Comprobar login y perfil

En `http://127.0.0.1:8000/docs`, ejecutar `POST /api/v1/auth/login` con una cuenta creada localmente. Una contraseña correcta debe devolver HTTP 200 con un JWT; una incorrecta debe producir HTTP 401.

Para el control visual del panel FL-30, solicitar `GET /api/v1/auth/me` con `Authorization: Bearer <token>`. La respuesta incluye `id_usuario` (UUID), `nombre`, `roles` (nombres como `USUARIO_GENERAL` y `ADMIN_ESTABLECIMIENTO`) y `establecimientos` (UUID de establecimientos activos que puede administrar).

La respuesta de `/auth/me` no incluye hashes, contraseñas ni el token. El rol de Flutter solo controla la **visibilidad** del panel: las operaciones de administración siguen verificando permisos en FastAPI/PostgreSQL. Sin JWT válido corresponde HTTP 401.

## Registro público de usuarios desde Flutter

**Implementación Python:** Issue #116.

**Documentación completa:** [Registro de usuarios con PostgreSQL](registro_usuarios_postgresql.md).

El backend dispone de `POST /api/v1/auth/registro`, que permite crear cuentas de consumidores sin iniciar sesión previamente.

### Solicitud

```json
{
  "nombre": "Usuario DEMO",
  "correo": "usuario.demo@example.invalid",
  "contrasena": "ContrasenaDeEjemplo123!",
  "id_campus_origen": 1
}
```

`id_campus_origen` es opcional y admite `null`.

El nombre se normaliza, el correo se convierte a minúsculas y la contraseña debe tener entre 12 y 128 caracteres.

Flutter no debe enviar el hash de contraseña, el identificador del usuario ni roles administrativos.

### Respuesta HTTP 201

```json
{
  "id_usuario": "3033e504-fff9-4337-ad7a-d1e4ef32d0cf",
  "nombre": "Usuario DEMO",
  "correo": "usuario.demo@example.invalid"
}
```

El UUID del ejemplo es ilustrativo.

La respuesta no contiene contraseña, hash ni JWT.

### Errores

- HTTP 409: correo ya registrado.
- HTTP 422: datos inválidos, campos no permitidos o campus inexistente.
- HTTP 500: error interno no esperado.

Las validaciones HTTP 422 no deben exponer los valores originales de las contraseñas.

### Integración requerida en Flutter

1. Crear una pantalla de registro con nombre, correo, contraseña, confirmación de contraseña y campus opcional.
2. Validar que las dos contraseñas coincidan antes de enviar la solicitud.
3. Enviar el JSON mediante POST a `/api/v1/auth/registro`.
4. Mostrar los errores 409 y 422 mediante mensajes comprensibles.
5. Después de recibir HTTP 201, dirigir al usuario a la pantalla de inicio de sesión.
6. Reutilizar `/api/v1/auth/login` y `/api/v1/auth/me` para obtener la sesión y los permisos.

La confirmación de contraseña es una validación de Flutter: no se envía al backend.

Todas las cuentas registradas públicamente reciben únicamente `USUARIO_GENERAL`.

El usuario no puede elegir su rol. La creación inicial del administrador general y la gestión de responsables de establecimientos están implementadas y probadas localmente en el backend Python mediante el Issue #124. La integración de las pantallas Flutter correspondientes sigue pendiente de validación con el equipo.

### Estado de integración

FastAPI y PostgreSQL fueron validados localmente mediante Swagger.

Se verificó el registro (201), inicio de sesión (200), consulta de perfil (200), rechazo de correo duplicado (409), rechazo de campos administrativos (422) y rollback por campus inexistente.

La pantalla de registro de Flutter y su prueba extremo a extremo siguen pendientes de implementación por la responsable de móvil.

El registro público no debe exponerse en producción sin HTTPS, protección contra abuso y revisión de seguridad.

## Administración de responsables de establecimientos desde Flutter

**Implementación backend:** Python Issue #124.
**Documentación técnica:** [`administracion_responsables.md`](administracion_responsables.md).

Se dispone de cuatro endpoints para la administración de responsables. Estas rutas requieren `Authorization: Bearer <JWT>` y un usuario cuyo rol **actual** en PostgreSQL sea `ADMIN_GENERAL`. No se puede otorgar el rol `ADMIN_GENERAL` desde Flutter ni mediante el registro público.

| Método | Endpoint | Respuesta |
|---|---|---|
| GET | `/api/v1/admin/usuarios?correo=usuario@example.invalid` | 200: usuario encontrado; 404: no encontrado. |
| GET | `/api/v1/admin/establecimientos/{id_establecimiento}/administradores` | 200: lista de responsables, posiblemente vacía. |
| POST | `/api/v1/admin/establecimientos/{id_establecimiento}/administradores` | 201: responsable asignado; 409: duplicado o máximo tres. |
| DELETE | `/api/v1/admin/establecimientos/{id_establecimiento}/administradores/{id_usuario}` | 204: asignación revocada; 404: asociación inexistente. |

### Ejemplo de búsqueda

`GET /api/v1/admin/usuarios?correo=responsable.demo.124@example.invalid`

Respuesta HTTP 200:

```json
{
  "id_usuario": "28f38e4b-1c88-43f3-b005-7379bf2f4c4e",
  "nombre": "Responsable DEMO 124",
  "correo": "responsable.demo.124@example.invalid"
}
```

### Ejemplo de asignación

El UUID del establecimiento aparece en el catálogo PostgreSQL y debe elegirse de la lista real de establecimientos activos. Ejemplo de laboratorio: `20000000-0000-4000-8000-000000000101`.

`POST /api/v1/admin/establecimientos/20000000-0000-4000-8000-000000000101/administradores`

Cuerpo:

```json
{
  "id_usuario": "28f38e4b-1c88-43f3-b005-7379bf2f4c4e"
}
```

Respuesta HTTP 201:

```json
{
  "id_usuario": "28f38e4b-1c88-43f3-b005-7379bf2f4c4e",
  "nombre": "Responsable DEMO 124",
  "correo": "responsable.demo.124@example.invalid",
  "id_establecimiento": "20000000-0000-4000-8000-000000000101"
}
```

El backend fija internamente `ADMIN_ESTABLECIMIENTO` (`id_rol=2`); **Flutter no envía `id_rol`, `asignado_por`, contraseñas ni hashes**. El actor se obtiene del JWT validado y PostgreSQL revalida que tenga rol 3.

### Listado y revocación

Para mostrar responsables, consumir `GET /api/v1/admin/establecimientos/{id_establecimiento}/administradores`. Devuelve una lista con objetos del mismo formato del POST. Después de revocar mediante `DELETE /api/v1/admin/establecimientos/{id_establecimiento}/administradores/{id_usuario}`, la respuesta correcta es HTTP 204 sin cuerpo.

Si una cuenta administra más de un establecimiento, revocar una asociación **no** retira las demás. El rol `ADMIN_ESTABLECIMIENTO` desaparece cuando ya no quedan establecimientos asignados.

### Errores y acciones en Flutter

| Código | Acción recomendada en la interfaz |
|---:|---|
| 401 | Solicitar nueva autenticación. |
| 403 | Ocultar/bloquear la acción y refrescar `/api/v1/auth/me`. |
| 404 | Informar que usuario/establecimiento/asignación no existe o ya fue retirada. |
| 409 | Mostrar duplicado o máximo tres responsables; actualizar el listado. |
| 422 | Solicitar corrección de UUID o datos enviados. |
| 503 | Indicar indisponibilidad temporal y ofrecer reintento controlado. |

Se deben refrescar las listas tras asignar/revocar y volver a consultar `/api/v1/auth/me` al actualizar la sesión del usuario afectado. El panel se muestra solo para `ADMIN_GENERAL`, pero su visibilidad en Flutter **no** sustituye la autorización en el backend.

### Estado y límites

FastAPI, PostgreSQL y Swagger se validaron localmente con cuentas sintéticas. **La pantalla Flutter de administración y su prueba extremo a extremo quedan pendientes de coordinación con la responsable móvil.** Nunca incluir usuarios SQL, `DATABASE_URL_RESPONSABLES`, claves JWT ni contraseñas en el cliente Flutter. Antes de producción se requieren HTTPS, gestión segura de secretos y protección contra abuso.

## Subida de imágenes de productos desde Flutter

**Backend Python:** Issue #138. **Flutter:** Issue #135 (FL-24/FL-25).
**Documentación técnica:** [`imagenes_producto_postgresql.md`](imagenes_producto_postgresql.md).

El gestor autenticado puede elegir una imagen y subirla mediante:

`POST /api/v1/admin/establecimientos/{id_establecimiento}/productos/{id_producto}/imagen`

- **Autorización:** `Authorization: Bearer <JWT>`; requiere permiso vigente para administrar el establecimiento.
- **Formato de solicitud:** `multipart/form-data` con un archivo en el campo exacto **`imagen`**; no enviar JSON ni bytes base64.
- **Formatos:** JPG/JPEG, PNG o WebP (el backend comprueba contenido y MIME).
- **Tamaño:** hasta 2 MiB por archivo; dimensiones y animaciones también restringidas.
- **Éxito:** HTTP 200, por ejemplo:

```json
{
  "imagen_url": "/media/productos/<nombre-generado>.webp"
}
```

La ruta es relativa **al origen de FastAPI**, no al origen web de Flutter. Si `apiBaseUrl = http://127.0.0.1:8000`, mostrar con `apiBaseUrl + imagen_url`. La descarga `GET /media/productos/{nombre}` es pública y devuelve `image/webp`. Se verificaron HTTP 200 y CORS con `Origin: http://localhost:8080` en la prueba local.

| HTTP | Acción recomendada en Flutter |
|---|---|
| 200 | Guardar URL recibida y actualizar imagen visible |
| 401 | Solicitar nueva sesión |
| 403 | Mostrar que no tiene permiso |
| 404 | Indicar producto inexistente/ajeno/compartido; refrescar catálogo |
| 413 | Avisar límite de 2 MiB |
| 415 | Indicar formato o contenido no permitido |
| 422 | Corregir identificadores, archivo faltante, dimensiones o animación |
| 503 | Mostrar indisponibilidad temporal y permitir reintento controlado |

El campo `imagen_url` está en `producto`, no en `menu`. Un producto compartido entre establecimientos no puede cambiar su imagen mediante esta ruta. El PUT de edición general también acepta `imagen_url`, por lo que **si se envía después de subir la imagen, debe conservar la nueva ruta y no sobrescribirla con `null`**. Recomendación: primero guardar el formulario de datos, después subir la imagen.

**Condiciones locales:** FastAPI con `DATABASE_URL_WRITE`, autenticación y JWT configurados; `CAFETERIAS_CORS_ORIGINS` contiene `http://localhost:8080` para Flutter web. La carpeta local de imágenes no se sincroniza automáticamente entre computadoras, y `127.0.0.1` en un teléfono apunta al teléfono, no a la PC. La prueba extremo a extremo desde Flutter queda pendiente de la responsable de móvil.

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
      "cantidad": 2,
      "comentario": "Sin cebolla y sin salsa"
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

El campo `comentario` es opcional por **línea de producto** (no por cada unidad), admite hasta 500 caracteres y se normaliza: un texto vacío o solo con espacios se almacena como `NULL`. La columna `detalle_pedido.comentario` y la API ya admiten esta funcionalidad; la prueba completa desde el carrito Flutter debe validarse conjuntamente.

## Integración de foros con Flutter

**Documentación técnica:** [`foros_postgresql.md`](foros_postgresql.md).

La base PostgreSQL consolidada utiliza las entidades `foro`, `pregunta` y `respuesta`; ya no existe la antigua tabla FAQ. Hay un foro **general** (`id_establecimiento: null`) y un foro por establecimiento. Un foro particular representa un establecimiento específico, no una cafetería completa.

### Contrato de lectura

1. `GET /api/v1/foros`: devuelve `id_foro`, `id_establecimiento`, `nombre_establecimiento` e `id_campus`. El foro general tiene los tres últimos campos en `null`.
2. `GET /api/v1/foros/{id_foro}/preguntas`: devuelve una lista de preguntas con `id_pregunta`, `id_foro`, `id_usuario`, `autor`, `id_campus`, `contenido`, `fecha_creacion`. En foro general se puede filtrar por `?id_campus=1`; en el particular está prohibido filtrar por campus.
3. `GET /api/v1/preguntas/{id_pregunta}/respuestas`: devuelve respuestas con `id_respuesta`, `id_pregunta`, `id_usuario`, `autor`, `contenido`, `fecha_creacion`.

Las tres consultas son públicas: no requieren iniciar sesión. Devuelven HTTP 200 y una lista (posiblemente vacía); un foro o pregunta inexistente devuelve HTTP 404. Los listados de preguntas y respuestas tienen límite de 100 filas, sin paginación.

### Publicación autenticada

Para publicar, Flutter debe iniciar sesión y enviar el JWT mediante `Authorization: Bearer <token>`. El autor se obtiene del token en FastAPI; **no** se envía `id_usuario` en el cuerpo JSON.

Pregunta en foro general:

```json
{
  "contenido": "¿Qué opciones vegetarianas hay esta semana?",
  "id_campus": 1
}
```

Pregunta en foro de establecimiento (sin campus):

```json
{
  "contenido": "¿A qué hora comienzan los desayunos?"
}
```

Respuesta de un gestor autorizado:

```json
{
  "contenido": "Los desayunos comienzan a las 8:00 (ejemplo de prueba)."
}
```

Los endpoints POST devuelven HTTP 201 con identificadores UUID y fecha. `contenido` admite un máximo de 2000 caracteres; se eliminan espacios extremos, y textos vacíos o tipos incorrectos se rechazan con HTTP 422.

**Política inicial de respuestas:** en el foro general solo responde `ADMIN_GENERAL`; en el particular responde `ADMIN_GENERAL` o un `ADMIN_ESTABLECIMIENTO` asignado al establecimiento activo. Los usuarios autenticados pueden **preguntar**; el usuario general no puede **responder** bajo esta política. Operaciones no autorizadas devuelven HTTP 403 y JWT ausente o inválido HTTP 401.

### Adaptación necesaria del cliente Flutter

En `main` se observó que `app_flutter/lib/modelos/pregunta.dart` utiliza `int idPregunta` y objetos simulados con `autor`, `texto` y `respuestas` anidadas. El backend utiliza **UUID como cadenas JSON** y devuelve preguntas y respuestas por endpoints separados. La integración requerirá actualizar el modelo, el repositorio API, las conversiones JSON y las pantallas. La existencia de los endpoints no implica que esa integración Flutter ya se haya probado.

## Limitaciones y notas de seguridad

- Cada integrante debe preparar su esquema, roles, permisos, cuentas y datos locales de PostgreSQL; no se sincronizan automáticamente.
- Las pruebas y ejemplos usan datos sintéticos, no información oficial de la UAA.
- Las operaciones de autenticación, pedidos y foros requieren PostgreSQL. Solo algunas consultas de catálogo soportan datos demo.
- El pago es simulado; no hay cobros reales. El registro público está implementado y probado en el backend local, pero su pantalla Flutter y los controles requeridos para producción siguen pendientes.
- Pedidos: sin paginación, idempotencia de reintentos ni marcado automático `NO_RECOGIDO`.
- Foros: sin edición, eliminación, moderación, paginación ni control de frecuencia de publicaciones; la política de respuestas debe validarse con el equipo antes de producción.
- Los nombres de autores se exponen en las consultas públicas de foros; el equipo debe decidir cómo gestionar privacidad y moderación si incorpora cuentas reales.
- La lectura de foros usa `cafeterias_foros` (solo lectura) y la publicación usa `cafeterias_foros_writer` (INSERT por columnas); ninguna de las dos conexiones debe utilizar la cuenta `postgres` de administración.
- CORS no cifra las comunicaciones: el uso de JWT con equipos remotos requiere HTTPS o un canal protegido.
- Las pruebas de integración de Flutter con el backend de pedidos y foros deben verificarse conjuntamente antes de declarar el flujo multiplataforma completado.
