# SEG-14 — Autenticación segura de usuarios en FastAPI

## 1. Información general

| Campo | Descripción |
|---|---|
| Proyecto | Sistema multiplataforma de cafeterías universitarias de la UAA |
| Área | Seguridad en Sistemas de Cómputo |
| Identificador de rúbrica | SEG-14 |
| Categoría | Acceso |
| Actividad | Autenticar usuarios en API |
| Objetivo de la rúbrica | Proteger sesiones de usuario y administrador con mecanismo seguro |
| Evidencia requerida | Pruebas de inicio de sesión |
| Responsable | Valeria Bernal Salcedo |
| Fecha de implementación y validación | 02/12/2026 |
| Issue | #145 |
| Rama | `feature/seg14-autenticacion-segura` |
| Decisión técnica | DEC-040 |
| Estado | Implementado y validado localmente; pendiente de integración mediante PR |

## 2. Objetivo

Validar y fortalecer el mecanismo de autenticación de Cafeterías UAA mediante la protección criptográfica de contraseñas, la emisión y validación de tokens JWT, la limitación temporal de intentos de inicio de sesión y el registro seguro de eventos de autenticación.

La implementación busca proteger las sesiones de usuarios generales, responsables de establecimientos y administradores generales, conservando la compatibilidad con el contrato de la API utilizado por Flutter.

## 3. Antecedentes y alcance

El backend ya contaba con mecanismos de autenticación desarrollados durante las actividades de Programación en Python.

Se reutilizaron los siguientes componentes:

- Servicio de autenticación mediante Argon2id y JWT.
- Repositorio de credenciales conectado a PostgreSQL.
- Registro público de usuarios generales.
- Creación controlada del administrador general inicial.
- Consulta del perfil mediante identidad autenticada.
- Administración de responsables de establecimientos.
- Registro estructurado de eventos de seguridad correspondiente a SEG-17.

Los principales antecedentes son:

| Antecedente | Relación con SEG-14 |
|---|---|
| Issue #64 | Desarrollo de servicios y mecanismos de acceso |
| Issue #108 / PR #112 | SEG-17: auditoría de eventos de seguridad |
| Issue #116 | Registro público de usuarios |
| Issue #124 / PR #126 | Administración de responsables y administrador general inicial |
| SEG-08 | Protección de comunicaciones mediante HTTPS/TLS |
| SEG-22 | Protección de secretos y credenciales |

El alcance de SEG-14 corresponde a la autenticación de identidades y protección de sesiones. La autorización de operaciones por rol y establecimiento se acreditará por separado en SEG-15.

## 4. Arquitectura del mecanismo de autenticación

El sistema utiliza FastAPI como punto de acceso para los clientes Flutter y PostgreSQL como origen de credenciales y perfiles.

Flujo lógico:

    Flutter / Swagger
            |
            v
    POST /api/v1/auth/login
            |
            v
    Limitador de autenticación
            |
       +----+----+
       |         |
    Permitir   HTTP 429
       |
       v
    Servicio de autenticación
       |
       v
    Repositorio de credenciales
       |
       v
    PostgreSQL: usuario y password_hash
       |
       v
    Verificación Argon2id
       |
       +----------------+
       |                |
    Correcta         Incorrecta
       |                |
    JWT HS256        HTTP 401
       |
       v
    Solicitud autenticada
    GET /api/v1/auth/me
       |
       v
    Validación de JWT y consulta de perfil

Los eventos relevantes se registran mediante el logger de seguridad implementado en SEG-17.

La API obtiene la identidad a partir del JWT validado. El cliente no determina de manera confiable la identidad ni los privilegios del usuario.

## 5. Protección de contraseñas

### 5.1. Algoritmo utilizado

Se conserva Argon2id mediante la biblioteca `pwdlib`, utilizando `PasswordHash.recommended()`.

El registro de usuarios transforma la contraseña en un hash antes de enviarla al repositorio PostgreSQL.

El servicio de autenticación verifica la contraseña proporcionada contra el hash almacenado.

No se utiliza cifrado reversible para almacenar las contraseñas.

