# SEG-17 — Bitácoras de accesos y operaciones críticas de la API

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA.
**Materia:** Seguridad en Sistemas de Cómputo I.
**Entrega:** Tercera entrega, con preparación para la entrega final.
**Responsable de implementación:** Valeria Bernal Salcedo.
**Fecha:** 29 de noviembre de 2026.
**Issue:** #108.
**Rama:** `feature/seg17-bitacoras-api-tercera-entrega`.
**Estado:** Implementado y verificado localmente; pendiente de revisión e integración mediante PR.

## 1. Objetivo

Implementar un mecanismo de auditoría de seguridad en la API REST desarrollada con FastAPI, que permita registrar accesos, intentos de autenticación, operaciones críticas, modificaciones administrativas, consultas de información privada y errores relevantes del sistema.

La implementación busca mejorar la trazabilidad de las operaciones y facilitar la identificación de comportamientos anómalos, aplicando criterios de minimización de datos y evitando la exposición de información sensible.

## 2. Alcance

La auditoría comprende los siguientes componentes:

- Inicio de sesión mediante Argon2 y JWT.
- Validación de credenciales de autenticación.
- Autorización de operaciones administrativas.
- Creación y edición de productos.
- Modificación de precios y disponibilidad del menú.
- Creación de pedidos y modificación de su estado.
- Consulta de perfiles e historiales de pedidos.
- Publicación de preguntas y respuestas en foros.
- Rechazo de operaciones no autorizadas.
- Errores de validación HTTP 422.
- Errores internos HTTP 500.

Las consultas públicas habituales, como el catálogo, los campus y el endpoint de salud, no se registran como eventos exitosos de auditoría de seguridad.

No se incluyen en este alcance las bitácoras de conexiones entre nodos, la captura de tráfico de red ni la implementación de sistemas IDS, que corresponden a otras actividades de la rúbrica.

## 3. Arquitectura de auditoría

Se utiliza el módulo estándar `logging` de Python, mediante un logger independiente denominado `cafeterias_api.seguridad`.

Los servicios, routers y manejadores de excepciones generan eventos que se envían al módulo central de auditoría.

```mermaid
flowchart TD
    A[Cliente Flutter o Swagger] --> B[API FastAPI]
    B --> C[Autenticacion y JWT]
    B --> D[Administracion]
    B --> E[Pedidos y perfiles]
    B --> F[Foros]
    B --> G[Manejadores de excepciones]
    C --> H[Modulo auditoria.py]
    D --> H
    E --> H
    F --> H
    G --> H
    H --> I[Logger cafeterias_api.seguridad]
    I --> J[Salida JSON en consola]
    J --> K[Captura local de demostracion JSONL]
```

El módulo central permite reutilizar las reglas de registro, mantener una estructura uniforme y evitar que cada componente escriba información arbitraria en las bitácoras.

No se incorporaron dependencias externas adicionales para implementar la auditoría.

## 4. Archivos implementados y modificados

| Archivo | Función |
|---|---|
| `backend/src/cafeterias_api/security/auditoria.py` | Definición, validación, configuración y emisión de eventos de seguridad. |
| `backend/src/cafeterias_api/security/manejadores_auditoria.py` | Registro de errores de validación y errores internos. |
| `backend/src/cafeterias_api/security/tokens.py` | Auditoría de credenciales JWT ausentes o inválidas. |
| `backend/src/cafeterias_api/services/autenticacion.py` | Auditoría de inicios de sesión exitosos y fallidos. |
| `backend/src/cafeterias_api/routers/autenticacion.py` | Auditoría de consultas de perfil. |
| `backend/src/cafeterias_api/routers/administracion.py` | Auditoría de operaciones administrativas y accesos denegados. |
| `backend/src/cafeterias_api/routers/pedidos.py` | Auditoría de creación y consultas privadas de pedidos. |
| `backend/src/cafeterias_api/routers/foros.py` | Auditoría de publicaciones y errores de autorización. |
| `backend/src/cafeterias_api/main.py` | Inicialización del logger y los manejadores de auditoría. |
| `backend/tests/test_auditoria_seguridad.py` | Pruebas automatizadas específicas de SEG-17. |
| `backend/scripts/demostrar_auditoria_seg17.py` | Demostración reproducible de eventos sintéticos. |

## 5. Estructura de los registros

Cada evento se representa mediante un objeto JSON.

