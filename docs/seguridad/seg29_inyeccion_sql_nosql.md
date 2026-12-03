# SEG-29 — Validación contra inyección SQL y NoSQL

## 1. Información general

| Campo | Descripción |
|---|---|
| Proyecto | Sistema multiplataforma de cafeterías universitarias de la UAA |
| Materia | Seguridad en Sistemas de Cómputo |
| Identificador | SEG-29 |
| Categoría | Integración |
| Actividad | Verificar validación contra inyección SQL/NoSQL |
| Objetivo | Probar entradas y consultas seguras de API en conjunto con Python |
| Evidencia requerida | Pruebas negativas reproducibles |
| Responsable | Valeria Bernal Salcedo |
| Fecha de validación | 02/12/2026 |
| Issue | #166 |
| Rama | `test/seg29-inyeccion-sql-nosql` |
| Decisión técnica | DEC-049 |
| Estado | Validado localmente; pendiente de integración |

## 2. Objetivo

Validar los mecanismos existentes de protección contra inyecciones SQL y NoSQL del sistema Cafeterías UAA mediante pruebas automatizadas, solicitudes HTTP negativas y comprobaciones reales de persistencia.

Se busca demostrar que las entradas evaluadas se procesan como datos y no como instrucciones arbitrarias, que las estructuras incompatibles con los esquemas son rechazadas y que las operaciones negativas comprobadas no producen modificaciones indebidas en los recursos evaluados.

## 3. Antecedentes

Durante Programación en Python se desarrollaron los repositorios PostgreSQL mediante Psycopg, los esquemas de validación Pydantic y los mecanismos de almacenamiento de eventos analíticos en MongoDB.

También se incorporaron pruebas específicas para verificar la parametrización de consultas y el rechazo de documentos NoSQL inválidos.

| Antecedente | Relación con SEG-29 |
|---|---|
| Issue #67 / PR #70 | Analítica mediante MongoDB |
| Issue #108 / PR #112 | SEG-17: bitácoras de seguridad |
| Issue #145 / PR #151 | SEG-14: autenticación segura |
| Issue #152 | SEG-15: autorización por rol |
| Issue #162 / PR #165 | Criptografía aplicada y gestión de secretos |
| `test_seguridad_sql.py` | Seis pruebas SQL existentes |
| `test_seguridad_nosql.py` | Siete pruebas NoSQL existentes |

No fue necesario modificar los módulos de producción durante SEG-29, debido a que los controles existentes respondieron correctamente en los escenarios comprobados.

## 4. Riesgos evaluados

### 4.1. Inyección SQL

Una inyección SQL puede ocurrir cuando una aplicación incorpora entradas no confiables a una instrucción SQL sin separar correctamente los datos de la estructura de la consulta.

Entre sus posibles consecuencias se encuentran:

- Acceso no autorizado a información.
- Omisión de mecanismos de autenticación.
- Modificaciones indebidas de registros.
- Eliminación de información.
- Alteración de la integridad de la base de datos.

### 4.2. Inyección NoSQL

Una inyección NoSQL puede ocurrir cuando una aplicación acepta estructuras, operadores o expresiones proporcionados por usuarios y los incorpora de forma insegura a consultas o modificaciones de documentos.

En MongoDB se requiere controlar especialmente los tipos de datos, los campos permitidos y la construcción de filtros y operadores.

## 5. Controles existentes

### 5.1. Consultas parametrizadas PostgreSQL

Los repositorios utilizan Psycopg para ejecutar consultas mediante parámetros.

La instrucción SQL se mantiene separada de los valores proporcionados a la operación.

Ejemplo conceptual:

    cursor.execute(
        "SELECT id_usuario FROM usuario WHERE correo = %s",
        (correo,),
    )

El correo se transmite como un valor de consulta, sin concatenarlo directamente a la estructura SQL.

La parametrización de valores no sustituye la validación de identificadores SQL dinámicos cuando estos resulten necesarios.

### 5.2. Validación de entradas mediante FastAPI y Pydantic

Los esquemas existentes comprueban:

- Tipos de datos esperados.
- Identificadores enteros y UUID.
- Estructuras de solicitudes.
- Restricciones de campos.
- Campos adicionales no permitidos en autenticación.

Las solicitudes incompatibles con los esquemas evaluados generan HTTP 422.

### 5.3. Protección del mecanismo de autenticación

El servicio de autenticación consulta las credenciales mediante un repositorio parametrizado y verifica contraseñas mediante Argon2id.

Las credenciales incorrectas producen HTTP 401.

No se genera un token de acceso cuando la autenticación falla.

Se conserva el limitador de intentos implementado en SEG-14.

### 5.4. Validación de documentos MongoDB

El esquema `EventoConsultaDocumento` establece los campos y tipos permitidos para los eventos de analítica.

El repositorio `RepositorioEventosMongo` valida los documentos antes de ejecutar las operaciones de escritura.

Los operadores utilizados en las consultas y actualizaciones se construyen mediante el propio repositorio.

No se utilizan directamente operadores arbitrarios proporcionados mediante documentos de entrada.

### 5.5. Validación previa de lotes

Los documentos del lote se validan antes de ejecutar `bulk_write`.

Cuando un documento no satisface el esquema, se produce una excepción de validación y el lote evaluado no alcanza la operación de escritura.

Este control no equivale a una garantía de atomicidad frente a todos los posibles errores que ocurran después de iniciar una escritura masiva.

## 6. Arquitectura de protección

    Entrada no confiable
            |
            +--------------------------+
            |                          |
            v                          v
    API FastAPI                 Eventos de analítica
            |                          |
            v                          v
    Validación Pydantic         Validación de documentos
            |                          |
            v                          v
    Repositorios Psycopg        Repositorio MongoDB
            |                          |
            v                          v
    Consultas parametrizadas    Operadores controlados
            |                          |
            v                          v
       PostgreSQL                   MongoDB

Las entradas incompatibles con los esquemas deben rechazarse antes de alcanzar las operaciones de persistencia correspondientes.

El componente MongoDB se utiliza para analítica. No dispone actualmente de un endpoint público para insertar directamente estos eventos desde Flutter.

## 7. Archivos incorporados

| Archivo | Finalidad |
|---|---|
| `backend/tests/test_seg29_validacion_api.py` | Pruebas negativas HTTP |
| `backend/tests/test_seg29_documentos_nosql.py` | Pruebas complementarias de documentos MongoDB |
| `backend/scripts/verificar_seg29.py` | Validación real FastAPI y PostgreSQL |
| `backend/scripts/verificar_seg29_mongodb.py` | Validación real del repositorio MongoDB |
| `docs/seguridad/seg29_inyeccion_sql_nosql.md` | Documentación técnica |
| `docs/seguridad/evidencias/issue_166/` | Evidencias y reportes |
| `docs/registro_decisiones.md` | Registro de decisión |
| `docs/bitacora_ia.md` | Registro de asistencia de IA |

No se modificaron los módulos de producción de FastAPI ni los esquemas de persistencia.

## 8. Pruebas automatizadas

### 8.1. Pruebas previamente existentes

| Archivo | Casos |
|---|---:|
| `test_seguridad_sql.py` | 6 |
| `test_seguridad_nosql.py` | 7 |
| Total | 13 |

Estas pruebas verifican mecanismos de parametrización SQL y validación de documentos MongoDB utilizando simulaciones controladas de persistencia.

### 8.2. Nuevas pruebas HTTP

Se incorporaron once pruebas en `test_seg29_validacion_api.py`.

| Grupo | Casos |
|---|---:|
| Estructuras y tipos inválidos en autenticación | 5 |
| Entradas SQL inesperadas en correo | 2 |
| Identificadores inválidos de catálogo | 4 |
| Total | 11 |

Las pruebas comprueban:

- Rechazo de operadores NoSQL en los campos de autenticación.
- Rechazo de listas en campos que requieren cadenas.
- Rechazo de campos adicionales.
- Respuestas uniformes ante credenciales incorrectas.
- Ausencia de tokens en respuestas rechazadas.
- Ausencia de datos sensibles en los errores evaluados.
- Validación de identificadores.
- Procesamiento de entradas SQL inesperadas como valores.

