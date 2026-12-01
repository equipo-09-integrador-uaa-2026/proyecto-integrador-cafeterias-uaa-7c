# Administración de responsables de establecimientos — FastAPI y PostgreSQL

**Proyecto:** Cafeterías Universitarias UAA
**Issue:** [#124](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/issues/124)
**Rama:** `feature/python-administracion-responsables`
**Responsable de Python:** Valeria Bernal Salcedo
**Fecha de validación inicial:** 30/11/2026
**Entorno:** Windows, Python 3.14.7, PostgreSQL 18.7, FastAPI/Uvicorn y Swagger; datos sintéticos en `cafeterias_uaa_dev`.

## 1. Objetivo y alcance

Crear una cuenta inicial `ADMIN_GENERAL` en un procedimiento controlado y añadir a la API operaciones para buscar usuarios previamente registrados, consultar responsables, asignar permisos de administración de establecimientos y revocar una asignación concreta. La API de registro público del Issue #116 sigue asignando únicamente `USUARIO_GENERAL`.

La implementación reutiliza `usuario`, `rol`, `usuario_rol`, `usuario_establecimiento` e `historial_roles`, sin ejecutar de nuevo `crear_bd.sql` ni recrear el esquema. Se conserva el trigger `trg_validar_limite_administradores` que limita a tres responsables por establecimiento.

**Alcance demostrado por la responsable:** ejecución de las pruebas automatizadas y flujo de asignación/revocación local en Swagger y PostgreSQL. **No equivale a despliegue productivo ni a integración comprobada de la pantalla Flutter.** Las pruebas específicas de límite de tres, concurrencia y conservación de un segundo establecimiento se deben respaldar con evidencia identificable; su resultado no se infiere de las 422 pruebas automatizadas.

## 2. Modelo de autorización

| Rol | Código | Origen / atribuciones |
|---|---:|---|
| `USUARIO_GENERAL` | 1 | Registro público; no administra usuarios ni establecimientos. |
| `ADMIN_ESTABLECIMIENTO` | 2 | Lo concede el administrador general; opera solamente sobre establecimientos activos asociados a su cuenta. |
| `ADMIN_GENERAL` | 3 | Cuenta preparada fuera de Flutter; puede administrar responsables. |

La autenticación verifica JWT firmado y extrae `sub` como UUID mediante `obtener_usuario_autenticado`. El **actor no proviene del cuerpo JSON**. La función PostgreSQL vuelve a verificar en `usuario_rol` que el actor tenga el rol 3 vigente al ejecutar la operación.

La ruta administrativa nunca recibe `id_rol` ni `asignado_por` del cliente. La búsqueda por correo es exacta y devuelve solamente identificador, nombre y correo. El hash de contraseña no se expone.

**Dependencia de confianza:** las funciones SQL reciben un parámetro `p_actor` y no validan por sí mismas la firma JWT. Por tanto, el modelo depende de que `DATABASE_URL_RESPONSABLES` permanezca únicamente del lado del servidor, protegida por controles de acceso y secreto no versionado. Si la credencial técnica fuera expuesta, quien la posea podría suministrar el UUID de un administrador existente. Esta limitación requiere análisis antes de producción.

## 3. Componentes y archivos

| Archivo | Responsabilidad |
|---|---|
| `backend/scripts/crear_admin_general_inicial.py` | Inicialización controlada de la primera cuenta administrativa en la base local de desarrollo. |
| `database/postgresql/seguridad/permisos_responsables.sql` | Cuentas técnicas, privilegios restringidos y funciones SQL. |
| `backend/src/cafeterias_api/schemas/responsables.py` | Esquemas Pydantic de solicitud y respuesta. |
| `backend/src/cafeterias_api/repositories/responsables.py` | Llamadas parametrizadas a funciones PostgreSQL. |
| `backend/src/cafeterias_api/services/responsables.py` | Servicio POO y contrato del repositorio. |
| `backend/src/cafeterias_api/routers/responsables.py` | Cuatro endpoints protegidos y conversión de errores. |
| `backend/src/cafeterias_api/dependencies.py` | Factoría del servicio mediante `DATABASE_URL_RESPONSABLES`. |
| `backend/src/cafeterias_api/main.py` | Registro del router. |
| `backend/src/cafeterias_api/security/auditoria.py` | Eventos y operaciones auditadas. |
| `backend/src/cafeterias_api/security/manejadores_auditoria.py` | Auditoría de solicitudes con validación rechazada. |

### 3.1. Inicialización del administrador general

El script `crear_admin_general_inicial.py` utiliza `DATABASE_URL_SETUP` únicamente durante la preparación local y admite la base `cafeterias_uaa_dev` y conexión local con la cuenta administrativa `postgres`. Solicita nombre, correo ficticio `@example.invalid`, contraseña oculta y confirmación. Aplica hash Argon2id, inserta `usuario`, asigna los roles 1 y 3 y registra ambas asignaciones en `historial_roles` dentro de una sola transacción. Un bloqueo transaccional y una comprobación de cuenta administrativa previamente inicializada previenen una segunda creación por este procedimiento.

No existe un endpoint público que permita obtener el rol 3. El script no está diseñado como instalador general de producción; la provisión, recuperación y rotación de credenciales requieren un procedimiento formal.

### 3.2. Funciones y privilegios PostgreSQL

La cuenta `cafeterias_responsables` (`LOGIN`, `NOINHERIT`) dispone de `EXECUTE` únicamente sobre las cuatro funciones públicas necesarias. `cafeterias_responsables_owner` es un rol técnico `NOLOGIN` propietario de las funciones `SECURITY DEFINER` y recibe permisos limitados sobre las tablas relevantes.

| Función PostgreSQL | Uso |
|---|---|
| `_exigir_admin_general(uuid)` | Comprobación interna del rol 3 actual. **No** concedida a `cafeterias_responsables`. |
| `buscar_usuario_responsable(uuid,text)` | Búsqueda exacta por correo. |
| `listar_responsables(uuid,uuid)` | Lista de responsables de un establecimiento. |
| `asignar_responsable(uuid,uuid,uuid)` | Alta de relación usuario–establecimiento; asigna rol 2 solo si hace falta. |
| `revocar_responsable(uuid,uuid,uuid)` | Baja de relación; retira rol 2 solo si no quedan otras relaciones. |

Las operaciones están parametrizadas desde psycopg. Para serializar altas y bajas de un mismo usuario se utiliza un bloqueo asesor transaccional; el trigger vigente limita a tres responsables por establecimiento y evita que se complete una cuarta inserción. Un error de SQL aborta la transacción para no dejar asignaciones parciales.

Durante la primera integración real se revisó una ambigüedad de PL/pgSQL en `ON CONFLICT (id_usuario,id_rol)` y se utilizó `ON CONFLICT DO NOTHING` en la versión corregida de `asignar_responsable`, seguida de la repetición de pruebas reales.

### 3.3. Semántica del historial

`historial_roles` registra el alta de **rol 2** cuando aparece por primera vez y `REVOCADO` cuando desaparece la última asociación. Si un gestor administra dos establecimientos, revocar uno no genera `REVOCADO` de rol 2 porque todavía conserva dicho rol. La tabla actual no guarda `id_establecimiento` en cada cambio; la auditoría estructurada de FastAPI registra la operación y el actor, pero no el establecimiento de destino. Si se necesita trazabilidad histórica de cada asociación individual, se requiere una tabla/evento específico coordinado con Ingeniería de Datos.

## 4. Contrato API para Flutter

**Prefijo:** `/api/v1/admin`. **Autenticación:** `Authorization: Bearer <JWT>`. **Autorización:** rol `ADMIN_GENERAL` actual en PostgreSQL.

| Método | Ruta | Resultado exitoso |
|---|---|---|
| `GET` | `/usuarios?correo=...` | HTTP 200, objeto de usuario mínimo. |
| `GET` | `/establecimientos/{id_establecimiento}/administradores` | HTTP 200, lista (puede ser vacía). |
| `POST` | `/establecimientos/{id_establecimiento}/administradores` | HTTP 201, objeto del responsable asignado. |
| `DELETE` | `/establecimientos/{id_establecimiento}/administradores/{id_usuario}` | HTTP 204, sin cuerpo. |

**POST, ejemplo de cuerpo:**

```json
{
  "id_usuario": "28f38e4b-1c88-43f3-b005-7379bf2f4c4e"
}
```

**Respuesta de asignación, ejemplo:**

```json
{
  "id_usuario": "28f38e4b-1c88-43f3-b005-7379bf2f4c4e",
  "nombre": "Responsable DEMO 124",
  "correo": "responsable.demo.124@example.invalid",
  "id_establecimiento": "20000000-0000-4000-8000-000000000101"
}
```

Los UUID son identificadores de pruebas locales y no identificadores de establecimientos oficiales. La ruta de búsqueda no revela `password_hash`, roles ni contraseñas.

### 4.1. Errores

| Código | Caso |
|---:|---|
| **401** | JWT ausente, inválido o caducado. |
| **403** | El actor autenticado no tiene rol `ADMIN_GENERAL`. |
| **404** | Usuario, establecimiento o asignación no encontrados, según endpoint. |
| **409** | Asignación duplicada o límite de tres responsables alcanzado. |
| **422** | UUID o cuerpo inválido, campo prohibido, o regla de negocio rechazada por SQL. |
| **503** | Conexión/operación de PostgreSQL temporalmente no disponible o conflicto de transacción. |
| **500** | Falla inesperada; respuesta genérica sin detalle interno. |

El backend no garantiza idempotencia HTTP del POST/DELETE: repetir una asignación efectiva produce 409 y repetir una revocación efectiva produce 404. Flutter debe actualizar el estado mostrado tras las operaciones y tratar estos conflictos explícitamente.

### 4.2. Integración de pantallas Flutter (pendiente de validación E2E)

1. Después del login, consultar `/api/v1/auth/me` para mostrar el panel solo si `roles` contiene `ADMIN_GENERAL`.
2. Permitir seleccionar un establecimiento activo y buscar una cuenta existente por correo exacto.
3. Enviar el `id_usuario` obtenido al POST; listar responsables después de la asignación.
4. Revocar con DELETE y actualizar la lista. Mostrar errores 401/403/404/409/422/503 sin mostrar detalles internos.
5. Volver a consultar `/auth/me` tras cambios de permisos al volver a la sesión del usuario afectado.
6. No almacenar contraseñas de administrador, secretos JWT ni cadenas de conexión SQL dentro de Flutter.

La ocultación visual de la pantalla no sustituye la comprobación de autorización del backend.

## 5. Ejecución local y configuración

1. Utilizar una base de desarrollo compatible con el esquema vigente; **no volver a ejecutar `crear_bd.sql`** en una base con datos.
2. Aplicar `database/postgresql/seguridad/permisos_responsables.sql` como administrador en la base de desarrollo. El script está protegido por una comprobación de nombre de base.
3. Establecer mediante `\password cafeterias_responsables` una contraseña independiente, no versionada.
4. Configurar `DATABASE_URL_RESPONSABLES` en el entorno de la terminal que arranca Uvicorn. Conservar `DATABASE_URL_AUTH`, `CAFETERIAS_JWT_SECRET` y conexiones de catálogo/registro según los endpoints que se prueben. No compartir las URLs completas.
5. Ejecutar `python -m uvicorn cafeterias_api.main:app --reload --host 127.0.0.1 --port 8000` para las pruebas locales; abrir `/docs`.
6. Usar únicamente cuentas y establecimientos sintéticos. El backend debe ejecutarse en el servidor de API y mantener privado el usuario SQL de responsables.

## 6. Verificaciones y evidencias

### 6.1. Automatizadas confirmadas

Desde `backend`:

```powershell
python -m ruff check .
python -m pytest -q
```

**Último resultado reportado (Issue #124):** Ruff aprobado; **422 pruebas aprobadas**, una advertencia de deprecación en Starlette/httpx. Incluye 16 casos para bootstrap, 6 casos de esquemas, 8 de repositorio/servicio y 28 de router HTTP. Las pruebas HTTP usan un servicio simulado; no sustituyen las pruebas reales contra PostgreSQL.

**Por registrar antes del PR:** ejecución actual de pytest con cobertura y resultado numérico, análisis Bandit, pip-audit, revisión de los casos negativos SQL y GitHub Actions.

### 6.2. Integración real comunicada por la responsable

Se validó mediante Swagger el flujo de cuenta administrativa, búsqueda de usuario, asignación, consulta del perfil con permisos nuevos, rechazo de operaciones no autorizadas y revocación. La primera ejecución del POST devolvió HTTP 500 y se ajustó el SQL por una ambigüedad de nombres. Tras la corrección, la responsable informó que las pruebas de Swagger terminaron correctamente. Las evidencias permiten documentar con precisión los códigos HTTP y las operaciones reproducidas, sin incluir tokens.

**Casos específicos por respaldar con capturas o consulta de recuento antes de declarar aceptación exhaustiva:** cuarta asignación rechazada sin alta parcial, autorización con gestor que mantiene otro establecimiento, concurrencia y auditoría del destino individual.

### 6.3. Evidencias

Directorio: `docs/python/evidencias_python/responsables/`.

Nombres sugeridos si existen capturas reales: `01_registro_usuario.png`, `02_perfil_usuario_general.png`, `03_busqueda_usuario.png`, `04_asignacion_201.png`, `05_responsables_listado.png`, `06_asignacion_duplicada_409.png`, `07_perfil_admin_establecimiento.png`, `08_acceso_denegado_403.png`, `09_revocacion_204.png`, `10_perfil_despues_revocacion.png`, `11_historial_roles_postgresql.png`, `12_limite_tres_responsables.png`, `13_cuarta_asignacion_rechazada_409.png`, `14_responsable_dos_establecimientos.png`, `15_revocacion_parcial.png` y `16_revocacion_total.png`.

Conservar **solo las capturas obtenidas realmente**, recortadas para no incluir JWT, cabeceras `Authorization`, contraseñas, secretos, URLs con credenciales ni información personal real.

## 7. Revisión de seguridad y limitaciones

- **Separación de secretos:** `DATABASE_URL_SETUP` solo para inicialización local; `DATABASE_URL_REGISTRO` solo para registro general; `DATABASE_URL_RESPONSABLES` solo en el servidor FastAPI. Nunca insertar estas URLs en Flutter ni Git.
- **Privilegios mínimos:** la cuenta SQL API no recibe INSERT/DELETE directo sobre tablas administrativas, no accede a `password_hash` y no ejecuta `_exigir_admin_general` de forma directa.
- **Identidad vigente:** los JWT verifican `sub`, firma, emisor, audiencia y expiración; cada función vuelve a consultar rol 3 actual. Un JWT por sí solo no concede rol administrativo.
- **Atomicidad:** falla del trigger o inserciones posteriores deben causar rollback de asignación y rol.
- **Integridad:** controlar concurrencia de asignaciones, límite de tres y revocación parcial; el trigger existente usa una actualización sin cambiar el valor `activo` de `establecimiento` para serializar altas.
- **Auditoría:** los eventos de Python contienen tipo de operación y actor; el historial de roles no identifica el establecimiento. No afirmar trazabilidad individual completa sin ampliar el registro.
- **Protección pendiente de producción:** HTTPS obligatorio, rotación y gestión centralizada de secretos, controles de frecuencia en búsqueda/administración, procedimiento de recuperación del administrador inicial, revisión de permisos de despliegue, pruebas de concurrencia y observabilidad. La cuenta SQL técnica no verifica criptográficamente `p_actor` por sí sola.
- **Despliegue multiinstancia:** base, roles y permisos deben prepararse en cada entorno; la base local de una integrante no se sincroniza automáticamente con la de otra.

## 8. Coordinación y trazabilidad

**Python:** mantener contrato y tests en rama `feature/python-administracion-responsables`, preparar PR con `Closes #124` únicamente después de las verificaciones y revisión.

**Ingeniería de Datos:** revisar `permisos_responsables.sql`, trigger de máximo tres, condiciones de concurrencia y necesidad de historial por establecimiento.

**Flutter:** consumir contrato de los cuatro endpoints y diseñar el panel administrativo; marcar como pendiente la demostración end-to-end de la interfaz móvil/web hasta que se pruebe.

**IA:** ChatGPT colaboró con el diseño inicial, desarrollo guiado de SQL/FastAPI, pruebas, identificación y corrección de una incidencia, y documentación. La responsable ejecutó las pruebas locales y valida los resultados antes de fusionar.
