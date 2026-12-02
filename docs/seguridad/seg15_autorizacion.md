# SEG-15 — Autorización por rol y aislamiento entre establecimientos

## 1. Información general

| Campo | Descripción |
|---|---|
| Proyecto | Sistema multiplataforma de cafeterías universitarias de la UAA |
| Área | Seguridad en Sistemas de Cómputo |
| Identificador de rúbrica | SEG-15 |
| Categoría | Acceso |
| Actividad | Autorizar operaciones por rol |
| Objetivo | Asegurar que cada negocio edite solo sus propios productos y menús |
| Evidencia requerida | Pruebas de autorización cruzada |
| Responsable | Valeria Bernal Salcedo |
| Fecha de validación | 02/12/2026 |
| Issue | #152 |
| Rama | `feature/seg15-autorizacion-cruzada` |
| Decisión técnica | DEC-041 |
| Estado | Validado localmente; pendiente de integración |

## 2. Objetivo

Validar los mecanismos de autorización existentes en Cafeterías UAA para garantizar que los responsables de establecimientos únicamente puedan administrar los productos, menús e imágenes correspondientes a los establecimientos que tienen asignados.

Se busca comprobar tanto las operaciones legítimas como los intentos de acceso cruzado, la manipulación de identificadores, la protección de productos compartidos y la revocación de permisos administrativos.

## 3. Antecedentes

Durante el desarrollo de Programación en Python se implementaron servicios de administración de catálogo, repositorios PostgreSQL, gestión de responsables y autenticación mediante JWT.

SEG-15 reutiliza estos componentes y complementa su validación mediante pruebas específicas de seguridad.

| Antecedente | Relación con SEG-15 |
|---|---|
| Issue #64 | Administración de productos y menús |
| Issue #108 / PR #112 | SEG-17: bitácoras de seguridad |
| Issue #116 | Registro de usuarios generales |
| Issue #124 / PR #126 | Gestión de responsables |
| Issue #138 | Gestión de imágenes de productos |
| Issue #145 / PR #151 | SEG-14: autenticación segura |
| SEG-22 | Gestión y protección de secretos |

No fue necesario rediseñar los mecanismos de autorización ni modificar los módulos de producción, debido a que los controles principales ya estaban implementados.

## 4. Modelo de autorización

### 4.1. Roles

| ID | Rol | Permisos |
|---:|---|---|
| 1 | USUARIO_GENERAL | Operaciones generales del sistema, sin administración de catálogo |
| 2 | ADMIN_ESTABLECIMIENTO | Administración de establecimientos activos asignados |
| 3 | ADMIN_GENERAL | Administración de establecimientos activos, conforme a las reglas de integridad del catálogo |

Los roles pueden coexistir en una misma cuenta.

El JWT acredita la identidad del usuario, pero no incluye los permisos administrativos como una fuente definitiva de autorización.

Los roles y asignaciones se consultan en PostgreSQL.

### 4.2. Matriz de autorización

| Actor | Establecimiento A | Establecimiento B |
|---|---|---|
| Responsable A | Permitido | Denegado |
| Responsable B | Denegado | Permitido |
| Usuario general | Denegado | Denegado |
| Responsable sin asignación | Denegado | Denegado |
| Administrador general | Permitido | Permitido |
| Usuario sin JWT válido | No autenticado | No autenticado |

La autorización sobre un establecimiento no implica que cualquier producto pueda modificarse utilizando su identificador.

También se comprueba la asociación efectiva entre el producto y el establecimiento.

## 5. Arquitectura de autorización

El flujo de una operación administrativa es:

    Flutter / Swagger / Cliente HTTP
                |
                v
        Endpoint administrativo
                |
                v
          Validación de JWT
                |
                v
        Identidad del usuario
                |
                v
    ServicioAdministracionCatalogo
                |
                v
       Verificación de permisos
                |
         +------+------+
         |             |
      Permitir       HTTP 403
         |
         v
    RepositorioAdministracionPostgres
         |
         v
    Transacción SERIALIZABLE
         |
         v
    Revalidación de permisos
         |
         v
    Comprobación de asociación del recurso
         |
         v
    Escritura autorizada o rechazo