| Campo | Descripción |
|---|---|
| `fecha_utc` | Fecha y hora del evento en UTC, mediante formato ISO 8601. |
| `evento` | Tipo de evento perteneciente a una enumeración permitida. |
| `resultado` | Exitoso, fallido o denegado. |
| `operacion` | Operación asociada al evento, cuando está disponible. |
| `id_usuario` | UUID del usuario autenticado, únicamente cuando corresponde. |
| `codigo_http` | Código HTTP asociado a la operación, cuando corresponde. |

Los eventos exitosos utilizan el nivel INFO. Los eventos fallidos y denegados utilizan WARNING.

Se valida el tipo de los campos antes de emitir el registro. No se permite incorporar mensajes arbitrarios ni diccionarios con información adicional proporcionada directamente por el cliente.

### 5.1. Ejemplo observado de inicio de sesión exitoso

Registro generado durante la demostración con datos sintéticos:

```json
{
  "fecha_utc": "2026-11-30T04:35:31.164256+00:00",
  "evento": "login_exitoso",
  "resultado": "exitoso",
  "operacion": "login",
  "id_usuario": "30000000-0000-4000-8000-000000000101",
  "codigo_http": 200
}
```

### 5.2. Ejemplo observado de acceso denegado

```json
{
  "fecha_utc": "2026-11-30T04:35:31.165319+00:00",
  "evento": "acceso_denegado",
  "resultado": "denegado",
  "operacion": "editar_producto",
  "id_usuario": "30000000-0000-4000-8000-000000000101",
  "codigo_http": 403
}
```

Los registros anteriores corresponden al script de demostración y no representan operaciones ejecutadas sobre una base de datos real.

Las fechas corresponden al 30 de noviembre en UTC y al 29 de noviembre en el horario local de Aguascalientes.

## 6. Catálogo de eventos de seguridad

| Evento | Resultado habitual | HTTP |
|---|---|---|
| `login_exitoso` | Exitoso | 200 |
| `login_fallido` | Fallido | 401 |
| `autenticacion_rechazada` | Denegado | 401 |
| `acceso_denegado` | Denegado | 403 |
| `producto_creado` | Exitoso | 201 |
| `producto_editado` | Exitoso | 204 |
| `menu_modificado` | Exitoso | 204 |
| `pedido_creado` | Exitoso | 201 |
| `estado_pedido_modificado` | Exitoso | 200 |
| `pregunta_publicada` | Exitoso | 201 |
| `respuesta_publicada` | Exitoso | 201 |
| `perfil_consultado` | Exitoso | 200 |
| `historial_pedidos_consultado` | Exitoso | 200 |
| `detalle_pedido_consultado` | Exitoso | 200 |
| `operacion_fallida` | Fallido | Según operación |
| `validacion_rechazada` | Fallido | 422 |
| `error_interno` | Fallido | 500 |

## 7. Protección de información sensible

La implementación aplica los siguientes controles:

- No registrar contraseñas ni hashes de autenticación.
- No registrar tokens JWT ni encabezados Authorization.
- No registrar claves criptográficas ni credenciales de bases de datos.
- No registrar correos electrónicos ni nombres de usuarios.
- No almacenar cuerpos completos de solicitudes o respuestas.
- No registrar comentarios de pedidos ni contenido de los foros.
- No incluir el contenido de excepciones internas en el logger de seguridad.
- Utilizar identificadores UUID únicamente cuando existe una identidad autenticada y corresponde al evento.
- Omitir el identificador del usuario en rechazos de autenticación.
- Validar los tipos de datos y limitar los valores de eventos y operaciones mediante enumeraciones.
- Evitar la duplicación de manejadores durante la configuración del logger.

El UUID no constituye anonimización irreversible, ya que puede vincularse con un usuario registrado. Por ello, las bitácoras deben tratarse como información de acceso restringido.

## 8. Manejo de errores

### 8.1. Errores de validación

Se registra un manejador de `RequestValidationError` para identificar solicitudes inválidas que son rechazadas antes de ejecutar los endpoints críticos.

La bitácora utiliza el nombre interno de la operación y evita registrar la URL recibida, el cuerpo de la solicitud y los detalles de la excepción.

Se conserva el comportamiento habitual de las respuestas de validación de FastAPI.

Prueba manual observada:

```text
{"fecha_utc":"2026-11-30T03:51:34.737852+00:00","evento":"validacion_rechazada","resultado":"fallido","operacion":"login","codigo_http":422}
Codigo HTTP: 422
```

Se comprobó que el evento no contenía el correo electrónico ni el marcador privado introducido en la solicitud sintética.

### 8.2. Errores internos

Se incorporó un manejador de excepciones inesperadas para emitir un evento de seguridad HTTP 500 y devolver una respuesta genérica al cliente.

Prueba manual observada:

```text
{"fecha_utc":"2026-11-30T04:06:06.472765+00:00","evento":"error_interno","resultado":"fallido","operacion":"login","codigo_http":500}
Codigo HTTP: 500
Respuesta: {'detail': 'Error interno del servidor'}
```

La prueba se realizó mediante una excepción simulada con un marcador privado. El marcador no apareció en el evento de auditoría ni en la respuesta genérica.

Los registros técnicos de Uvicorn y otras bibliotecas se administran independientemente y podrían incluir información adicional. Su protección debe contemplarse durante el despliegue.

## 9. Pruebas automatizadas

Las pruebas se desarrollaron mediante pytest, TestClient, caplog, Mock y monkeypatch.

Se utilizaron datos sintéticos, servicios simulados y dependencias controladas para evitar modificaciones en PostgreSQL y MongoDB.

### 9.1. Grupos de pruebas

| Grupo | Comprobación |
|---|---|
| Estructura | JSON válido, campos permitidos y fechas UTC. |
| Severidad | INFO para operaciones exitosas y WARNING para operaciones fallidas. |
| Validación | Rechazo de campos arbitrarios y códigos HTTP inválidos. |
| Autenticación | Login exitoso, login fallido y JWT ausente, inválido o expirado. |
| Autorización | Registro de operaciones administrativas y publicaciones denegadas. |
| Administración | Creación y edición de productos y modificación del menú. |
| Pedidos | Creación, consulta de historial y rechazo de pedidos no encontrados. |
| Perfiles | Consulta autenticada y rechazo de perfiles inexistentes. |
| Foros | Registro de publicaciones de preguntas y respuestas. |
| Privacidad | Ausencia de marcadores privados, contraseñas, correos, hashes y tokens en los registros evaluados. |
| Errores | Eventos de validación HTTP 422 y errores internos HTTP 500. |
| Configuración | Creación del manejador de consola y ausencia de manejadores duplicados. |
| Exclusiones | Consulta pública de salud sin evento de auditoría exitoso. |

### 9.2. Resultados

| Indicador | Resultado observado |
|---|---:|
| Pruebas existentes de Python | 310 |
| Pruebas nuevas SEG-17 | 34 |
| Pruebas totales aprobadas | 344 |
| Pruebas fallidas | 0 |
| Cobertura de `auditoria.py` | 100 % |
| Cobertura de `manejadores_auditoria.py` | 100 % |
| Cobertura conjunta de los módulos nuevos | 100 % |
| Cobertura general del backend | 94.06 % |
| Cobertura mínima requerida | 60 % |

Se cubrieron las 107 instrucciones de los dos módulos nuevos de auditoría.

Los porcentajes corresponden a cobertura de instrucciones y no garantizan cobertura de todas las combinaciones, escenarios de ataque o condiciones de despliegue.

Durante pytest se presentó una advertencia de deprecación relacionada con `httpx` y Starlette TestClient. No provocó fallos en las pruebas.

### 9.3. Comandos de reproducción

Ejecutar desde `backend`, con el entorno virtual configurado:

```powershell
python -m ruff check .
python -m pytest tests/test_auditoria_seguridad.py -v
python -m pytest tests/test_auditoria_seguridad.py --cov=cafeterias_api.security.auditoria --cov=cafeterias_api.security.manejadores_auditoria --cov-report=term-missing
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
```

## 10. Análisis estático y auditoría de dependencias

### 10.1. Ruff

El análisis del código fue satisfactorio.

En el script de demostración se detectó inicialmente un problema de organización de importaciones, identificado mediante I001. Se corrigió mediante Ruff y la verificación posterior del archivo fue aprobada.

### 10.2. Bandit

Comandos:

```powershell
python -m bandit -r src
python -m bandit -r src -ll
```

Resultados:

| Severidad | Hallazgos |
|---|---:|
| Alta | 0 |
| Media | 0 |
| Baja | 4 |