El servicio de autenticación y la validación HTTP son reales, mientras que el repositorio de credenciales se simula durante estas pruebas.

### 8.3. Nuevas pruebas NoSQL

Se incorporaron ocho pruebas en `test_seg29_documentos_nosql.py`.

| Escenario | Resultado |
|---|---|
| Operador en campus | Rechazado |
| Operador en establecimiento | Rechazado |
| Operador en producto | Rechazado |
| Operador en duración | Rechazado |
| Operador en tipo de evento | Rechazado |
| Tipo de evento no permitido | Rechazado |
| Identificador booleano | Rechazado |
| Identificador textual | Rechazado |

Cada documento inválido se coloca entre dos documentos válidos.

Se verifica que el repositorio no invoque `bulk_write` cuando cualquiera de los documentos evaluados incumple el esquema.

### 8.4. Resultados

| Indicador | Resultado |
|---|---:|
| Línea base anterior | 613 pruebas |
| Nuevas pruebas HTTP | 11 aprobadas |
| Nuevas pruebas NoSQL | 8 aprobadas |
| Total de nuevas pruebas SEG-29 | 19 |
| Conjunto específico de pruebas SQL/NoSQL | 32 |
| Suite completa del backend | 632 aprobadas |
| Fallos finales | 0 |
| Advertencias | 1 |
| Tiempo de ejecución final | 22.22 segundos |

Las 32 pruebas específicas corresponden a las 13 existentes y las 19 nuevas. Su aprobación queda incluida en la ejecución general de 632 pruebas.

La advertencia corresponde a la deprecación conocida de Starlette TestClient relacionada con httpx.

## 9. Cobertura de pruebas

Los siguientes resultados corresponden a la ejecución general de pytest con cobertura.

| Módulo | Instrucciones | Sin cubrir | Cobertura |
|---|---:|---:|---:|
| `repositories/credenciales.py` | 15 | 0 | 100 % |
| `repositories/postgresql.py` | 52 | 0 | 100 % |
| `repositories/mongodb.py` | 33 | 8 | 76 % |
| `schemas/eventos.py` | 23 | 0 | 100 % |
| `routers/autenticacion.py` | 49 | 0 | 100 % |
| `routers/productos.py` | 20 | 0 | 100 % |

Cobertura general:

| Indicador | Resultado |
|---|---:|
| Instrucciones totales | 2 266 |
| Instrucciones cubiertas | 2 130 |
| Instrucciones pendientes | 136 |
| Cobertura general | 94.00 % |
| Cobertura mínima requerida | 60 % |

La cobertura de instrucciones no constituye una demostración de ausencia de vulnerabilidades.

## 10. Validación real con FastAPI y PostgreSQL

### 10.1. Entorno

- Windows.
- Python 3.14.7.
- PostgreSQL local.
- Base de datos de desarrollo `cafeterias_uaa_dev`.
- FastAPI y Uvicorn.
- Cliente HTTP httpx.
- Datos y cuentas sintéticas.

La API se ejecuta localmente en:

    http://127.0.0.1:8000

Se utiliza el catálogo PostgreSQL y una cuenta general sintética previamente validada durante SEG-15.

No se requieren permisos administrativos ni operaciones de escritura para este procedimiento.

### 10.2. Script de integración

El archivo `backend/scripts/verificar_seg29.py` permite:

- Consultar el catálogo inicial.
- Calcular una huella SHA-256 de los datos obtenidos.
- Realizar un inicio de sesión legítimo.
- Ejecutar pruebas negativas de autenticación.
- Evaluar estructuras incompatibles con los esquemas.
- Evaluar identificadores inválidos.
- Consultar nuevamente el catálogo.
- Comparar la información inicial y final.
- Generar un reporte JSON de resultados.

La contraseña se solicita mediante `getpass`.

Los resultados no registran deliberadamente contraseñas, JWT ni cadenas de conexión.