La identidad se obtiene del campo `sub` de un JWT validado.

No se permite sustituir la identidad del actor mediante un campo arbitrario en la solicitud.

## 6. Autorización mediante PostgreSQL

### 6.1. Consulta de permisos

El módulo `repositories/permisos.py` utiliza una consulta parametrizada que comprueba:

- Existencia del usuario.
- Existencia del establecimiento.
- Estado activo del establecimiento.
- Rol administrativo vigente.
- Asignación del responsable al establecimiento solicitado.

Un usuario con rol 3 puede administrar establecimientos activos.

Un usuario con rol 2 requiere además una relación correspondiente en `usuario_establecimiento`.

La ausencia de dichas condiciones produce una denegación de acceso.

### 6.2. Verificación en el servicio

`ServicioAdministracionCatalogo` realiza una comprobación preliminar antes de coordinar operaciones de escritura.

Las operaciones protegidas incluyen:

- Registro de productos.
- Edición de datos generales.
- Modificación de precio y disponibilidad.
- Subida y actualización de imágenes.

Cuando no existe autorización, se produce `PermisoDenegado`, traducido a HTTP 403 por la API.

### 6.3. Revalidación transaccional

`RepositorioAdministracionPostgres` vuelve a verificar los permisos utilizando la misma conexión y transacción en la que se ejecutará la escritura.

Se utiliza el nivel de aislamiento `SERIALIZABLE`.

La comprobación de permisos precede a las instrucciones de modificación.

Las pruebas automatizadas verificaron el rechazo previo a la escritura cuando el permiso no existe dentro de la transacción.

Esta validación no constituye una demostración exhaustiva de todas las posibles carreras concurrentes entre revocación de permisos y escrituras.

## 7. Protección de recursos entre establecimientos

### 7.1. Creación de productos

La creación requiere autorización sobre el establecimiento indicado.

El producto y su asociación inicial al menú se registran dentro de una misma transacción.

Los responsables no pueden crear productos para establecimientos ajenos.

### 7.2. Edición de productos

La edición de los datos generales comprueba:

1. Autorización sobre el establecimiento.
2. Existencia de una asociación entre el producto y dicho establecimiento.
3. Ausencia de asociaciones del mismo producto con otros establecimientos.

Si se proporciona un identificador de producto ajeno junto con un establecimiento autorizado, la operación no se completa.

Se utiliza HTTP 404 para indicar que el producto no existe o no es editable en el contexto solicitado.

### 7.3. Protección de productos compartidos

Un producto puede estar asociado a más de un establecimiento mediante la tabla `menu`.

Sus datos generales pertenecen al registro global de `producto`.

Para evitar que un establecimiento altere información utilizada por otros negocios, la edición de datos generales y la actualización de imágenes se rechazan cuando el producto se encuentra compartido.

Esta restricción también se aplica al administrador general mediante los endpoints actuales.

### 7.4. Menús independientes

Los precios y la disponibilidad se almacenan mediante la asociación entre establecimiento y producto.

La actualización de un menú utiliza ambos identificadores.

Por tanto, un producto compartido puede tener precios y disponibilidad independientes en cada establecimiento.

Un responsable autorizado puede modificar su propia asociación sin modificar las asociaciones correspondientes a otros negocios.

### 7.5. Imágenes de productos

La operación de subida de imágenes requiere autorización sobre el establecimiento.

El repositorio comprueba nuevamente el permiso y la posibilidad de editar el producto.

Si la actualización no puede completarse, el servicio procura eliminar el archivo nuevo que no quedó confirmado en PostgreSQL.

Las pruebas verificaron el rechazo de imágenes para establecimientos ajenos y productos compartidos.

## 8. Contrato de la API

| Método | Ruta | Resultado autorizado |
|---|---|---:|
| POST | `/api/v1/admin/productos` | 201 |
| PUT | `/api/v1/admin/establecimientos/{id_establecimiento}/productos/{id_producto}` | 204 |
| PATCH | `/api/v1/admin/establecimientos/{id_establecimiento}/productos/{id_producto}/menu` | 204 |
| POST | `/api/v1/admin/establecimientos/{id_establecimiento}/productos/{id_producto}/imagen` | 200 |

