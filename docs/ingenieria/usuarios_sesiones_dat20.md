# DAT-20 — Comprobación de usuarios y sesiones durante cargas

**Proyecto:** Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda (18/11/2026)  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #79 | **Ejecución:** 26–27/11/2026

## 1. Objetivo

Comprobar usuarios y sesiones de bases durante cargas, mediante observación de clientes concurrentes antes, durante y después de su ejecución. Se complementa DAT-19, centrado en procesos internos y conectividad de nodos.

## 2. Infraestructura y alcance

Se reutilizaron los dos nodos de DAT-17 (PostgreSQL 18) y se inició el Compose analítico existente de Python (`backend/mongodb/compose.yaml`, MongoDB 8.0.38). Los nodos PostgreSQL quedaron saludables, N1 como primario, N1-R en recuperación y replicación `streaming / async`. MongoDB usa un volumen persistente y puerto 27018 ligado a localhost. No se modificaron los archivos de configuración versionados de Python ni las reglas HBA de DAT-17.

| Motor | Recurso | Cuenta observada |
|---|---|---|
| PostgreSQL | `cafeterias-dat17-n1`, `cafeterias-dat17-n1r`; base `dat17_lab` | `dat17` |
| PostgreSQL | Rol de replicación | `dat17_replica` |
| MongoDB | `cafeterias-analitica-mongodb-1` | `mongo_root_local` (admin) |
| MongoDB | Base `cafeterias_uaa_analitica` | `cafeterias_analitica` |

## 3. Método

En PostgreSQL se consultaron `pg_roles` y `pg_stat_activity`; se excluyó la sesión propia de monitoreo y los procesos que no son `client backend`. Se identificaron PID, usuario, base, aplicación, estado, inicio de sesión y consulta y eventos de espera. Se generaron cuatro sesiones concurrentes de 90 segundos mediante PowerShell y `pg_sleep()`, dos por nodo.

En MongoDB se consultaron `connectionStatus`, `getUsers()`, `serverStatus().connections` y `$currentOp` con `allUsers` e `idleConnections`. Se mantuvo una sesión administrativa abierta para las tres mediciones comparables y se generaron dos clientes con el usuario de aplicación; cada cliente consultó su autenticación y esperó 90 segundos en mongosh. No se generaron escrituras de negocio.

## 4. Resultados PostgreSQL

### P01 — Estado inicial

| Rol | LOGIN | SUPERUSER | REPLICATION |
|---|---|---|---|
| dat17 | Sí | Sí | Sí |
| dat17_replica | Sí | No | Sí |

### P02 y P04 — Concurrencia y finalización

| Indicador por nodo | Antes | Durante | Después |
|---|---:|---:|---:|
| N1: sesiones totales / activas / DAT-20 | 0 / 0 / 0 | 2 / 2 / 2 | 0 / 0 / 0 |
| N1-R: sesiones totales / activas / DAT-20 | 0 / 0 / 0 | 2 / 2 / 2 | 0 / 0 / 0 |
| Sesiones inactivas por nodo | 0 | 0 | 0 |

| Aplicación | PID observado | Estado durante carga |
|---|---:|---|
| DAT20_N1_01 | 726 | active |
| DAT20_N1_02 | 733 | active |
| DAT20_N1R_01 | 701 | active |
| DAT20_N1R_02 | 709 | active |

Las cuatro sesiones usaron `dat17`, base `dat17_lab`, espera `Timeout / PgSleep`. El script de carga terminó correctamente y ambas consultas finales devolvieron cero sesiones DAT-20.

### P03 — Autenticación incorrecta

El intento inicial por `127.0.0.1` fue aceptado (código 0). La inspección de `pg_hba_file_rules` mostró reglas locales y de loopback `trust`, una regla TCP general `scram-sha-256` y otra de replicación con SCRAM. Se corrigió la ruta de prueba conectando desde N1-R hacia N1 (`-h n1`), sin editar HBA. El servidor rechazó la contraseña ficticia con `FATAL: password authentication failed for user "dat17"`, código 2. No se estableció una sesión autenticada en ese intento.

## 5. Resultados MongoDB

### P01 — Identificación de usuarios

| Usuario | Base de autenticación | Rol |
|---|---|---|
| mongo_root_local | admin | root |
| cafeterias_analitica | cafeterias_uaa_analitica | readWrite |