### 10.3. Resultados HTTP

| ID | Escenario | Esperado | Obtenido |
|---|---|---:|---:|
| HTTP-01 | Inicio de sesión legítimo | 200 | 200 |
| HTTP-02 | Expresión SQL en correo | 401 | 401 |
| HTTP-03 | Expresión SQL en contraseña | 401 | 401 |
| HTTP-04 | Operador NoSQL en correo | 422 | 422 |
| HTTP-05 | Operador NoSQL en contraseña | 422 | 422 |
| HTTP-06 | Campo adicional no permitido | 422 | 422 |
| HTTP-07 | Expresión SQL en campus | 422 | 422 |
| HTTP-08 | Identificador de establecimiento inválido | 422 | 422 |
| HTTP-09 | Comilla en identificador de campus | 422 | 422 |
| HTTP-10 | Comparación del catálogo | Idéntico | Idéntico |

Resultado: diez comprobaciones aprobadas y cero fallidas.

Los escenarios de autenticación negativa no generaron tokens de acceso.

### 10.4. Interacción con SEG-14

Durante la ejecución se alcanzó el límite temporal de autenticación establecido en SEG-14.

El script recibió HTTP 429, respetó el encabezado Retry-After y esperó 61 segundos antes de continuar.

La ejecución finalizó satisfactoriamente.

No se desactivó ni modificó el limitador de autenticación.

### 10.5. Alcance de las comprobaciones NoSQL en API

Los operadores y estructuras NoSQL enviados al endpoint de autenticación fueron rechazados mediante la validación de FastAPI y Pydantic.

La autenticación utiliza PostgreSQL.

Por tanto, estas comprobaciones acreditan la validación HTTP de estructuras inesperadas y no deben presentarse como consultas ejecutadas directamente contra MongoDB.

## 11. Conservación de la integridad del catálogo

Se obtuvieron los siguientes resultados:

| Indicador | Antes | Después |
|---|---:|---:|
| Productos devueltos por la API | 11 | 11 |
| Huella SHA-256 | Coincidente | Coincidente |

SHA-256 inicial:

    a42d8eb6812c93a1dcc900fc2d0bcc1ca9e82a9e3be9052e40bc94f3ed16e561

SHA-256 final:

    a42d8eb6812c93a1dcc900fc2d0bcc1ca9e82a9e3be9052e40bc94f3ed16e561

Para calcular las huellas se ordenaron las representaciones JSON de los productos y se utilizaron claves ordenadas durante su serialización.

La coincidencia demuestra que el catálogo observado mediante la API permaneció sin diferencias entre las dos consultas.

La comprobación no cubre todas las tablas PostgreSQL ni permite descartar modificaciones transitorias entre ambas lecturas.

## 12. Laboratorio aislado MongoDB

### 12.1. Infraestructura utilizada

| Recurso | Configuración |
|---|---|
| Docker Desktop | 4.85.0 |
| Docker Engine | 29.6.2 |
| Docker Compose | 5.3.1 |
| Proyecto Compose | `cafeterias-seg29` |
| Contenedor | `cafeterias-seg29-mongodb-1` |
| Imagen | `mongo:8.0.38-noble` |
| Puerto publicado | `127.0.0.1:27018` |
| Puerto interno | 27017 |
| Red | `cafeterias-seg29_default` |
| Volumen | `cafeterias-seg29_mongo_datos_analiticos` |
| Base | `cafeterias_uaa_analitica` |
| Colección | `eventos_consulta` |

Se reutilizó la configuración Compose existente con un nombre de proyecto independiente.

Antes de iniciar el laboratorio se verificó que no existieran contenedores ni volúmenes previos asociados al proyecto `cafeterias-seg29`.

También se comprobó que el puerto 27018 no tuviera un servicio TCP accesible.

Docker creó una red, un volumen y un contenedor independientes.

No se intervino sobre el contenedor FastAPI existente, publicado en el puerto 8001.

### 12.2. Medidas de aislamiento