Códigos relacionados:

| HTTP | Significado |
|---:|---|
| 200 | Operación satisfactoria |
| 201 | Recurso creado |
| 204 | Modificación satisfactoria sin cuerpo |
| 401 | Autenticación ausente o inválida |
| 403 | Actor autenticado sin autorización |
| 404 | Recurso inexistente o no editable |
| 409 | Conflicto de integridad |
| 422 | Datos o referencias inválidos |
| 429 | Límite temporal de login, correspondiente a SEG-14 |
| 503 | Conflicto transaccional temporal u otra condición contemplada por la ruta |

No se modificó el contrato existente utilizado por Flutter.

## 9. Revocación de permisos

El mecanismo de autorización consulta los permisos vigentes independientemente de la vigencia del JWT.

La gestión de responsables permite revocar una asignación administrativa mediante la API protegida.

Se comprobó el siguiente flujo:

1. Autenticar al responsable B.
2. Realizar una operación permitida.
3. Revocar su asignación mediante una cuenta con rol ADMIN_GENERAL.
4. Conservar exactamente el mismo JWT del responsable B.
5. Consultar su perfil.
6. Comprobar el rechazo de nuevas operaciones administrativas.
7. Restaurar la asignación.
8. Comprobar nuevamente una operación autorizada.

El JWT continuó siendo válido para identificar al usuario, pero las operaciones administrativas fueron rechazadas mientras el permiso estuvo revocado.

La revocación de permisos no equivale a revocación criptográfica del JWT.

## 10. Auditoría de seguridad

Se reutilizan los mecanismos de auditoría desarrollados en SEG-17.

Las operaciones administrativas generan eventos estructurados de éxito o rechazo.

Se comprobó mediante pruebas automatizadas el registro de:

- Evento `acceso_denegado`.
- Resultado `denegado`.
- Operación administrativa correspondiente.
- Identificador del actor autenticado.
- Código HTTP 403.

También se verificó que el evento evaluado no incluyera la clave JWT ni el encabezado de autorización completo.

Los registros de Uvicorn y las evidencias de auditoría complementan las respuestas HTTP de las pruebas de integración.

La auditoría existente no constituye por sí sola un historial exhaustivo de todas las modificaciones por recurso.

## 11. Archivos incorporados

| Archivo | Finalidad |
|---|---|
| `backend/tests/test_seg15_autorizacion_cruzada.py` | Matriz de autorización HTTP y pruebas complementarias |
| `backend/tests/test_seg15_autorizacion_transaccional.py` | Verificación del orden de autorización y escritura |
| `backend/scripts/verificar_seg15.py` | Validación real contra FastAPI y PostgreSQL |
| `docs/seguridad/seg15_autorizacion.md` | Documentación técnica |
| `docs/seguridad/evidencias/issue_152/` | Evidencias sanitizadas y reporte |
| `docs/registro_decisiones.md` | Registro de decisión técnica |
| `docs/bitacora_ia.md` | Registro de asistencia de IA |

Los módulos de producción de FastAPI se conservaron sin modificaciones.

## 12. Pruebas automatizadas

### 12.1. Autorización cruzada

Se incorporaron 66 pruebas HTTP utilizando la aplicación FastAPI, la validación de JWT y los servicios de negocio existentes.

Las dependencias de persistencia se sustituyen por simulaciones controladas.

| Grupo | Casos |
|---|---:|
| Operaciones autorizadas | 16 |
| Operaciones denegadas | 24 |
| Solicitudes sin JWT | 4 |
| Solicitudes con JWT inválido | 4 |
| Establecimiento propio con producto ajeno | 6 |
| Protección de productos compartidos | 4 |
| Menús propios de productos compartidos | 2 |
| Revocación con JWT vigente | 4 |
| Rechazo de identidad arbitraria | 1 |
| Auditoría de autorización cruzada | 1 |
| Total | 66 |

### 12.2. Autorización transaccional

