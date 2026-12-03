# SEG-16 — Aplicación y verificación de mínimos privilegios en bases de datos

## 1. Información general

| Campo | Descripción |
|---|---|
| Proyecto | Sistema multiplataforma de cafeterías universitarias de la UAA |
| Materia | Seguridad en Sistemas de Cómputo |
| Requisito | SEG-16 |
| Actividad | Aplicar mínimos privilegios en bases de datos |
| Evidencia requerida | Matriz de roles y privilegios |
| Responsable | Valeria Bernal Salcedo |
| Antecedentes de Ingeniería de Datos | Vanessa Carolina Torres Rojas |
| Fecha | 03/12/2026 |
| Issue | #181 |
| Rama | feature/seg16-seg31-seguridad-bd |
| Decisión | DEC-056 |

## 2. Objetivo

Verificar que las cuentas técnicas utilizadas por Cafeterías UAA dispongan únicamente de los privilegios necesarios para realizar sus funciones, evitando accesos innecesarios a información personal, credenciales, operaciones transaccionales y administración de la base de datos.

Se busca complementar las actividades DAT-24 y DAT-27 mediante una auditoría de la instalación PostgreSQL utilizada por el backend FastAPI.

## 3. Alcance

La evaluación se realizó sobre:

- PostgreSQL 18.7 instalado en Windows.
- Base cafeterias_uaa_dev.
- Backend FastAPI ejecutado mediante Docker Desktop.
- Contenedor cafeterias-python-api-1.
- Nueve conexiones técnicas configuradas.
- Roles internos propietarios de funciones privilegiadas.
- Datos y servicios del entorno de desarrollo autorizado.

Las actividades de MongoDB y los nodos distribuidos se respaldan adicionalmente mediante los resultados de Ingeniería de Datos.

No se modificaron los laboratorios distribuidos ni las configuraciones administradas por otras integrantes.

## 4. Antecedentes

| Requisito | Evidencia reutilizada |
|---|---|
| DAT-24 | Roles y privilegios, Issue #97, PR #98 |
| DAT-27 | Enmascaramiento de datos, Issue #106, PR #109 |
| SEG-14 | Autenticación segura, Issue #145 |
| SEG-15 | Autorización, Issue #152 |
| SEG-22 | Gestión de secretos, Issue #162 |
| SEG-29 | Validación contra inyección SQL y NoSQL, Issue #166 |
| SEG-31 | Protección de conexiones PostgreSQL, Issue #181 |

La matriz inicial de DAT-24 se complementa con las cuentas técnicas incorporadas durante el desarrollo posterior de Python.

## 5. Principio de mínimos privilegios

Se separan las funciones de administración, autenticación, consulta de catálogo, escritura, pedidos, foros, registro, gestión de responsables y analítica.

Las cuentas técnicas del backend no deben utilizar el rol postgres ni disponer de privilegios generales de administración.

La autorización de los usuarios de la aplicación permanece adicionalmente controlada mediante JWT, roles y validación por establecimiento en FastAPI.

Los roles de aplicación y las cuentas técnicas de PostgreSQL corresponden a niveles de autorización diferentes.

## 6. Matriz consolidada de cuentas PostgreSQL

| Cuenta | Variable | Permisos funcionales necesarios | Restricciones principales |
|---|---|---|---|
| postgres | No utilizada por FastAPI | Administración y mantenimiento | Exclusiva de administración |
| cafeterias_api | DATABASE_URL | SELECT sobre campus, cafeteria, establecimiento, categoria, producto y menu | Sin acceso a hashes, pedidos, pagos ni escritura |
| cafeterias_auth | DATABASE_URL_AUTH | Lectura de columnas de usuarios, credenciales, roles y asignaciones necesarias | Sin modificación de hashes ni asignación de roles |
| cafeterias_writer | DATABASE_URL_WRITE | Lectura de catálogo y permisos; alta y modificación de productos y menús; cambios autorizados de estados e historial de pedidos | Sin lectura de hashes ni administración directa de roles |
| cafeterias_pedidos | DATABASE_URL_PEDIDOS | Lecturas necesarias; inserción de pedidos, detalles e historial; actualización del total y ejecución de rutinas relacionadas | Sin modificación directa del estado del pedido ni administración de usuarios |
| cafeterias_foros | DATABASE_URL_FOROS | Lecturas necesarias de foros, preguntas, respuestas, autores y ámbito organizacional | Sin escritura ni acceso a hashes |
| cafeterias_foros_writer | DATABASE_URL_FOROS_WRITE | Lecturas necesarias y publicación de preguntas y respuestas | Sin acceso a hashes ni administración de roles |
| cafeterias_registro | DATABASE_URL_REGISTRO | EXECUTE de la función controlada de registro de usuarios | Sin inserción directa en usuario y usuario_rol |
| cafeterias_responsables | DATABASE_URL_RESPONSABLES | EXECUTE de funciones controladas de búsqueda, listado, asignación y revocación | Sin escritura directa de asignaciones y roles |
| cafeterias_indicadores | DATABASE_URL_INDICADORES | SELECT de columnas necesarias para indicadores | Sin escritura ni acceso a hashes |
| cafeterias_analitica | No requerida por las nueve conexiones actuales | Lectura de vistas analíticas agregadas | Sin acceso innecesario a información personal |