- Uso de infraestructura local propia.
- Puerto MongoDB publicado exclusivamente en loopback.
- Volumen independiente del entorno original de analítica.
- Credenciales de aplicación conservadas fuera del repositorio.
- Confirmación explícita del laboratorio antes de realizar escrituras.
- Verificación de colección inicialmente vacía.
- Uso exclusivo de documentos sintéticos.
- Ausencia de operaciones destructivas.

### 12.3. Script de validación

El archivo `backend/scripts/verificar_seg29_mongodb.py` utiliza el repositorio real `RepositorioEventosMongo`.

El script verifica la conexión, comprueba la colección inicialmente vacía y crea los índices correspondientes.

Después realiza una escritura legítima de control y ejecuta cinco pruebas negativas.

Para cada prueba negativa se comprueba:

1. Rechazo del documento mediante ValidationError.
2. Conservación del contenido completo de la colección.
3. Ausencia de documentos adicionales.

### 12.4. Control positivo

| Indicador | Resultado |
|---|---:|
| Documentos insertados | 1 |
| Documentos previamente encontrados | 0 |
| Documentos existentes antes de las pruebas negativas | 1 |

Este control demuestra que el entorno y el repositorio permiten una escritura legítima.

### 12.5. Pruebas negativas reales

| ID | Escenario | Documento rechazado | Colección sin cambios |
|---|---|---|---|
| MONGO-01 | Campo `$where` inesperado | Sí | Sí |
| MONGO-02 | Operador en identificador | Sí | Sí |
| MONGO-03 | Operador en resultado | Sí | Sí |
| MONGO-04 | Campo `$set` inesperado | Sí | Sí |
| MONGO-05 | Operador en campus | Sí | Sí |

Resultado:

| Indicador | Valor |
|---|---:|
| Pruebas negativas | 5 |
| Aprobadas | 5 |
| Fallidas | 0 |
| Documentos iniciales | 1 |
| Documentos finales | 1 |

En las cinco comprobaciones se conservó íntegramente el contenido de la colección evaluada.

La validación demuestra el comportamiento del repositorio Python conectado a MongoDB real. Los documentos inválidos se rechazaron en la capa de validación, antes de su escritura.

No demuestra el rechazo de esas mismas estructuras cuando se introducen directamente en el motor sin pasar por el repositorio.

### 12.6. Finalización del laboratorio

El contenedor se detuvo correctamente mediante:

    docker compose -p cafeterias-seg29 stop

Se conservaron el volumen y el documento sintético de control.

No se utilizaron comandos de eliminación global de recursos Docker.

La siguiente ejecución requiere preparar nuevamente una colección vacía o un laboratorio independiente. El script se detiene si detecta documentos previos.

## 13. Auditoría de seguridad

SEG-29 reutiliza los mecanismos de auditoría desarrollados en SEG-17 y fortalecidos en SEG-14.

Las rutas evaluadas disponen de mecanismos de registro relacionados con autenticación, rechazo de credenciales, límites de intentos y errores de validación.

Las respuestas HTTP y los reportes generados constituyen las evidencias principales de este Issue.

Los registros de Uvicorn conservados por la responsable complementan la validación.

No deben incorporarse contraseñas, JWT, cadenas de conexión ni información personal real a las evidencias.

## 14. Verificaciones de calidad y seguridad

### 14.1. Ruff

Comando:

    python -m ruff check src tests scripts

Resultado:

    All checks passed!

### 14.2. Bandit sobre el backend

| Indicador | Resultado |
|---|---:|
| Líneas analizadas | 6 180 |
| Líneas excluidas mediante #nosec | 0 |
| Archivos omitidos | 0 |
| Hallazgos altos | 0 |
| Hallazgos medios | 0 |
| Hallazgos bajos | 4 |

Hallazgos preexistentes:

| Código | Archivo | Línea |
|---|---|---:|
| B101 | `dependencies.py` | 86 |
| B101 | `dependencies.py` | 100 |
| B101 | `dependencies.py` | 169 |
| B311 | `etl/generador_sintetico.py` | 42 |

Las aserciones corresponden a comprobaciones de DSN.