Se incorporaron 12 pruebas utilizando conexiones y cursores PostgreSQL simulados.

| Grupo | Casos |
|---|---:|
| Permiso falso o inexistente antes de la escritura | 8 |
| Permiso validado dentro de la transacción | 4 |
| Total | 12 |

Se comprueba el nivel de aislamiento configurado, la ejecución previa de la consulta de autorización y la ausencia de escrituras cuando el permiso es denegado.

### 12.3. Resultados

| Indicador | Resultado |
|---|---:|
| Línea base del backend | 504 pruebas |
| Nuevas pruebas HTTP | 66 |
| Nuevas pruebas transaccionales | 12 |
| Total de pruebas nuevas SEG-15 | 78 |
| Suite específica combinada | 163 aprobadas |
| Suite completa del backend | 582 aprobadas |
| Fallos finales | 0 |
| Advertencias | 1 |

La advertencia corresponde a la deprecación conocida de Starlette TestClient relacionada con httpx.

## 13. Cobertura

### 13.1. Cobertura específica

| Módulo | Instrucciones | Sin cubrir | Cobertura reportada |
|---|---:|---:|---:|
| `repositories/administracion.py` | 61 | 4 | 93 % |
| `repositories/permisos.py` | 12 | 0 | 100 % |
| `routers/administracion.py` | 72 | 18 | 75 % |
| `routers/imagenes.py` | 48 | 4 | 92 % |
| `services/administracion.py` | 51 | 5 | 90 % |
| Total | 244 | 31 | 87 % |

La suite específica cubre 213 de 244 instrucciones.

Parte de las instrucciones pendientes del router administrativo corresponde a la gestión de estados de pedidos, no al alcance principal de autorización de productos y menús.

### 13.2. Cobertura general del backend

| Indicador | Resultado |
|---|---:|
| Instrucciones totales | 2 178 |
| Instrucciones cubiertas | 2 045 |
| Instrucciones pendientes | 133 |
| Cobertura general | 93.89 % |
| Cobertura mínima exigida | 60 % |

La suite completa de 582 pruebas fue aprobada en 20.56 segundos durante la verificación local final.

La cobertura de instrucciones no demuestra por sí sola la ausencia de vulnerabilidades.

## 14. Validación real de integración

### 14.1. Entorno

- Windows.
- Python 3.14.7.
- PostgreSQL 18.7.
- Base local `cafeterias_uaa_dev`.
- FastAPI y Uvicorn.
- Swagger UI.
- PowerShell.
- Cliente HTTP httpx.
- Datos y cuentas sintéticas.

El servidor se ejecutó exclusivamente en:

    http://127.0.0.1:8000

### 14.2. Separación de credenciales técnicas

Se utilizaron las conexiones correspondientes a:

| Usuario PostgreSQL | Finalidad |
|---|---|
| `cafeterias_auth` | Autenticación y perfiles |
| `cafeterias_api` | Lectura de catálogo |
| `cafeterias_writer` | Escritura de catálogo y consulta de permisos |
| `cafeterias_responsables` | Administración de asignaciones |

Las cadenas de conexión y las claves JWT se conservaron fuera del repositorio.

### 14.3. Cuentas utilizadas

| Actor | Cuenta sintética |
|---|---|
| Responsable A | `gestor.demo@example.invalid` |
| Responsable B | `otro.gestor.demo@example.invalid` |
| Usuario general | `registro.demo.116@example.invalid` |
| Administrador general | `val@example.invalid` |

Se comprobó mediante `/api/v1/auth/me` que los responsables disponían de asignaciones diferentes.

### 14.4. Preparación del catálogo

Se reutilizó un establecimiento existente de demostración y se incorporó temporalmente un segundo establecimiento sintético dentro de la misma cafetería.

Se prepararon tres productos específicos:

- Producto exclusivo del establecimiento A.
- Producto exclusivo del establecimiento B.
- Producto compartido entre ambos establecimientos.

El producto compartido se registró con precios independientes en cada menú.

Los datos se identificaron mediante el prefijo `SEG15 DEMO`.

### 14.5. Script de validación

El script `backend/scripts/verificar_seg15.py` ejecuta solicitudes HTTP contra el servidor real.