### 5.2. Generación de salt

Se comprobó mediante pruebas automatizadas que dos operaciones de hashing sobre una misma contraseña producen hashes y salts diferentes.

Ambos hashes permiten verificar correctamente la contraseña original.

Esto evita que dos usuarios con la misma contraseña necesariamente tengan representaciones almacenadas idénticas.

### 5.3. Política de contraseñas

| Característica | Configuración |
|---|---|
| Longitud mínima de registro | 12 caracteres |
| Longitud máxima de registro | 128 caracteres |
| Caracteres nulos en registro | Rechazados |
| Almacenamiento | Hash Argon2id |
| Selección de roles mediante registro público | No permitida |

Se conservaron las restricciones existentes para evitar incompatibilidades con Flutter y las cuentas previamente registradas.

### 5.4. Protección de la representación de modelos

Se incorporó `repr=False` al campo `contrasena` del modelo `InicioSesionSolicitud`.

Esta configuración evita que la contraseña aparezca en la representación textual ordinaria del objeto.

La misma medida ya existía en el modelo de registro.

Esta protección no elimina la contraseña de una serialización explícita mediante `model_dump()` ni sustituye las políticas de tratamiento de información sensible.

### 5.5. Verificación de PostgreSQL

Se realizaron consultas de inspección sobre las cuentas sintéticas existentes para identificar sus roles y el formato de protección de sus contraseñas.

La inspección se diseñó para mostrar únicamente el tipo de hash y su longitud, evitando exponer el contenido completo de los hashes.

Las capturas correspondientes se conservan dentro de las evidencias del Issue #145.

## 6. Protección de sesiones JWT

### 6.1. Configuración

| Parámetro | Valor |
|---|---|
| Tipo de token | JWT Bearer |
| Algoritmo permitido | HS256 |
| Emisor | `cafeterias-uaa-auth` |
| Audiencia | `cafeterias-uaa-api` |
| Vigencia | 1 800 segundos |
| Identidad | UUID del usuario |
| Variable de entorno de firma | `CAFETERIAS_JWT_SECRET` |
| Longitud mínima aceptada de la clave | 32 bytes |

Las claves reales deben generarse mediante un mecanismo criptográficamente seguro. El cumplimiento de la longitud mínima no garantiza por sí mismo una entropía suficiente.

### 6.2. Centralización de la duración

Se incorporó la constante:

    DURACION_TOKEN_SEGUNDOS = 30 * 60

Esta constante se utiliza tanto para calcular la expiración del JWT como para establecer el campo `expires_in` de la respuesta del login.

De esta forma se evita mantener configuraciones de duración duplicadas.

La vigencia original de 30 minutos no fue modificada.

### 6.3. Campos obligatorios

| Campo | Finalidad |
|---|---|
| `sub` | Identidad del usuario |
| `iss` | Emisor del token |
| `aud` | Audiencia autorizada |
| `iat` | Momento de emisión |
| `exp` | Momento de expiración |

La validación comprueba la firma, vigencia, emisor, audiencia, presencia de campos obligatorios e identidad del usuario.

Se verificó el rechazo de tokens modificados, expirados, firmados con otra clave, emitidos en el futuro o generados con un algoritmo no permitido.

### 6.4. Separación entre autenticación y autorización

El JWT no incluye contraseñas, hashes de contraseñas ni roles administrativos.

El token acredita la identidad del usuario. Los roles y establecimientos asociados se consultan mediante los servicios correspondientes.

La comprobación de permisos vigentes para operaciones administrativas pertenece a SEG-15.

## 7. Limitación de intentos de autenticación

### 7.1. Objetivo

Reducir la posibilidad de realizar intentos repetidos de autenticación y limitar las verificaciones criptográficas ejecutadas dentro de una ventana temporal.

### 7.2. Política implementada

| Parámetro | Valor |
|---|---|
| Intentos permitidos | 5 |
| Ventana temporal | 60 segundos |
| Tipo de ventana | Móvil |
| Identificación del cliente | Dirección observada en `request.client.host` |
| Capacidad máxima | 10 000 clientes |
| Almacenamiento | Memoria del proceso |
| Respuesta al exceder el límite | HTTP 429 |
| Encabezado de espera | `Retry-After` |
| Política de caché de rechazo | `Cache-Control: no-store` |