La cuenta de aplicación anunció mecanismos SCRAM-SHA-1 y SCRAM-SHA-256. La autenticación administrativa y de ambos clientes se confirmó con `ok: 1`.

### P02 y P04 — Concurrencia y finalización

| Indicador | Antes | Durante | Después |
|---|---:|---:|---:|
| current | 6 | 16 | 6 |
| available | 99642 | 99632 | 99642 |
| totalCreated | 8 | 18 | 20 |
| active | 2 | 4 | 2 |
| rejected | 0 | 0 | 0 |

`$currentOp` identificó seis conexiones físicas del usuario de aplicación (IDs 16, 15, 14, 13, 12 y 10); todas aparecieron con `active: false` durante la observación. Los dos trabajos terminaron `Completed`. Al final, el filtro por usuario de aplicación devolvió `[]`. El contador global `active` incluye otras operaciones; no implica que los seis clientes filtrados estuvieran ejecutando consultas. `totalCreated` es acumulativo. No se debe equiparar número de clientes, conexiones físicas y sesiones lógicas.

### P03 — Autenticación incorrecta

La contraseña deliberadamente inválida fue rechazada con `MongoServerError: Authentication failed.` y código 1. El contador `rejected` no aumentó: mide rechazos de conexiones, no todos los errores de autenticación.

## 6. Scripts reproducibles

| Archivo | Validación |
|---|---|
| `database/postgresql/sesiones_dat20/pruebas/01_consultar_sesiones.sql` | Ejecutado antes, durante y después |
| `database/postgresql/sesiones_dat20/pruebas/02_generar_carga.ps1` | Ejecutado, cuatro trabajos finalizados |
| `database/mongodb/sesiones_dat20/pruebas/01_consultar_conexiones.js` | Ejecutado independientemente, código 0 |
| `database/mongodb/sesiones_dat20/pruebas/02_generar_carga.ps1` | Consolidado a partir de comandos manuales exitosos; sin ejecución independiente |

La ejecución independiente del monitoreo MongoDB, después de cerrar mongosh interactivo, registró 4 conexiones, 1 activa, 26 acumuladas y `[]` para la aplicación. No sustituye la medición final comparable de P04.

## 7. Seguridad y limitaciones

- Se verificó que `.env` de MongoDB está excluido de Git; no se versionan contraseñas. Las pruebas negativas usan valores ficticios.
- Se respetaron las configuraciones existentes. `trust` local y el uso de cuentas administrativas son limitaciones de laboratorio; DAT-24 abordará mínimos privilegios.
- Las operaciones no contienen DML sobre datos de negocio. No se realizó una comparación independiente de integridad antes/después ni una auditoría de todos los recursos previos.
- La carga es de concurrencia de conexiones, no de CPU, rendimiento máximo ni volumen de almacenamiento. DAT-21 aborda crecimiento y almacenamiento.
- En MongoDB no se inventariaron sesiones lógicas ni se comprobó sharding o replicación.
- Los indicadores son mediciones puntuales, no monitoreo continuo ni garantías de producción.

## 8. Evidencias

Ruta: `docs/ingenieria/evidencias_ingenieria/issue_79/`. Se seleccionaron 18 de 23 capturas originales: 01–08 PostgreSQL y 09–18 MongoDB. Las reglas HBA, estado final de MongoDB y ejecución independiente del archivo JavaScript se respaldan mediante salidas de terminal compartidas; no se atribuyen a imágenes inexistentes. Véase la bitácora para el inventario.

## 9. Conclusión

Se completaron ocho casos manuales (cuatro por motor), incluyendo correcciones de la ruta de autenticación y del comando de carga. Se identificaron cuatro sesiones PostgreSQL y seis conexiones físicas MongoDB del usuario de aplicación durante la concurrencia; al finalizar no se observaron sesiones DAT-20 ni conexiones del usuario de aplicación en los filtros correspondientes. Los intentos de autenticación inválida por las rutas que requieren contraseña fueron rechazados. El requisito se demuestra en el alcance experimental descrito. La implementación, documentación y evidencias se encuentran publicadas mediante el commit `dbe1225` y el PR #81, pendiente de integración a main y cierre administrativo.