Solicita las contraseñas mediante `getpass`, obtiene los JWT y verifica los perfiles antes de realizar operaciones administrativas.

El script respeta el límite de autenticación implementado en SEG-14 mediante el encabezado Retry-After y un número acotado de reintentos ante HTTP 429.

No se realizan reintentos automáticos de contraseñas rechazadas con HTTP 401.

Los resultados se conservan en un reporte JSON que contiene los escenarios y códigos HTTP, sin registrar deliberadamente contraseñas ni JWT.

El reporte debe revisarse antes de incorporarse al repositorio.

### 14.6. Resultados de integración

| Grupo de comprobaciones | Casos | Aprobadas |
|---|---:|---:|
| Operaciones propias A y B | 8 | 8 |
| Autorización cruzada y usuario general | 16 | 16 |
| Producto ajeno con establecimiento propio | 6 | 6 |
| Protección de producto compartido | 4 | 4 |
| Menús independientes de producto compartido | 2 | 2 |
| Administrador general | 8 | 8 |
| JWT ausente o inválido | 8 | 8 |
| Revocación con JWT vigente | 4 | 4 |
| Permiso restaurado | 1 | 1 |
| Total | 57 | 57 |

Resultado final reportado por la responsable: 57 comprobaciones aprobadas y cero fallidas.

Las comprobaciones de autenticación, consulta de perfiles, revocación y restauración de asignaciones complementan el conjunto de 57 operaciones.

Estas pruebas de integración se contabilizan por separado de las 582 pruebas automatizadas de pytest.

### 14.7. Resultados esperados y observados

| Escenario | HTTP |
|---|---:|
| Crear producto autorizado | 201 |
| Editar producto autorizado | 204 |
| Modificar menú propio | 204 |
| Subir imagen autorizada | 200 |
| Operación de responsable sobre establecimiento ajeno | 403 |
| Operación administrativa de usuario general | 403 |
| Identificador de producto ajeno con establecimiento propio | 404 |
| Edición de producto compartido | 404 |
| Subida de imagen a producto compartido | 404 |
| Solicitud sin JWT | 401 |
| Solicitud con JWT inválido | 401 |
| Operación posterior a revocación | 403 |
| Operación tras restauración de permiso | 204 |

## 15. Integridad de datos

Se realizaron consultas PostgreSQL posteriores a las pruebas para comprobar los indicadores seleccionados de integridad.

Los escenarios fueron diseñados para utilizar valores diferenciados en las modificaciones autorizadas y denegadas.

Los valores finales previstos en el procedimiento son:

| Producto | Establecimiento | Precio |
|---|---|---:|
| Exclusivo A | A | 55.00 |
| Exclusivo B | B | 56.00 |
| Compartido | A | 27.00 |
| Compartido | B | 32.00 |

Se verificó la ausencia de modificaciones indebidas de precio a 99.00, la protección de los datos generales del producto compartido y la ausencia de productos creados por el usuario general.

Las consultas y valores efectivamente observados se respaldan mediante las evidencias de PostgreSQL.

Estas comprobaciones corresponden a indicadores seleccionados y no constituyen una comparación exhaustiva de todas las tablas y campos después de cada solicitud.

## 16. Incidencias y resolución

### 16.1. INC-SEG15-01 — Credenciales sintéticas rechazadas

Durante la preparación se recibieron respuestas HTTP 401 al autenticar cuentas sintéticas.

Se revisaron las cuentas y se realizaron los ajustes locales necesarios en sus credenciales de prueba.

No se modificó la implementación de autenticación ni los roles para corregir las contraseñas.

Las cuatro identidades terminaron autenticándose correctamente.

### 16.2. INC-SEG15-02 — Límite temporal de autenticación

Las ejecuciones sucesivas alcanzaron el límite de cinco intentos por cliente en 60 segundos establecido en SEG-14.

El servidor respondió HTTP 429.

Se adaptó el script de validación para respetar Retry-After y permitir reintentos acotados tras la espera correspondiente.

No se desactivó ni se modificó el limitador de producción.