Se contabilizan tanto solicitudes con credenciales correctas como incorrectas.

No se implementa un bloqueo permanente de cuentas.

### 7.3. Componentes internos

El módulo `security/limite_autenticacion.py` incorpora:

- Una clase `LimitadorAutenticacion`.
- Una ventana temporal medida mediante `monotonic()`.
- Colas `deque` para almacenar los intentos permitidos.
- Un `OrderedDict` para organizar y eliminar clientes expirados.
- Un `Lock` para proteger las operaciones concurrentes dentro del proceso.
- Un límite máximo de clientes para controlar el consumo de memoria.
- Una dependencia FastAPI denominada `verificar_limite_login`.

La dependencia se incorpora al endpoint de inicio de sesión y rechaza las solicitudes que superan el límite antes de ejecutar el servicio de autenticación.

### 7.4. Recuperación de acceso

Los intentos expiran individualmente cuando abandonan la ventana móvil.

Las solicitudes rechazadas no prolongan indefinidamente el bloqueo.

Cuando existe capacidad disponible dentro de la ventana, se permite nuevamente el inicio de sesión.

### 7.5. Protección de información

El limitador no almacena contraseñas, correos electrónicos, hashes ni JWT.

Las direcciones de cliente se conservan temporalmente en memoria y no se añaden al evento de auditoría del límite excedido.

## 8. Contrato de la API

### 8.1. Inicio de sesión

**Método:** POST

**Ruta:** `/api/v1/auth/login`

Solicitud ilustrativa:

    {
        "correo": "usuario@example.invalid",
        "contrasena": "[CONTRASEÑA SINTÉTICA]"
    }

Respuesta satisfactoria ilustrativa:

    {
        "access_token": "[JWT OCULTO]",
        "token_type": "bearer",
        "expires_in": 1800
    }

| HTTP | Significado |
|---:|---|
| 200 | Inicio de sesión satisfactorio |
| 401 | Credenciales incorrectas |
| 422 | Datos de solicitud inválidos |
| 429 | Límite temporal de autenticación excedido |

El nuevo código HTTP 429 se incorpora sin modificar el formato de las respuestas exitosas existentes.

Respuesta de límite excedido:

    {
        "detail": "Demasiados intentos. Intente nuevamente mas tarde."
    }

La respuesta incluye el encabezado `Retry-After`.

### 8.2. Consulta de perfil

**Método:** GET

**Ruta:** `/api/v1/auth/me`

Requiere el encabezado de autorización Bearer con un JWT válido.

Se devuelve la identidad, nombre, roles y establecimientos asociados a la cuenta.

Las solicitudes sin token o con token inválido reciben HTTP 401.

### 8.3. Registro público

**Método:** POST

**Ruta:** `/api/v1/auth/registro`

El registro público permite crear exclusivamente cuentas generales.

No permite proporcionar roles administrativos, identificadores de usuario arbitrarios ni hashes de contraseñas.

Se conserva el HTTP 409 para correos previamente registrados, documentando el riesgo residual asociado.

## 9. Integración con la auditoría de seguridad SEG-17

Se incorporó el evento:

    LIMITE_LOGIN_EXCEDIDO = "limite_login_excedido"

El evento se registra con resultado `denegado`, operación `login` y código HTTP 429.

Ejemplo obtenido durante la validación local:

    {
        "fecha_utc": "2026-12-02T18:03:38.925017+00:00",
        "evento": "limite_login_excedido",
        "resultado": "denegado",
        "operacion": "login",
        "codigo_http": 429
    }

Eventos relacionados con SEG-14:

| Evento | Resultado | HTTP |
|---|---|---:|
| `login_exitoso` | exitoso | 200 |
| `login_fallido` | fallido | 401 |
| `autenticacion_rechazada` | denegado | 401 |
| `perfil_consultado` | exitoso | 200 |
| `limite_login_excedido` | denegado | 429 |