El generador pseudoaleatorio se utiliza exclusivamente para generar datos sintéticos reproducibles, no para operaciones criptográficas.

Los hallazgos se conservan documentados para su tratamiento posterior cuando corresponda.

### 14.3. Bandit sobre los scripts SEG-29

Comando:

    python -m bandit scripts/verificar_seg29.py scripts/verificar_seg29_mongodb.py

| Indicador | Resultado |
|---|---:|
| Líneas analizadas | 444 |
| Hallazgos altos | 0 |
| Hallazgos medios | 0 |
| Hallazgos bajos | 0 |
| Archivos omitidos | 0 |

No se identificaron hallazgos dentro del alcance del análisis efectuado sobre los nuevos scripts.

### 14.4. pip-audit

Resultado:

    No known vulnerabilities found

No se identificaron vulnerabilidades conocidas en las dependencias auditables.

El paquete interno `cafeterias-uaa-api` versión 0.1.0 no pudo auditarse mediante PyPI, debido a que no está publicado en dicho repositorio.

## 15. Reproducción de pruebas

Desde `backend`, con el entorno virtual activado.

### Pruebas específicas

    python -m pytest tests/test_seguridad_sql.py tests/test_seguridad_nosql.py tests/test_seg29_validacion_api.py tests/test_seg29_documentos_nosql.py -v

### Suite completa

    python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60

### Integración FastAPI y PostgreSQL

Configurar previamente:

- DATABASE_URL_AUTH.
- DATABASE_URL.
- CAFETERIAS_JWT_SECRET.
- CATALOGO_DATA_SOURCE con valor postgres.

Utilizar exclusivamente una base local de desarrollo y una cuenta sintética.

Iniciar el servidor:

    python -m uvicorn cafeterias_api.main:app --host 127.0.0.1 --port 8000

En otra terminal:

    python scripts/verificar_seg29.py

### Integración MongoDB

Verificar Docker Desktop y la disponibilidad del puerto 27018.

Desde `backend/mongodb`:

    docker compose -p cafeterias-seg29 up -d

    docker compose -p cafeterias-seg29 ps

Verificar que el entorno corresponda a un laboratorio aislado con colección vacía.

Desde `backend`:

    python -m scripts.verificar_seg29_mongodb

Introducir la confirmación SEG29 únicamente después de verificar el aislamiento.

Conservar los resultados y detener el contenedor:

    docker compose -p cafeterias-seg29 stop

Este último comando debe ejecutarse desde `backend/mongodb`.

## 16. Limitaciones y riesgos residuales

### 16.1. Pruebas SQL

- Las pruebas automatizadas de parametrización utilizan conexiones y cursores simulados.
- Las comprobaciones reales se limitan a FastAPI y una instancia PostgreSQL local.
- Las entradas evaluadas constituyen una selección de escenarios negativos.
- No se demuestra resistencia absoluta frente a todas las variantes de inyección.
- La parametrización de valores no resuelve automáticamente los riesgos asociados a identificadores SQL dinámicos.

### 16.2. Pruebas NoSQL

- Las pruebas automatizadas del repositorio MongoDB utilizan un cliente simulado.
- Las pruebas reales se efectuaron mediante un contenedor independiente y una colección de laboratorio.
- La validación previa del lote no garantiza atomicidad frente a todos los errores durante `bulk_write`.
- Los documentos negativos se rechazaron mediante Pydantic antes de llegar a la escritura en MongoDB.
- No se acredita que el motor rechace todas las estructuras inválidas cuando se utiliza directamente sin pasar por el repositorio.
- No existe actualmente un endpoint público para insertar eventos analíticos desde Flutter.
- Las estructuras NoSQL evaluadas en el login corresponden a validación de entradas HTTP, no a consultas MongoDB.

### 16.3. Integridad y alcance