### 16.3. INC-SEG15-03 — Referencia de categoría incorrecta

La primera ejecución completa produjo 49 comprobaciones aprobadas y ocho respuestas HTTP 422 inesperadas en las operaciones autorizadas de creación y edición de productos.

El patrón de resultados apuntó a la referencia de categoría suministrada al script.

Se revisó la categoría mediante consultas PostgreSQL y se incorporó información de diagnóstico adicional al script.

Tras ajustar los datos de entrada y repetir la validación, la responsable reportó las 57 comprobaciones satisfactorias.

Los controles de autorización cruzada, protección de recursos y revocación ya habían respondido correctamente en la primera ejecución completa.

No fue necesario modificar los módulos de producción.

## 17. Verificaciones de calidad y seguridad

### 17.1. Ruff

    python -m ruff check src tests scripts

Resultado:

    All checks passed!

### 17.2. Bandit

    python -m bandit -r src/cafeterias_api -ll -ii
    python -m bandit -r src/cafeterias_api

| Indicador | Resultado |
|---|---:|
| Líneas analizadas | 5 963 |
| Líneas excluidas mediante #nosec | 0 |
| Archivos omitidos | 0 |
| Hallazgos altos | 0 |
| Hallazgos medios | 0 |
| Hallazgos bajos | 4 |

Hallazgos preexistentes:

| Código | Archivo | Línea |
|---|---|---:|
| B101 | `dependencies.py` | 82 |
| B101 | `dependencies.py` | 96 |
| B101 | `dependencies.py` | 165 |
| B311 | `etl/generador_sintetico.py` | 42 |

Los tres hallazgos B101 corresponden a aserciones sobre DSN.

El hallazgo B311 corresponde a generación pseudoaleatoria reproducible de datos sintéticos, sin finalidad criptográfica.

No se eliminaron ni silenciaron estos hallazgos durante SEG-15.

### 17.3. pip-audit

    python -m pip_audit

Resultado:

    No known vulnerabilities found

El paquete interno `cafeterias-uaa-api` versión 0.1.0 no pudo ser auditado mediante PyPI debido a que no está publicado en dicho repositorio.

### 17.4. Alcance

Los resultados corresponden a las herramientas y rutas analizadas.

No constituyen una certificación de seguridad ni sustituyen una auditoría integral.

## 18. Reproducción

Desde `backend`, con el entorno virtual activado:

### Pruebas específicas

    python -m pytest tests/test_seg15_autorizacion_cruzada.py tests/test_seg15_autorizacion_transaccional.py -v

### Cobertura específica

    python -m pytest tests/test_seg15_autorizacion_cruzada.py tests/test_seg15_autorizacion_transaccional.py tests/test_api_administracion.py tests/test_servicio_administracion.py tests/test_administracion_postgresql.py tests/test_permisos_postgresql.py tests/test_api_imagenes.py tests/test_api_responsables.py --cov=cafeterias_api.services.administracion --cov=cafeterias_api.repositories.administracion --cov=cafeterias_api.repositories.permisos --cov=cafeterias_api.routers.administracion --cov=cafeterias_api.routers.imagenes --cov-report=term-missing

### Suite completa

    python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60

### Integración real

Preparar previamente:

- Dos establecimientos activos sintéticos.
- Dos responsables con asignaciones independientes.
- Una cuenta general.
- Una cuenta con rol ADMIN_GENERAL.
- Los tres productos sintéticos con los identificadores requeridos por el script.
- Una categoría válida.
- Las variables de conexión correspondientes.
- La clave JWT.
- Una imagen sintética en `generated/seg15/producto_demo.png`.
- Un directorio temporal de almacenamiento de imágenes.

Ejecutar el servidor:

    python -m uvicorn cafeterias_api.main:app --host 127.0.0.1 --port 8000

En otra terminal:

    python scripts/verificar_seg15.py

El script modifica datos sintéticos y revoca temporalmente una asignación administrativa.

No debe ejecutarse contra una base de producción ni sin preparar y verificar previamente los recursos de laboratorio.

## 19. Limpieza del entorno

El procedimiento de cierre contempla:

- Conservar las evidencias y el reporte JSON.
- Retirar la asignación temporal del responsable B mediante la API.
- Eliminar únicamente los productos y asociaciones de menú creados para SEG-15, previa comprobación de referencias.
- Desactivar el establecimiento temporal B.
- Conservar su foro y demás relaciones para evitar afectar la integridad referencial.
- Eliminar las imágenes generadas en el directorio aislado.
- Retirar la variable temporal CAFETERIAS_UPLOAD_DIR.
- Conservar las cuentas y productos originales del entorno.

La eliminación del último establecimiento asignado puede retirar el rol 2 del responsable B conforme a la lógica existente.

La limpieza no implica necesariamente restaurar la base de datos a un estado idéntico al inicial, debido a los cambios de contraseñas sintéticas, el historial de asignaciones y los registros de auditoría conservados.

## 20. Limitaciones y riesgos residuales

### 20.1. Alcance de infraestructura

- Las pruebas se realizan contra una sola instancia PostgreSQL local.
- No se acredita el comportamiento del sistema distribuido entre nodos.
- No se realizaron pruebas de pérdida de nodos, replicación ni disponibilidad distribuida dentro de SEG-15.
- Las comunicaciones HTTP se restringieron al entorno local de laboratorio.
- El despliegue entre dispositivos debe utilizar HTTPS conforme a SEG-08.

### 20.2. Transacciones y concurrencia

- Las pruebas transaccionales automatizadas utilizan conexiones y cursores simulados.
- No se demuestra el comportamiento bajo todas las posibles carreras concurrentes de revocación de permisos y escritura.
- El aislamiento SERIALIZABLE no sustituye una validación específica de concurrencia.
- Los conflictos transaccionales requieren un manejo operativo apropiado.
- No se garantiza que una operación ya iniciada antes de una revocación sea cancelada automáticamente.

### 20.3. Productos compartidos

- Un producto compartido no puede editarse globalmente mediante los endpoints actuales, incluso por un administrador general.
- La restricción evita cambios que afecten simultáneamente a negocios distintos.
- Una futura edición global de productos compartidos requiere definir una política explícita de autorización.

### 20.4. Sesiones y permisos

- La revocación de permisos administrativos no invalida el JWT como mecanismo de identificación.
- La vigencia del JWT se mantiene conforme a SEG-14.
- Las operaciones administrativas posteriores consultan los permisos vigentes.
- No se implementa revocación anticipada de JWT durante SEG-15.

### 20.5. Credenciales técnicas

- Las credenciales técnicas de escritura deben permanecer exclusivamente en el servidor.
- El aislamiento entre establecimientos depende de la validación realizada por FastAPI y sus repositorios.
- Una conexión directa no autorizada con una cuenta técnica de escritura podría eludir controles de la capa de aplicación.
- No se implementó un mecanismo adicional de seguridad por filas de PostgreSQL mediante RLS dentro de este Issue.
- La exposición de credenciales técnicas constituye un riesgo que debe prevenirse mediante privilegios mínimos y gestión de secretos.

### 20.6. Integración con Flutter

- La autorización de la interfaz Flutter no sustituye la autorización del backend.
- Ocultar pantallas o botones administrativos es una medida de presentación, no un control definitivo de seguridad.
- Las pruebas se realizaron mediante Swagger y un cliente HTTP.
- No se acredita una prueba completa de extremo a extremo desde Flutter dentro de SEG-15.

### 20.7. Alcance de pruebas

- Las pruebas de integración se limitan a los escenarios ejecutados y no constituyen una auditoría integral.
- Los controles de integridad verifican indicadores seleccionados.
- La cobertura no demuestra ausencia de vulnerabilidades.
- Se mantienen cuatro hallazgos bajos preexistentes de Bandit.
- El paquete interno no pudo ser auditado por pip-audit mediante PyPI.
- Las pruebas no acreditan la seguridad de todas las operaciones administrativas ajenas al catálogo.
- La revisión independiente, GitHub Actions y la integración definitiva deben completarse mediante el PR.

## 21. Evidencias

Directorio:

`docs/seguridad/evidencias/issue_152/`