Los registros de autenticación no incluyen contraseñas, tokens, claves de firma ni hashes de contraseñas.

La protección de los registros técnicos externos al logger de seguridad deberá revisarse durante el despliegue definitivo.

## 10. Archivos implementados y modificados

| Archivo | Cambio |
|---|---|
| `backend/src/cafeterias_api/schemas/autenticacion.py` | Protección de representación de contraseña y centralización de duración |
| `backend/src/cafeterias_api/services/autenticacion.py` | Reutilización de la duración centralizada |
| `backend/src/cafeterias_api/security/tokens.py` | Constante de duración JWT |
| `backend/src/cafeterias_api/security/auditoria.py` | Evento de límite excedido |
| `backend/src/cafeterias_api/security/limite_autenticacion.py` | Nuevo limitador temporal |
| `backend/src/cafeterias_api/routers/autenticacion.py` | Integración del limitador y respuesta HTTP 429 |
| `backend/tests/conftest.py` | Aislamiento del limitador entre pruebas |
| `backend/tests/test_seg14_autenticacion.py` | Pruebas complementarias de autenticación |
| `backend/tests/test_seg14_limite_autenticacion.py` | Pruebas del limitador |

Se conservaron los servicios, repositorios, contratos y mecanismos criptográficos desarrollados anteriormente.

No se añadieron dependencias externas para implementar el limitador.

## 11. Pruebas automatizadas

### 11.1. Autenticación

Se incorporaron 27 casos de prueba relacionados con:

- Hashing Argon2id.
- Generación independiente de salt.
- Verificación y rechazo de contraseñas.
- Protección de la representación de modelos.
- Límites de longitud de contraseñas.
- Consistencia de la duración del JWT.
- Respuestas uniformes ante credenciales incorrectas.
- Ausencia de credenciales en respuestas de validación.
- Longitud mínima de clave JWT.
- Firma con claves distintas.
- Presencia de campos obligatorios.
- Rechazo de algoritmos no autorizados.
- Rechazo de tokens emitidos en el futuro.
- Inicio de sesión y consulta de perfil de los tres tipos de usuario mediante servicios simulados.
- Manejo de restricciones de clave foránea durante el registro.

### 11.2. Limitación de intentos

Se incorporaron 18 casos de prueba relacionados con:

- Cinco intentos permitidos.
- Rechazo del sexto intento.
- Recuperación al expirar la ventana.
- Cálculo del tiempo de espera.
- Independencia entre clientes.
- Denegaciones que no prolongan el bloqueo.
- Capacidad máxima de memoria.
- Control concurrente.
- Rechazo de configuraciones inválidas.
- Respuestas HTTP 429.
- Recuperación del inicio de sesión.
- Contabilización de intentos exitosos.
- Cambio de correo sin reinicio del límite.
- Encabezados arbitrarios enviados mediante TestClient.
- Registro seguro del límite excedido.
- Expiración parcial de la ventana móvil.

Las pruebas temporales utilizan un reloj simulado para evitar esperas reales.

Se aisló el estado del limitador entre pruebas independientes mediante una fixture automática de pytest.

### 11.3. Incidencias durante las pruebas

Durante la primera ejecución conjunta con cobertura se observó una captura duplicada del evento `limite_login_excedido`.

La salida estándar de errores mostraba una única emisión y la captura de pytest contenía dos registros idénticos.

Se ajustó la prueba para conectar directamente el manejador de captura al logger de seguridad y desactivar temporalmente la propagación.

También se amplió la longitud de una clave exclusivamente sintética para evitar una advertencia al generar un JWT HS512 durante la prueba de rechazo de algoritmos.

No fue necesario modificar el mecanismo de autenticación en producción para resolver estas incidencias.

Las ejecuciones posteriores fueron satisfactorias.

### 11.4. Resultados

| Verificación | Resultado |
|---|---:|
| Línea base del backend | 459 pruebas |
| Nuevas pruebas de autenticación | 27 aprobadas |
| Nuevas pruebas del limitador | 18 aprobadas |
| Total de nuevas pruebas SEG-14 | 45 aprobadas |
| Suite específica combinada | 81 aprobadas |
| Suite completa del backend | 504 aprobadas |
| Pruebas fallidas finales | 0 |
| Advertencias finales | 1 |