La matriz describe los permisos funcionales previstos por los scripts versionados, complementados por las comprobaciones efectivas del entorno local. El detalle de permisos por objeto y columna se conserva en los reportes SQL de auditoría.

## 7. Propietarios internos de funciones privilegiadas

| Rol | LOGIN | Finalidad |
|---|---|---|
| cafeterias_registro_owner | No | Propietario restringido de la función de registro |
| cafeterias_responsables_owner | No | Propietario restringido de las funciones administrativas de responsables |

Se comprobaron seis rutinas SECURITY DEFINER.

Sus propietarios no permiten inicio de sesión ni poseen privilegios de superusuario.

La ejecución de las seis rutinas por PUBLIC se encuentra denegada.

Se realizaron diez comprobaciones específicas de permisos de ejecución de funciones, con resultados satisfactorios.

## 8. Metodología

Se creó el script:

`database/postgresql/seguridad/verificar_privilegios_seg16.sql`

La auditoría consulta:

- Existencia y atributos de roles.
- Membresías.
- Permisos de esquemas.
- Privilegios efectivos de tablas.
- Privilegios efectivos por columnas.
- Ejecución de funciones y procedimientos.
- Propietarios y configuración de funciones SECURITY DEFINER.
- Comprobaciones positivas y negativas de permisos.

El diagnóstico se ejecuta mediante una transacción READ ONLY.

No consulta valores de contraseñas, hashes ni registros personales.

## 9. Diagnóstico inicial

| Indicador | Resultado |
|---|---:|
| Roles esperados | 12 |
| Roles encontrados | 11 |
| Cuentas técnicas FastAPI encontradas | 9 |
| Propietarios internos NOLOGIN | 2 |
| Superusuarios entre roles evaluados | 0 |
| Permisos para crear bases de datos | 0 |
| Permisos para crear roles | 0 |
| Privilegios BYPASSRLS | 0 |
| Comprobaciones iniciales aprobadas | 28 |
| Comprobaciones fallidas | 1 |
| Comprobaciones no verificadas | 1 |

Las 28 comprobaciones satisfactorias corresponden a 18 verificaciones de permisos y 10 verificaciones de funciones.

La comprobación no verificada corresponde al rol cafeterias_analitica, ausente de la instalación PostgreSQL local.

## 10. Hallazgo de privilegios excesivos

La cuenta cafeterias_api disponía de SELECT sobre 17 tablas.

Se identificaron once tablas innecesarias:

- cargo_pendiente.
- detalle_pedido.
- historial_pedido.
- historial_roles.
- movimiento_cargo.
- pago.
- pedido.
- rol.
- usuario.
- usuario_establecimiento.
- usuario_rol.

La cuenta podía consultar la columna password_hash de usuario.

Se comprobó que los permisos fueron otorgados directamente por postgres a cafeterias_api.

No se identificó una exposición efectiva de estos datos mediante los endpoints públicos de la API. El riesgo corresponde a los privilegios excesivos de la cuenta técnica.

## 11. Corrección aplicada

Se creó:

`database/postgresql/seguridad/corregir_privilegios_seg16.sql`

El procedimiento:

1. Valida la base de datos y existencia del rol.
2. Inicia una transacción.
3. Retira SELECT exclusivamente sobre las once tablas innecesarias.
4. Conserva SELECT sobre las seis tablas del catálogo.
5. Comprueba que los accesos innecesarios quedaron denegados.
6. Comprueba que cafeterias_auth conserva el acceso necesario a password_hash.
7. Confirma la transacción cuando las verificaciones son satisfactorias.

No se modificaron registros, contraseñas ni privilegios de otras cuentas técnicas.

## 12. Comparación antes y después

| Control | Antes | Después |
|---|---|---|
| Tablas accesibles por cafeterias_api | 17 | 6 |
| Acceso a hashes desde cafeterias_api | Permitido | Denegado |
| Acceso a hashes desde cafeterias_auth | Permitido | Permitido |
| Acceso a pagos desde cafeterias_api | Permitido | Denegado |
| Acceso a pedidos desde cafeterias_api | Permitido | Denegado |
| Comprobaciones aprobadas | 28 | 29 |
| Comprobaciones fallidas | 1 | 0 |
| Comprobaciones no verificadas | 1 | 1 |

Se redujo aproximadamente un 64.7 % el número de tablas accesibles por la cuenta de catálogo.

## 13. Pruebas efectivas con PostgreSQL

Se ejecutaron consultas reales mediante las credenciales configuradas en el contenedor FastAPI.

| Prueba | Resultado esperado | Resultado observado |
|---|---|---|
| cafeterias_api: lectura de productos | Permitido | PASS |
| cafeterias_api: lectura de password_hash | Denegado | PASS, SQLSTATE 42501 |
| cafeterias_api: lectura de pagos | Denegado | PASS, SQLSTATE 42501 |
| cafeterias_api: lectura de pedidos | Denegado | PASS, SQLSTATE 42501 |
| cafeterias_auth: permiso sobre password_hash | Permitido | PASS |