| Archivo | Contenido |
|---|---|
| `01_ruff.png` | Verificación de Ruff |
| `02_pruebas_seg15.png` | 78 pruebas nuevas |
| `03_cobertura_autorizacion.png` | Suite específica y cobertura del 87 % |
| `04_pruebas_backend.png` | 582 pruebas aprobadas |
| `05_datos_iniciales_postgresql.png` | Datos sintéticos iniciales |
| `06_asignacion_responsable_b.png` | Asignación temporal mediante API |
| `07_asignaciones_postgresql.png` | Separación de establecimientos |
| `08_perfiles_autenticados.png` | Identidades y roles |
| `09_operaciones_propias.png` | Operaciones autorizadas |
| `10_autorizacion_cruzada.png` | Rechazos entre establecimientos |
| `11_producto_ajeno.png` | Combinación de identificadores ajenos |
| `12_producto_compartido.png` | Protección de productos compartidos |
| `13_administrador_general.png` | Permisos administrativos generales |
| `14_jwt_invalido_ausente.png` | Rechazos HTTP 401 |
| `15_revocacion_jwt_vigente.png` | Revocación y restauración |
| `16_resultado_integracion.png` | Resultado de las 57 comprobaciones |
| `17_integridad_postgresql.png` | Estado final de los datos |
| `18_auditoria.png` | Eventos de seguridad |
| `19_bandit.png` | Análisis estático |
| `20_pip_audit.png` | Auditoría de dependencias |
| `21_cobertura_general.png` | Cobertura general |
| `resultados_seg15.json` | Reporte de integración HTTP |

Las evidencias deben conservarse sin contraseñas, JWT completos, hashes completos, cadenas de conexión ni información personal real.

## 22. Cumplimiento de la rúbrica

| Requisito | Evidencia |
|---|---|
| Autorizar operaciones por rol | Consultas PostgreSQL y pruebas HTTP |
| Separar permisos entre establecimientos | Matriz cruzada A y B |
| Proteger productos propios y ajenos | Pruebas de creación y edición |
| Proteger menús | Pruebas de precio y disponibilidad |
| Rechazar identificadores cruzados | Respuestas HTTP 404 |
| Rechazar usuarios sin permiso | Respuestas HTTP 403 |
| Rechazar solicitudes no autenticadas | Respuestas HTTP 401 |
| Verificar permisos vigentes | Revocación y restauración con JWT vigente |
| Presentar pruebas de autorización cruzada | 78 pruebas automatizadas nuevas y 57 comprobaciones reales |

La validación técnica local del alcance establecido para SEG-15 se considera satisfactoria.

## 23. Conclusiones

Se validó el mecanismo existente de autorización de Cafeterías UAA mediante pruebas automatizadas y solicitudes HTTP contra FastAPI conectado a PostgreSQL.

Las comprobaciones demostraron que los responsables pueden administrar sus propios establecimientos y que los intentos de acceso cruzado son rechazados.

Se comprobó la protección de los datos generales de productos compartidos, la independencia de sus menús y la aplicación de permisos administrativos vigentes después de revocar una asignación.

Se incorporaron 78 pruebas automatizadas, alcanzando 582 pruebas totales aprobadas y una cobertura general del 93.89 %.

La validación real concluyó con 57 comprobaciones satisfactorias, según el resultado final reportado.

No se requirieron modificaciones en los módulos de producción de autorización.

Las limitaciones identificadas se conservan para su tratamiento en futuras actividades de integración y despliegue.

## 24. Trazabilidad

- Rúbrica: SEG-15.
- Issue: #152.
- Rama: `feature/seg15-autorizacion-cruzada`.
- Decisión: DEC-041.
- Documentación: `docs/seguridad/seg15_autorizacion.md`.
- Evidencias: `docs/seguridad/evidencias/issue_152/`.
- Bitácora IA: `docs/bitacora_ia.md`.
- Script: `backend/scripts/verificar_seg15.py`.
- Commit: pendiente.
- Pull Request: pendiente.
- GitHub Actions: pendiente.
- Estado: validación técnica local satisfactoria; pendiente de integración.