La advertencia corresponde a la deprecación conocida de Starlette TestClient relacionada con httpx.

## 12. Cobertura de pruebas

### 12.1. Cobertura específica de autenticación

| Módulo | Instrucciones | Sin cubrir | Cobertura |
|---|---:|---:|---:|
| `routers/autenticacion.py` | 49 | 0 | 100 % |
| `security/limite_autenticacion.py` | 50 | 0 | 100 % |
| `security/tokens.py` | 33 | 0 | 100 % |
| `services/autenticacion.py` | 39 | 0 | 100 % |
| `services/registro.py` | 21 | 0 | 100 % |
| Total | 192 | 0 | 100 % |

### 12.2. Cobertura general

| Indicador | Resultado |
|---|---:|
| Instrucciones totales | 2 178 |
| Instrucciones cubiertas | 2 045 |
| Instrucciones sin cubrir | 133 |
| Cobertura general | 93.89 % |
| Cobertura mínima requerida | 60 % |
| Resultado | Satisfactorio |

La cobertura del 100 % corresponde exclusivamente a los cinco módulos seleccionados y no implica que se hayan verificado todas las condiciones posibles ni que el sistema esté libre de vulnerabilidades.

## 13. Pruebas reales con PostgreSQL y FastAPI

### 13.1. Entorno

- Windows.
- Python 3.14.7.
- PostgreSQL 18.
- Base de datos local `cafeterias_uaa_dev`.
- Cuenta PostgreSQL de autenticación `cafeterias_auth`.
- FastAPI y Uvicorn.
- Swagger UI.
- PowerShell.
- Cuentas sintéticas previamente preparadas.

Se ejecutó el servidor en:

    http://127.0.0.1:8000

El servidor se mantuvo en un único proceso, sin recarga automática, para conservar el estado del limitador durante las pruebas.

Las pruebas mediante HTTP se restringieron al entorno local de laboratorio. Las comunicaciones reales entre dispositivos deberán utilizar HTTPS conforme a SEG-08.

### 13.2. Autenticación y consulta de perfiles

| ID | Escenario | HTTP esperado | Resultado reportado |
|---|---|---:|---|
| AUT-REAL-01 | Login de usuario general | 200 | Satisfactorio |
| AUT-REAL-02 | Consulta de perfil general | 200 | Satisfactorio |
| AUT-REAL-03 | Login de responsable | 200 | Satisfactorio |
| AUT-REAL-04 | Consulta de perfil de responsable | 200 | Satisfactorio |
| AUT-REAL-05 | Login de administrador general | 200 | Satisfactorio |
| AUT-REAL-06 | Consulta de perfil administrativo | 200 | Satisfactorio |
| AUT-REAL-07 | Contraseña incorrecta | 401 | Satisfactorio |
| AUT-REAL-08 | Consulta de perfil sin token | 401 | Satisfactorio |

La salida de Uvicorn confirma tres identidades distintas con inicio de sesión y consulta de perfil satisfactorios.

La identificación concreta de los roles se respalda mediante las capturas de Swagger conservadas por la responsable.

### 13.3. Validación real del limitador

Se realizaron seis solicitudes consecutivas con credenciales de prueba inválidas.

| Intento | Fecha y hora UTC | HTTP observado |
|---:|---|---:|
| 1 | 18:03:38.576652 | 401 |
| 2 | 18:03:38.672112 | 401 |
| 3 | 18:03:38.756728 | 401 |
| 4 | 18:03:38.838944 | 401 |
| 5 | 18:03:38.921442 | 401 |
| 6 | 18:03:38.925017 | 429 |

Fecha de ejecución: 02/12/2026.

Las primeras cinco solicitudes fueron procesadas por el mecanismo de autenticación y rechazadas por credenciales incorrectas.

La sexta solicitud fue rechazada por el limitador.

### 13.4. Recuperación de acceso