Se analizaron 4721 líneas de código fuente, sin exclusiones mediante `nosec`.

Los cuatro hallazgos de severidad baja corresponden a componentes preexistentes:

| Código | Archivo | Línea | Evaluación |
|---|---|---:|---|
| B101 | `dependencies.py` | 76 | Aserción sobre DSN de PostgreSQL. |
| B101 | `dependencies.py` | 90 | Aserción sobre DSN de PostgreSQL. |
| B101 | `dependencies.py` | 159 | Aserción sobre DSN de PostgreSQL. |
| B311 | `etl/generador_sintetico.py` | 42 | Generador pseudoaleatorio con semilla reproducible. |

Los hallazgos B101 deberán considerarse en actividades posteriores de endurecimiento, ya que las aserciones pueden omitirse en ejecución optimizada.

El uso de `random.Random` corresponde exclusivamente a la generación reproducible de datos sintéticos, no a propósitos criptográficos.

No se detectaron hallazgos en los nuevos módulos de auditoría durante el análisis realizado.

### 10.3. pip-audit

```powershell
python -m pip_audit
```

Resultado observado:

```text
No known vulnerabilities found
```

El paquete local `cafeterias-uaa-api (0.1.0)` fue omitido porque no se encuentra publicado en PyPI.

Por tanto, el resultado se limita a los paquetes que pudieron ser auditados y no demuestra la ausencia absoluta de vulnerabilidades.

## 11. Demostración de generación de eventos

Se creó el script `backend/scripts/demostrar_auditoria_seg17.py`, que genera diez eventos sintéticos mediante el módulo real de auditoría.

```powershell
python scripts/demostrar_auditoria_seg17.py
```

Eventos observados:

| Evento | Resultado | Operación | HTTP |
|---|---|---|---:|
| login_exitoso | exitoso | login | 200 |
| login_fallido | fallido | login | 401 |
| autenticacion_rechazada | denegado | autenticacion | 401 |
| producto_creado | exitoso | crear_producto | 201 |
| producto_editado | exitoso | editar_producto | 204 |
| acceso_denegado | denegado | editar_producto | 403 |
| pedido_creado | exitoso | crear_pedido | 201 |
| pregunta_publicada | exitoso | publicar_pregunta | 201 |
| validacion_rechazada | fallido | crear_pedido | 422 |
| error_interno | fallido | consultar_perfil | 500 |

Se obtuvieron los diez registros esperados.

## 12. Conservación local de bitácoras

El logger de seguridad emite registros mediante un StreamHandler en consola.

Para demostrar la conservación local se capturó la salida de error estándar del script de demostración en un archivo JSON Lines.

Ubicación:

`backend/generated/logs/auditoria_seg17_demo.jsonl`

Comandos utilizados:

```powershell
New-Item -ItemType Directory -Force -Path generated/logs
```

```powershell
python -c "import subprocess, sys; from pathlib import Path; p = Path('generated/logs/auditoria_seg17_demo.jsonl'); f = p.open('wb'); r = subprocess.run([sys.executable, 'scripts/demostrar_auditoria_seg17.py'], stderr=f); f.close(); sys.exit(r.returncode)"
```

Comprobaciones:

```powershell
Get-Content generated/logs/auditoria_seg17_demo.jsonl
```

```powershell
(Get-Content generated/logs/auditoria_seg17_demo.jsonl).Count
```

Resultado observado: 10 registros.

Validación del formato:

```powershell
Get-Content generated/logs/auditoria_seg17_demo.jsonl | ForEach-Object { ConvertFrom-Json -InputObject $_ } | Format-Table evento, resultado, operacion, codigo_http
```

Los diez registros pudieron interpretarse correctamente como objetos JSON.

### 12.1. Exclusión del control de versiones

```powershell
git check-ignore -v generated/logs/auditoria_seg17_demo.jsonl
```

Resultado observado:

```text
.gitignore:60:backend/generated/ generated/logs/auditoria_seg17_demo.jsonl
```

Se comprobó que la ubicación del archivo está excluida del control de versiones.

La demostración sobrescribe el archivo en cada ejecución. No representa un sistema de almacenamiento persistente continuo de la API ni implementa rotación automática.

## 13. Política de protección y conservación

