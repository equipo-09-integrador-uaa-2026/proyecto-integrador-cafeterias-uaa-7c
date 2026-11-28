# DAT-24 — Roles y privilegios de base de datos

**Proyecto:** Cafeterías UAA.  
**Materia:** Ingeniería de Datos I.  
**Fecha:** 27/11/2026.  
**Issue:** #97.  
**Rama:** `feature/dat24-roles-privilegios`.

## Objetivo
Separar administración, cuentas API y lectura analítica conforme al mínimo privilegio. Entregable: SQL de roles y GRANT/REVOKE.

## Entorno y diagnóstico
PostgreSQL 18 local, base `cafeterias_uaa_dev`, pgAdmin y sesión `postgres`. Inicialmente solo se observó postgres entre los roles no predefinidos; las consultas de concesiones y membresías para cafeterias no devolvieron filas. Se conservaron las cuentas y nombres definidos por Python en su documentación y se reutilizaron `permisos_perfil_usuario.sql`, `permisos_pedidos.sql` y `permisos_estados_pedido.sql` sin modificarlos.

## Matriz de privilegios

| Cuenta | Acceso autorizado | Restricción principal |
|---|---|---|
| postgres | Administración del motor | No utilizar como cuenta API |
| cafeterias_api | SELECT campus, cafeteria, establecimiento, categoria, producto, menu | Sin escritura ni hashes |
| cafeterias_auth | SELECT columnas de usuario (id, nombre, correo, hash), roles y asignaciones, establecimiento (id, activo) | Sin escritura; hashes necesarios para login |
| cafeterias_pedidos | SELECT establecimiento, cafeteria, menu, pedido, detalle e historial; INSERT pedido, detalle e historial; UPDATE total; EXECUTE rutinas de totales | Sin cambio de estado ni lectura de usuario |
| cafeterias_writer | SELECT catálogo y columnas de autorización; INSERT producto, menu e historial; UPDATE columnas de producto, menu y estado de pedido | Sin hash ni administración del motor |
| cafeterias_analitica | SELECT dos vistas agregadas en esquema analitica | Sin escritura ni acceso directo a usuario o pedido |

Las cinco cuentas nuevas tienen LOGIN y carecen de SUPERUSER, CREATEDB, CREATEROLE, REPLICATION y BYPASSRLS. Los roles funcionales de la aplicación son distintos de los roles del motor. Se revocó CREATE en public y los privilegios públicos sobre tablas, secuencias y ejecución de rutinas existentes. No se cambiaron contraseñas. Las vistas exponen estadísticas por campus y establecimiento sin identificadores de usuario ni hashes.

## Resultados

| Prueba | Resultado | Evidencia |
|---|---|---|
| P01 Inventario | Roles iniciales y concesiones consultados | 01–05 |
| P02 Administración | postgres administrador; cinco cuentas sin atributos administrativos | 06–08 |
| P03 API autorizada | 11 comprobaciones API correctas (incluyen negativas); lectura y UPDATE sin filas con ROLLBACK | 18, 23 |
| P04 API denegada | UPDATE estado como cafeterias_pedidos rechazado, 42501 | 24–25 |
| P05 Analítica autorizada | Dos vistas consultadas sin error; tres campus con cero pedidos e importe cero | 15, 17, 19–21 |
| P06 Analítica restringida | 8 comprobaciones correctas (incluyen positivas); DELETE rechazado, 42501 | 19, 26 |
| Rutinas | 3/3 comprobaciones correctas | 28 |

Total: 22/22 comprobaciones de privilegios efectivos. Las pruebas con SET ROLE no implican autenticación independiente. El UPDATE y DELETE con WHERE FALSE no modifican filas. La captura del rechazo directo de SELECT password_hash no se localizó; la ausencia de ese privilegio está respaldada por la consulta de catálogo. La sesión volvió a postgres (27).

## Evidencias

Se publicaron 35 capturas PNG originales en:

`docs/ingenieria/evidencias_ingenieria/issue_97/`

- Evidencias 01–28: PostgreSQL.
- Evidencias 29–35: MongoDB.

Las capturas fueron renombradas y organizadas sin alterar su contenido.

## Reproducción
- `database/postgresql/seguridad/roles_privilegios_dat24.sql`: consolidación de comandos manuales; exige que los cinco roles no existan para evitar modificar cuentas preexistentes. No ejecutar sobre la instalación ya configurada.
- `database/postgresql/seguridad/pruebas_privilegios_dat24.sql`: consultas consolidadas y pruebas por bloques. Las pruebas negativas deben ejecutarse separadamente y finalizar con ROLLBACK.
- Los archivos consolidados no se ejecutaron como unidad independiente.
- `database/mongodb/seguridad/roles_privilegios_dat24.js`: consolidación del procedimiento de creación de la cuenta lectora y consulta de usuarios. No contiene contraseñas. No se ejecutó independientemente.

## Limitaciones y pendientes
- No se probaron conexiones autenticadas con las cinco cuentas ni la integración completa FastAPI.
- No se probaron inserciones reales de pedidos con todos los triggers; se verificaron permisos de rutinas y UPDATE sin filas. La revocación de EXECUTE público requiere revisar dependencias de rutinas en futuras pruebas de integración.
- La autorización por usuario o establecimiento corresponde también a la API; los permisos de tabla no demuestran aislamiento por fila.
- No se endurecieron CONNECT/TEMP heredados de PUBLIC ni privilegios por defecto de objetos futuros; no se afirma una auditoría exhaustiva de mínimo privilegio.
- No se comprobaron los permisos en todos los nodos distribuidos. El cifrado y enmascaramiento se abordan en actividades posteriores.
- No se acredita revisión independiente de otra integrante.

## Conclusión

Se estableció y comprobó una separación de privilegios en PostgreSQL y MongoDB para administración, cuentas de servicio y lectura analítica.

En PostgreSQL se obtuvieron 22 de 22 comprobaciones de privilegios satisfactorias y se verificaron operaciones autorizadas y denegadas.

En MongoDB se conservó la cuenta de servicio existente y se creó una cuenta lectora, cuya autenticación, acceso de lectura y restricciones de escritura y acceso a otras bases fueron comprobados.

Los resultados respaldan el cumplimiento funcional local de DAT-24, dentro del alcance y las limitaciones documentadas.

## Roles y privilegios MongoDB

Se reutilizó el contenedor cafeterias-analitica-mongodb-1 con MongoDB 8.0.38.

### Matriz de roles

| Cuenta | Rol | Alcance |
|---|---|---|
| mongo_root_local | root | Administración global |
| cafeterias_analitica | readWrite | Base cafeterias_uaa_analitica |
| cafeterias_mongo_lector | read | Base cafeterias_uaa_analitica |

Se conservaron las cuentas existentes y se creó únicamente una cuenta de solo lectura.

### Resultados de las pruebas

| Prueba | Resultado |
|---|---|
| Autenticación de la cuenta lectora | Satisfactoria |
| Consulta de colecciones | Autorizada |
| Lectura de documentos | Autorizada |
| Eliminación de documentos | Denegada |
| Lectura de otra base de datos | Denegada |

La cuenta lectora no posee privilegios de escritura ni permisos de acceso a la base utilizada en DAT-23.

No se modificaron las credenciales ni los privilegios de las cuentas existentes.

Las pruebas se realizaron mediante mongosh con autenticación real de la cuenta lectora.