A las 18:04:47.591718 UTC se registró un nuevo inicio de sesión satisfactorio con HTTP 200.

El acceso se recuperó aproximadamente 68.67 segundos después del rechazo HTTP 429, sin reiniciar Uvicorn.

Esto confirma el funcionamiento de la limitación temporal y la recuperación posterior del acceso dentro del laboratorio.

### 13.5. Auditoría real

Durante la ejecución se observaron los cinco tipos de eventos relacionados con autenticación y consulta de perfil.

Los registros permitieron correlacionar los resultados del servidor con los códigos HTTP esperados.

Las pruebas finalizaron mediante un apagado controlado del servidor.

## 14. Verificaciones de seguridad y calidad

### 14.1. Ruff

Comando:

    python -m ruff check src tests scripts

Resultado:

    All checks passed!

### 14.2. Bandit

Comandos:

    python -m bandit -r src/cafeterias_api -ll -ii

    python -m bandit -r src/cafeterias_api

| Métrica | Resultado |
|---|---:|
| Líneas analizadas | 5 963 |
| Líneas excluidas mediante #nosec | 0 |
| Archivos omitidos | 0 |
| Hallazgos altos | 0 |
| Hallazgos medios | 0 |
| Hallazgos bajos | 4 |

Hallazgos preexistentes:

| Código | Archivo | Línea | Observación |
|---|---|---:|---|
| B101 | `dependencies.py` | 82 | Aserción sobre DSN |
| B101 | `dependencies.py` | 96 | Aserción sobre DSN |
| B101 | `dependencies.py` | 165 | Aserción sobre DSN |
| B311 | `etl/generador_sintetico.py` | 42 | Generación pseudoaleatoria reproducible |

Las aserciones deberán evaluarse posteriormente para sustituirlas por validaciones explícitas cuando corresponda.

El generador pseudoaleatorio se utiliza para datos sintéticos reproducibles, no para operaciones criptográficas.

Los cuatro hallazgos se mantienen registrados para seguimiento. No fueron eliminados ni silenciados durante SEG-14.

### 14.3. pip-audit

Comando:

    python -m pip_audit

Resultado:

    No known vulnerabilities found

No se identificaron vulnerabilidades conocidas en las dependencias auditables.

El paquete interno `cafeterias-uaa-api` versión 0.1.0 no pudo auditarse mediante PyPI porque no está publicado en dicho repositorio.

### 14.4. Resultado general

Se aprobaron las verificaciones locales de calidad, pruebas y cobertura.

No se identificaron hallazgos de Bandit de severidad media o alta.

Estos resultados corresponden al alcance de las herramientas ejecutadas y no sustituyen una auditoría integral de seguridad.

## 15. Reproducción de pruebas

Desde el directorio `backend`, con el entorno virtual activado:

### Pruebas específicas

    python -m pytest tests/test_seg14_autenticacion.py tests/test_seg14_limite_autenticacion.py -v

### Cobertura específica

    python -m pytest tests/test_seg14_autenticacion.py tests/test_seg14_limite_autenticacion.py tests/test_inicio_sesion.py tests/test_autenticacion_tokens.py tests/test_api_registro.py tests/test_api_perfil_usuario.py --cov=cafeterias_api.services.autenticacion --cov=cafeterias_api.services.registro --cov=cafeterias_api.security.tokens --cov=cafeterias_api.security.limite_autenticacion --cov=cafeterias_api.routers.autenticacion --cov-report=term-missing

### Suite completa y cobertura general

    python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60

### Ejecución local de FastAPI

    python -m uvicorn cafeterias_api.main:app --host 127.0.0.1 --port 8000

Para las pruebas reales se requiere configurar las variables de entorno correspondientes, sin incorporar sus valores al repositorio:

- `DATABASE_URL_AUTH`.
- `CAFETERIAS_JWT_SECRET`.
- `CATALOGO_DATA_SOURCE`.
- `DATABASE_URL`, cuando se utiliza PostgreSQL como origen del catálogo.

La clave JWT debe generarse mediante un mecanismo criptográficamente seguro.