Resultado: 5 de 5 comprobaciones satisfactorias.

Las consultas utilizaron LIMIT 0 para comprobar permisos sin devolver información sensible.

Las cinco pruebas fueron repetidas satisfactoriamente después de implementar TLS mediante SEG-31.

## 14. Verificación funcional

| Endpoint | Después de corregir privilegios | Después de implementar TLS |
|---|---|---|
| GET /api/v1/campus | HTTP 200 | HTTP 200 |
| GET /api/v1/cafeterias | HTTP 200 | HTTP 200 |
| GET /api/v1/establecimientos | HTTP 200 | HTTP 200 |
| GET /api/v1/categorias | HTTP 200 | HTTP 200 |
| GET /api/v1/productos | HTTP 200 | HTTP 200 |

La corrección conserva el funcionamiento de los servicios legítimos del catálogo.

## 15. Rutinas ordinarias y privilegios predeterminados

Se identificaron catorce rutinas ordinarias SECURITY INVOKER con ejecución pública.

Estas rutinas operan con los privilegios del invocador y no implican automáticamente una elevación de privilegios.

No se aplicaron revocaciones masivas debido a las dependencias existentes entre procedimientos, triggers y operaciones transaccionales.

La consulta de pg_default_acl devolvió cero filas para PUBLIC y cafeterias_api.

Este resultado no implica que PostgreSQL carezca de permisos predeterminados incorporados.

La revisión específica de ejecución de rutinas ordinarias se conserva como oportunidad adicional de endurecimiento.

## 16. MongoDB

Se reutilizan los resultados de DAT-24 y DAT-27.

| Cuenta o función | Privilegio previsto |
|---|---|
| Administración MongoDB | Administración del motor |
| cafeterias_analitica | readWrite sobre la base analítica |
| cafeterias_mongo_lector | read sobre la base analítica |
| cafeterias_dat27_lector | Lectura restringida de la vista protegida del laboratorio DAT-27 |

El contenedor local cafeterias-analitica-mongodb-1 se encontraba detenido durante esta actividad.

Se identificó su volumen persistente sin modificarlo.

No se repitieron localmente las comprobaciones de permisos MongoDB ni se modificaron sus usuarios.

## 17. Resultados generales

- 29 comprobaciones SQL aprobadas.
- Cero comprobaciones SQL fallidas.
- Una comprobación no verificada.
- Cinco pruebas reales de permisos aprobadas.
- Cinco endpoints del catálogo operativos.
- Nueve conexiones técnicas con identidad correcta.
- 650 pruebas automatizadas Python aprobadas.
- Cobertura general del 94.12 %.
- Ruff satisfactorio.

Las comprobaciones SQL y las pruebas reales de permisos se contabilizan separadamente de la suite pytest.

## 18. Evidencias

Directorio: `docs/seguridad/evidencias/issue_181/`.

Archivos principales:

- privilegios_postgresql_seg16_antes.txt.
- privilegios_postgresql_seg16_despues.txt.
- correccion_privilegios_seg16_confirmacion.txt.
- pruebas_permisos_reales_seg16.txt.
- origen_privilegios_excesivos.png.
- permisos_publicos_funciones.png.
- permisos_predeterminados.png.
- correccion_privilegios_seg16.png.
- privilegios_postgresql_despues.png.
- pruebas_reales_privilegios.png.
- catalogo_antes_correccion.png.
- catalogo_despues_correccion.png.

Las evidencias de TLS posteriores complementan las verificaciones de SEG-16.

## 19. Limitaciones

- La comprobación de cafeterias_analitica en PostgreSQL permanece no verificada localmente.
- Los resultados MongoDB proceden de actividades anteriores de Ingeniería de Datos.
- No se realizaron nuevamente las comprobaciones sobre todos los nodos distribuidos.
- No se restringieron indiscriminadamente las rutinas ordinarias.
- No se realizó una auditoría exhaustiva de todas las combinaciones posibles de permisos y operaciones.
- La aplicación de privilegios mínimos debe revisarse al incorporar nuevas funcionalidades.
- No se acredita ausencia absoluta de riesgos de autorización.

## 20. Conclusión

Se consolidó una matriz de cuentas técnicas y se verificaron los privilegios efectivos de PostgreSQL.

Se identificó y corrigió un exceso real de permisos de la cuenta de catálogo, conservando las operaciones legítimas.

Las pruebas SQL, las consultas reales y las comprobaciones HTTP respaldan el cumplimiento de SEG-16 en el entorno local evaluado, complementado por los antecedentes de Ingeniería de Datos.

## 21. Trazabilidad

- Issue: #181.
- Rama: feature/seg16-seg31-seguridad-bd.
- Decisión: DEC-056.
- Documentación complementaria: seg31_cifrado_bases_datos.md.
- Evidencias: docs/seguridad/evidencias/issue_181/.
- Commit y Pull Request: pendientes de integración.
- Estado: implementado y validado localmente.