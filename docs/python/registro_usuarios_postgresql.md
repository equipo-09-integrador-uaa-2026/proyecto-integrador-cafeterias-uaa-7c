# Registro público de usuarios con FastAPI y PostgreSQL

**Proyecto:** Cafeterías Universitarias UAA
**Materia:** Programación en Python — integración con Flutter e Ingeniería de Datos
**Responsable de backend:** Valeria Bernal Salcedo
**Issue:** [#116](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/issues/116)
**Rama de desarrollo:** `feature/python-registro-usuarios`
**Validación local:** 30 de noviembre de 2026 (México; algunas salidas registran 1 de diciembre en UTC)
**Entorno de prueba:** Windows, Python 3.14.7, PostgreSQL 18.7, base `cafeterias_uaa_dev`
**Alcance:** entorno local con usuarios sintéticos; no es un despliegue público.

## 1. Objetivo y política de roles

Implementar la creación pública de cuentas de consumidores para la aplicación Flutter. Cualquier persona puede registrarse **solo** como `USUARIO_GENERAL` (`id_rol = 1`), iniciar sesión con los endpoints existentes y consultar su perfil. El registro no permite seleccionar roles administrativos ni inicia sesión automáticamente.

La creación inicial del administrador general y la asignación o revocación del rol `ADMIN_ESTABLECIMIENTO` pertenecen a **otro incremento**; no se implementan en el Issue #116. Un administrador general autorizado deberá gestionar esas asignaciones posteriormente.

## 2. Arquitectura y archivos

Flujo de registro: **Flutter/Swagger → `POST /api/v1/auth/registro` → esquema Pydantic → `ServicioRegistro` (Argon2id) → `RepositorioRegistroPostgres` → función SQL restringida → `usuario` + `usuario_rol`**.

Archivos añadidos:

- `backend/src/cafeterias_api/schemas/registro.py`: contratos y validaciones.
- `backend/src/cafeterias_api/services/registro.py`: servicio POO; hash de contraseña y traducción de conflictos conocidos.
- `backend/src/cafeterias_api/repositories/registro.py`: acceso parametrizado a PostgreSQL.
- `backend/tests/test_api_registro.py`: pruebas HTTP del endpoint.
- `backend/tests/test_registro_postgresql.py`: pruebas del repositorio con conexión simulada.
- `database/postgresql/seguridad/permisos_registro_usuarios.sql`: roles, permisos y función de registro de privilegios mínimos.

Archivos ampliados: `dependencies.py`, `routers/autenticacion.py` y `security/manejadores_auditoria.py`.

## 3. Contrato para Flutter

### Solicitud pública

**Método y ruta:** `POST /api/v1/auth/registro`
**Autenticación:** no requiere token JWT.
**Encabezado:** `Content-Type: application/json`.

```json
{
  "nombre": "Usuario DEMO",
  "correo": "registro.ejemplo@example.invalid",
  "contrasena": "EjemploSeguro123!",
  "id_campus_origen": 1
}
```

- `nombre`: cadena obligatoria, de 1 a 150 caracteres después de normalizar espacios; no puede quedar vacío.
- `correo`: cadena obligatoria, entre 3 y 255 caracteres; se eliminan espacios extremos, se convierte a minúsculas y se comprueba formato básico de correo.
- `contrasena`: cadena obligatoria, entre 12 y 128 caracteres; no admite caracteres nulos. El backend calcula el hash Argon2id; Flutter **no** envía el hash.
- `id_campus_origen`: entero opcional (o `null`), de 1 a 32767; si se proporciona, debe existir en `campus`. No restringe la cuenta a ese campus.
- **No enviar** `id_usuario`, `id_rol`, `roles`, `password_hash` ni campos administrativos. Los campos adicionales se rechazan.

### Respuesta correcta — HTTP 201

```json
{
  "id_usuario": "3033e504-fff9-4337-ad7a-d1e4ef32d0cf",
  "nombre": "Usuario DEMO",
  "correo": "registro.ejemplo@example.invalid"
}
```

El UUID mostrado es ilustrativo; cada cuenta recibe su identificador real de PostgreSQL. No se devuelve contraseña, hash ni JWT. La respuesta usa `Cache-Control: no-store`.

### Errores previstos

| Código | Causa | Comportamiento recomendado en Flutter |
|---|---|---|
| **201** | Cuenta creada | Mostrar confirmación y abrir pantalla de inicio de sesión. |
| **409** | Correo ya registrado, sin distinguir mayúsculas | Mostrar el mensaje de correo existente, sin revelar otros datos. |
| **422** | Campo ausente, tipo incorrecto, validación fallida, campo prohibido o campus inexistente | Mostrar validaciones cercanas a cada campo y permitir corregir. |
| **500** | Fallo inesperado del servicio | Mostrar error genérico, sin detalles de SQL ni credenciales. |

El mensaje de duplicado devuelve `{"detail":"El correo ya esta registrado"}`. Las validaciones Pydantic pueden devolver `detail` como una lista de errores sin los valores originales de entrada; un campus inexistente devuelve `{"detail":"El campus indicado no existe"}`. No hay en este incremento una ruta específica para recuperar contraseñas ni para verificar correo electrónico.

### Flujo posterior al registro

1. Flutter realiza el registro público y, al recibir HTTP 201, navega al login.
2. `POST /api/v1/auth/login` recibe `correo` y `contrasena`; responde con JWT válido por 30 minutos.
3. `GET /api/v1/auth/me` recibe `Authorization: Bearer <token>` y devuelve `id_usuario`, `nombre`, `roles` y `establecimientos`.
4. Una cuenta recién registrada debe aparecer con el rol `USUARIO_GENERAL` y sin establecimientos administrables. Flutter no debe permitir elegir roles en el formulario.

## 4. Persistencia y controles de PostgreSQL

Se reutilizan las tablas `usuario`, `rol`, `usuario_rol` y `campus` existentes, sin recrear las 18 tablas del esquema. El índice único sobre `LOWER(correo)` impide duplicados sin distinguir mayúsculas.

El script `database/postgresql/seguridad/permisos_registro_usuarios.sql` prepara la cuenta restringida `cafeterias_registro`, el propietario técnico sin inicio de sesión y la función `public.registrar_usuario_general(...)`. Esta función asigna **únicamente** `id_rol = 1` y realiza el alta del usuario y su rol como una sola operación transaccional. El repositorio Python accede a la función mediante parámetros, no mediante concatenación SQL.

Se verificó en la base local que `cafeterias_registro` puede ejecutar la función, pero **no** puede insertar directamente en `usuario`, asignar roles directamente en `usuario_rol` ni leer hashes. La contraseña del rol PostgreSQL se establece de forma privada, no se conserva en archivos versionados.

### Instalación en una base de desarrollo ya existente

Desde la raíz del repositorio, con un usuario administrador PostgreSQL, ejecutar una sola vez cuando corresponda:

```powershell
psql -X -v ON_ERROR_STOP=1 -h 127.0.0.1 -p 5432 -U postgres -d cafeterias_uaa_dev -f database/postgresql/seguridad/permisos_registro_usuarios.sql
```

Configurar la contraseña del rol en una sesión administrativa `psql` mediante `\password cafeterias_registro`. Preparar `DATABASE_URL_REGISTRO` **solo** en el entorno del backend, con una URL de PostgreSQL que use `cafeterias_registro`. Conservar por separado `DATABASE_URL_AUTH` para el login y `CAFETERIAS_JWT_SECRET` para los tokens.

**No ejecutar nuevamente `crear_bd.sql` sobre una base existente.** Nunca subir al repositorio valores de variables de entorno, contraseñas, secretos, certificados privados ni JWT.

## 5. Validaciones realizadas

### Pruebas automatizadas

Comandos ejecutados desde `backend`:

```powershell
python -m ruff check .
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
python -m bandit -r src/cafeterias_api -ll -ii
python -m pip_audit --local
```

Resultados locales reportados:

- **Ruff:** `All checks passed!`.
- **Pytest:** **364 pruebas aprobadas**, una advertencia de deprecación Starlette/httpx.
- **Cobertura total:** **93.71 %**, superior al mínimo de 60 %. Repositorio de registro 100 %, esquema de registro 97 %, servicio de registro 76 %.
- **Bandit (`-ll -ii`):** ningún hallazgo medio/alto reportado; métricas registraron cuatro hallazgos de severidad baja, que ese filtro no mostró.
- **pip-audit (`--local`):** sin vulnerabilidades conocidas de paquetes auditables. El paquete de proyecto `cafeterias-uaa-api (0.1.0)` se omitió porque no está publicado en PyPI.

Estas verificaciones corresponden al entorno local. El CI de GitHub Actions debe comprobarse de nuevo después de crear el PR.

### Integración real Swagger → FastAPI → PostgreSQL

| Escenario | Resultado observado |
|---|---|
| Registro nuevo | HTTP **201** |
| Inicio de sesión de cuenta recién registrada | HTTP **200** |
| Consulta de `/auth/me` con JWT | HTTP **200** |
| Persistencia | Una cuenta en `usuario` con UUID real y rol `USUARIO_GENERAL` |
| Protección de contraseña | El campo almacenado comienza con `$argon2id$` |
| Correo duplicado, incluyendo cambio de mayúsculas | Rechazado, HTTP **409** |
| Intento de incluir `id_rol=3` | Rechazado, HTTP **422** |
| Campus inexistente | Rechazado, HTTP **422**; recuento posterior de la cuenta de prueba igual a cero |

La cuenta y las pruebas son **sintéticas**. La prueba de campus inexistente permitió comprobar que la operación no dejó una cuenta parcial. Las pruebas HTTP automatizadas utilizan un repositorio simulado; las comprobaciones indicadas en esta sección sí se ejecutaron contra PostgreSQL local.

## 6. Evidencias

Las capturas seleccionadas para el Issue #116 pueden conservarse en `docs/python/evidencias_python/registro/`, usando nombres como `01_registro_201.png`, `02_usuario_rol_argon2.png`, `03_login_200.png`, `04_perfil_200.png`, `05_correo_duplicado_409.png`, `06_campos_prohibidos_422.png`, `07_rollback_campus.png` y `08_pruebas_auditorias.png`.

**Añadir solamente capturas realmente obtenidas**. Antes de versionarlas, recortar u ocultar completamente contraseñas, JWT, encabezados `Authorization`, cadenas de conexión, claves privadas y otros secretos. Las capturas de `login` pueden documentar HTTP 200 sin mostrar el cuerpo que contiene el token.

## 7. Límites y tareas futuras

- La integración de la pantalla de registro en Flutter queda pendiente de la responsable de móvil; la disponibilidad del endpoint no implica que la pantalla ya esté terminada.
- El registro **no** crea administradores ni asigna establecimientos. Se requiere otro Issue para crear de manera segura la cuenta inicial `ADMIN_GENERAL` y permitir que esta asigne o revoque responsables.
- No incluye confirmación de correo, recuperación de contraseña, limitación de intentos, protección anti-bots ni despliegue público. Antes de abrir el servicio a Internet se requieren HTTPS, controles de abuso y revisión de seguridad.
- La contraseña se acepta mediante una validación mínima de longitud y carácter nulo; no existe evaluación completa de fortaleza ni verificación contra contraseñas comprometidas.
- La base de cada integrante es local y no se sincroniza automáticamente con las demás. La migración y los privilegios del script deben validarse en el entorno de destino.
- No se probaron exhaustivamente fallos concurrentes o reintentos bajo carga; el índice único de PostgreSQL aporta la barrera de unicidad.

## 8. Uso de inteligencia artificial

ChatGPT apoyó la revisión del modelo, el diseño de permisos mínimos, el desarrollo guiado de esquemas/repositorio/servicio/router, la elaboración de pruebas y la documentación. La responsable ejecutó los comandos, comprobó las salidas, validó Swagger y PostgreSQL reales, y decidirá la integración mediante PR después de la revisión correspondiente.