Las cuentas administrativas de preparación de la base de datos no deben utilizarse como credenciales normales del backend.

## 16. Seguridad y conservación de evidencias

Las pruebas se realizaron con cuentas y datos sintéticos.

No deben incorporarse a Git:

- Contraseñas.
- JWT completos.
- Claves de firma.
- Hashes completos de contraseñas.
- Cadenas de conexión.
- Información personal real.
- Archivos locales de configuración con secretos.

Las evidencias deben revisarse antes de su incorporación al repositorio.

Los identificadores de usuarios y establecimientos mostrados corresponden al entorno de demostración.

## 17. Limitaciones y consideraciones para el despliegue definitivo

### 17.1. Limitador de autenticación

- El limitador utiliza almacenamiento temporal en memoria del proceso FastAPI. Su estado se pierde cuando se reinicia el proceso.
- El estado no se comparte entre diferentes nodos, instancias o workers.
- Diferentes usuarios que comparten una dirección IP, por ejemplo mediante NAT en la red universitaria, pueden compartir el mismo límite.
- La configuración de proxies inversos y encabezados de reenvío debe revisarse para que la dirección del cliente se obtenga únicamente mediante infraestructura de confianza.
- El mecanismo no sustituye una protección distribuida contra ataques de denegación de servicio.
- La capacidad máxima de 10 000 clientes evita el crecimiento ilimitado del almacenamiento, pero al alcanzarla pueden rechazarse temporalmente solicitudes de clientes nuevos.
- Las direcciones permanecen en memoria hasta que se eliminan los registros expirados durante el procesamiento de nuevas solicitudes o se reinicia el proceso.
- El límite de cinco intentos en 60 segundos es una política inicial del prototipo, no una exigencia textual de la rúbrica.
- El control se aplica al endpoint de login. No constituye una limitación global de todos los endpoints ni de la creación pública de cuentas.
- Para un despliegue distribuido deberá evaluarse un limitador compartido o implementado mediante infraestructura de confianza.

### 17.2. Gestión de sesiones

- Los JWT tienen una vigencia de 30 minutos.
- No se implementan mecanismos de renovación automática mediante refresh tokens.
- No se implementa revocación anticipada de JWT.
- El cierre de sesión mediante eliminación del token del cliente no invalida automáticamente una copia del JWT que siga vigente.
- La protección del almacenamiento local de tokens y su eliminación al cerrar sesión deben verificarse en Flutter.
- Los permisos administrativos vigentes deberán comprobarse en el servidor, incluso cuando el JWT permanezca válido.
- La verificación de autorización corresponde a SEG-15.

### 17.3. Enumeración de cuentas

- El login devuelve respuestas uniformes ante contraseñas incorrectas y cuentas inexistentes.
- Se utiliza un hash simulado para reducir las diferencias de tiempo de procesamiento cuando una cuenta no existe.
- Esta medida no garantiza la eliminación completa de posibles canales temporales.
- El HTTP 409 del registro público permite inferir si un correo ya está registrado.
- Se conservó este comportamiento para mantener el contrato existente con Flutter.

### 17.4. Alcance de las verificaciones

- Las pruebas automatizadas emplean servicios simulados en los escenarios correspondientes.
- Las pruebas reales se efectuaron exclusivamente sobre PostgreSQL y FastAPI locales.
- No se realizó una validación de extremo a extremo desde Flutter.
- No se verificó el comportamiento del limitador con múltiples procesos o nodos.
- No se realizó una prueba de carga distribuida.
- Las pruebas mediante TestClient sobre encabezados de reenvío no sustituyen una validación real de proxies.
- No se realizó una auditoría independiente completa de los canales de logging externos al logger de seguridad.
- La cobertura de instrucciones no garantiza la ausencia de vulnerabilidades.
- El nuevo código HTTP 429 requiere coordinación con la responsable de Flutter.
- Se encuentran pendientes la revisión independiente, GitHub Actions del nuevo PR y la integración definitiva.

## 18. Criterio de cumplimiento de la rúbrica