- La comparación SHA-256 acredita únicamente la conservación del catálogo devuelto por la API.
- No se realizó una comparación exhaustiva de todas las tablas PostgreSQL.
- Las pruebas no son destructivas.
- No se realizaron pruebas sobre infraestructura ajena.
- No se acredita el comportamiento de todos los nodos distribuidos.
- El laboratorio MongoDB no sustituye una validación integral de producción.
- No se realizaron pruebas completas de extremo a extremo desde Flutter.
- Las comprobaciones no sustituyen el análisis de vulnerabilidades de SEG-27 y SEG-28.

### 16.4. Herramientas de seguridad

- Se conservan cuatro hallazgos bajos preexistentes de Bandit.
- pip-audit no pudo evaluar el paquete interno.
- La cobertura no demuestra ausencia de vulnerabilidades.
- Los análisis corresponden a las versiones y dependencias disponibles durante la ejecución.
- GitHub Actions y la revisión independiente deben completarse mediante el PR.

## 17. Índice de evidencias

Directorio:

`docs/seguridad/evidencias/issue_166/`

| Archivo | Contenido |
|---|---|
| `01_linea_base.png` | Suite inicial |
| `02_pruebas_existentes.png` | Pruebas SQL y NoSQL existentes |
| `03_pruebas_seg29.png` | 19 pruebas nuevas |
| `04_suite_inyeccion.png` | Conjunto específico de 32 pruebas |
| `05_cobertura_especifica.png` | Cobertura de repositorios y API |
| `06_conexiones_postgresql.png` | Conexiones locales |
| `07_control_positivo_login.png` | Autenticación válida |
| `08_pruebas_sql_reales.png` | Rechazos HTTP 401 |
| `09_validacion_nosql_api.png` | Rechazos HTTP 422 |
| `10_identificadores_invalidos.png` | Validación de parámetros |
| `11_integridad_catalogo.png` | Huellas SHA-256 coincidentes |
| `12_resultados_integracion.png` | Diez comprobaciones HTTP |
| `13_auditoria.png` | Registros relacionados |
| `14_mongodb_aislado.png` | Contenedor y volumen independientes |
| `15_mongodb_pruebas.png` | Cinco pruebas negativas reales |
| `resultados_seg29.json` | Reporte de integración HTTP |
| `resultados_seg29_mongodb.json` | Reporte de integración MongoDB |

Las evidencias deben revisarse antes de incorporarse al repositorio.

## 18. Cumplimiento de la rúbrica

| Requisito | Evidencia |
|---|---|
| Validación contra inyección SQL | Consultas parametrizadas y pruebas negativas HTTP |
| Validación contra inyección NoSQL | Esquemas de documentos y comprobaciones reales del repositorio |
| Probar entradas y consultas seguras de API | Diez comprobaciones FastAPI y PostgreSQL |
| Pruebas negativas reproducibles | 19 pruebas nuevas y scripts de integración |
| Conservación de recursos evaluados | Comparación SHA-256 y comprobación de colección MongoDB |

La validación técnica local de SEG-29 se considera satisfactoria dentro del alcance descrito.

## 19. Conclusiones

Se validaron los mecanismos existentes de protección contra inyección SQL y NoSQL de Cafeterías UAA.

Se incorporaron 19 pruebas automatizadas nuevas, alcanzando una suite completa de 632 pruebas aprobadas y una cobertura general del 94.00 %.

La integración real con FastAPI y PostgreSQL produjo diez comprobaciones satisfactorias y confirmó la conservación del catálogo observado.

La integración real con MongoDB produjo cinco pruebas negativas satisfactorias, conservando íntegramente el documento legítimo de control.

No se requirieron modificaciones en los módulos de producción.

Las limitaciones y riesgos residuales quedaron documentados para las siguientes actividades de análisis de vulnerabilidades.

SEG-29 constituye la última actividad del bloque 2 de Seguridad de la aplicación y los datos.

## 20. Trazabilidad

- Rúbrica: SEG-29.
- Issue: #166.
- Rama: `test/seg29-inyeccion-sql-nosql`.
- Decisión técnica: DEC-049.
- Documentación: `docs/seguridad/seg29_inyeccion_sql_nosql.md`.
- Evidencias: `docs/seguridad/evidencias/issue_166/`.
- Bitácora IA: `docs/bitacora_ia.md`.