| Control | Política | Estado |
|---|---|---|
| Formato estructurado | JSON y JSON Lines. | Verificado |
| Fecha y hora | UTC. | Verificado |
| Minimización | Campos controlados y exclusión de datos sensibles. | Verificado en pruebas |
| Almacenamiento local | Directorio `backend/generated/logs/`. | Demostrado |
| Exclusión de Git | Regla `backend/generated/`. | Verificado |
| Lectura de bitácoras | Exclusiva para personal autorizado. | Propuesto |
| Escritura de bitácoras | Servicio y recolector autorizados. | Propuesto |
| Conservación de laboratorio | Durante la evaluación académica. | Propuesto |
| Conservación en producción | Periodo inicial de 30 días, sujeto a aprobación. | Propuesto |
| Rotación | Por fecha o tamaño máximo configurable. | Pendiente |
| Protección del almacenamiento | Permisos restringidos y cifrado cuando corresponda. | Pendiente |
| Protección contra alteraciones | Recolección centralizada y mecanismos de integridad. | Pendiente |
| Eliminación | Conforme al periodo de conservación aprobado. | Propuesto |

La exclusión mediante `.gitignore` reduce el riesgo de publicación accidental, pero no sustituye los permisos del sistema operativo ni el cifrado del almacenamiento.

## 14. Evidencias

Directorio de evidencias del Issue:

`docs/seguridad/evidencias/issue_108/`

Se contempla el siguiente índice de capturas, que deberá coincidir con los archivos incorporados al PR:

| Evidencia | Descripción |
|---|---|
| `01_ruff.png` | Análisis de calidad del código. |
| `02_pruebas_auditoria.png` | 34 pruebas específicas aprobadas. |
| `03_cobertura_auditoria.png` | Cobertura del 100 % de los módulos nuevos. |
| `04_pruebas_backend.png` | 344 pruebas aprobadas y cobertura del 94.06 %. |
| `05_bandit.png` | Análisis estático de seguridad. |
| `06_pip_audit.png` | Auditoría de dependencias. |
| `07_validacion_rechazada.png` | Registro de error HTTP 422. |
| `08_error_interno.png` | Registro de error HTTP 500. |
| `09_eventos_auditoria.png` | Generación de diez eventos sintéticos. |

## 15. Limitaciones

- Las pruebas específicas se realizaron con dependencias simuladas y datos sintéticos.
- No se verificó la auditoría de extremo a extremo con Flutter y las bases de datos distribuidas.
- La conservación local se demostró mediante un script independiente.
- No se implementó almacenamiento continuo, rotación automática ni recolección centralizada.
- No se verificaron permisos específicos de archivos de bitácora en el sistema operativo.
- No se implementaron firmas, sellos criptográficos ni almacenamiento inmutable de eventos.
- No se garantiza la ausencia de información sensible en los registros técnicos externos al logger de seguridad.
- Las respuestas de validación conservan el comportamiento original de FastAPI y no se sometieron a una política independiente de sanitización.
- No todos los rechazos de autenticación identifican la operación concreta solicitada.
- No se implementaron identificadores de correlación de solicitudes.
- La cobertura del 100 % se limita a las instrucciones de los dos módulos nuevos.
- La revisión independiente y las verificaciones de GitHub Actions quedan pendientes hasta el PR.

## 16. Conclusiones

Se implementó un mecanismo centralizado de auditoría a nivel de aplicación para registrar eventos de autenticación, autorización, operaciones críticas y errores relevantes en FastAPI.

Las 34 pruebas específicas fueron aprobadas y el conjunto de pruebas del backend alcanzó 344 casos satisfactorios, con una cobertura general del 94.06 %.

Se comprobó la generación, conservación y lectura de diez eventos sintéticos en formato JSON Lines, así como la exclusión del archivo generado del control de versiones.

La implementación proporciona una base funcional para SEG-17 y facilita la revisión de eventos de seguridad. Su integración definitiva deberá complementarse con controles de almacenamiento, acceso, rotación, conservación e integridad durante el despliegue.

## 17. Trazabilidad

- **Rúbrica:** SEG-17.
- **Issue:** #108.
- **Rama:** `feature/seg17-bitacoras-api-tercera-entrega`.
- **Decisión de diseño:** DEC-031.
- **Bitácora de IA:** `docs/bitacora_ia.md`.
- **Commit de implementación:** `27bcb67`.
- **Pull Request:** #112.
- **GitHub Actions:** Python CI #263 aprobado para el commit de implementación.
- **Estado:** Pendiente de integración a main.