SEG-14 requiere autenticar usuarios en la API, proteger las sesiones de usuarios y administradores mediante un mecanismo seguro y presentar pruebas de inicio de sesión.

| Criterio | Evidencia |
|---|---|
| Autenticar usuarios | Login real mediante FastAPI y PostgreSQL |
| Autenticar administradores | Pruebas de cuentas responsables y administrativas |
| Proteger contraseñas | Argon2id, salts independientes y validaciones |
| Proteger sesiones | JWT firmado, duración limitada y validación de identidad |
| Rechazar credenciales inválidas | HTTP 401 |
| Limitar intentos repetidos | HTTP 429 y recuperación posterior |
| Registrar eventos | Integración con SEG-17 |
| Demostrar funcionamiento | Pruebas automatizadas y capturas locales |

La validación técnica local de SEG-14 se considera satisfactoria.

El cierre administrativo del Issue requiere la integración de los cambios conforme al flujo de trabajo del repositorio.

## 19. Índice de evidencias

Directorio:

`docs/seguridad/evidencias/issue_145/`

| Archivo | Contenido |
|---|---|
| `01_ruff.png` | Verificación de Ruff |
| `02_cobertura_autenticacion.png` | 81 pruebas y cobertura específica del 100 % |
| `03_pruebas_backend.png` | 504 pruebas aprobadas |
| `04_pruebas_seg14.png` | 45 pruebas específicas |
| `05_hash_postgresql.png` | Formato de hashes y roles de cuentas sintéticas |
| `06_login_usuario_general.png` | Inicio de sesión general |
| `07_perfil_usuario_general.png` | Perfil general |
| `08_login_responsable.png` | Inicio de sesión de responsable |
| `09_perfil_responsable.png` | Perfil de responsable |
| `10_login_admin_general.png` | Inicio de sesión de administrador general |
| `11_perfil_admin_general.png` | Perfil administrativo |
| `12_login_incorrecto.png` | Rechazo de credenciales |
| `13_perfil_sin_token.png` | Rechazo de solicitud sin autenticación |
| `14_limite_intentos.png` | Validación de HTTP 429 |
| `15_recuperacion_login.png` | Recuperación del acceso |
| `16_eventos_auditoria.png` | Registros de autenticación |


## 20. Conclusiones

Se validó y fortaleció el mecanismo de autenticación existente de Cafeterías UAA mediante Argon2id, tokens JWT firmados, centralización de la duración de sesiones, protección de la representación de contraseñas y limitación temporal de intentos.

Se incorporaron 45 pruebas nuevas, alcanzando 504 pruebas totales satisfactorias.

La cobertura específica de los cinco módulos seleccionados fue del 100 %, mientras que la cobertura general del backend alcanzó el 93.89 %.

Las pruebas reales demostraron la autenticación de tres identidades diferentes, la consulta de sus perfiles, el rechazo de credenciales inválidas, el bloqueo temporal del sexto intento y la recuperación posterior del acceso sin reiniciar el servidor.

La integración con SEG-17 proporciona trazabilidad de los eventos relevantes de autenticación.

Las limitaciones del mecanismo local se mantienen documentadas para su tratamiento durante la integración y el despliegue definitivo.

El siguiente requisito relacionado corresponde a SEG-15, donde se verificará la autorización de operaciones y la separación de permisos entre establecimientos.

## 21. Trazabilidad

- **Rúbrica:** SEG-14.
- **Issue:** #145.
- **Rama:** `feature/seg14-autenticacion-segura`.
- **Decisión de diseño:** DEC-040.
- **Documentación:** `docs/seguridad/seg14_autenticacion.md`.
- **Evidencias:** `docs/seguridad/evidencias/issue_145/`.
- **Bitácora de IA:** `docs/bitacora_ia.md`.
- **Pruebas específicas:** `backend/tests/test_seg14_autenticacion.py` y `backend/tests/test_seg14_limite_autenticacion.py`.
- **Commit:** pendiente de registrar.
- **Pull Request:** pendiente de creación.
- **GitHub Actions:** pendiente de ejecución sobre el nuevo PR.
- **Estado:** implementación y validación local satisfactorias; pendiente de integración.