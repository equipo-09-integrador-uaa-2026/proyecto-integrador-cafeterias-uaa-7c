# Acta de prueba de recovery — DAT-23

**Proyecto:** Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 27/11/2026  
**Issue:** #92  
**Antecedente:** DAT-22, Issue #82, DEC-023.

## 1. Objetivo

Recuperar datos desde respaldos lógicos de PostgreSQL y MongoDB y verificar su integridad funcional sin eliminar ni sobrescribir las bases de datos originales.

## 2. Entorno utilizado

### PostgreSQL

- PostgreSQL 18.
- pgAdmin.
- pg_dump y pg_restore 18.6.
- Base original: `cafeterias_uaa_dev`.
- Base restaurada: `cafeterias_uaa_recovery_dat23`.
- Respaldo en formato Custom.

### MongoDB

- MongoDB 8.0.38.
- MongoDB Database Tools 100.20.1.
- Contenedor Docker: `cafeterias-analitica-mongodb-1`.
- Base original de prueba: `cafeterias_uaa_prueba_dat23`.
- Base restaurada: `cafeterias_uaa_recovery_dat23`.
- Respaldo comprimido mediante mongodump.

La base de analítica existente no contenía colecciones, por lo que se creó una base independiente con 100 eventos sintéticos.

## 3. Procedimiento

1. Identificar las bases de origen y destino.
2. Generar los respaldos lógicos.
3. Calcular las huellas SHA-256.
4. Conservar los respaldos fuera del repositorio Git.
5. Restaurar los respaldos en bases independientes.
6. Comparar estructuras, registros, documentos e índices.
7. Ejecutar pruebas funcionales sobre los datos recuperados.
8. Registrar los resultados y guardar las evidencias.

## 4. Resultados PostgreSQL

| Elemento | Original | Restaurada |
|---|---:|---:|
| Tablas | 20 | 20 |
| Índices personalizados | 13 | 13 |
| Restricciones | 162 | 162 |
| Funciones | 13 | 13 |
| Procedimientos | 1 | 1 |
| Triggers | 13 | 13 |
| Registros totales | 7 | 7 |

### Verificación de integridad

- Respaldo generado correctamente mediante pgAdmin.
- Restauración finalizada satisfactoriamente.
- Huella SHA-256 del respaldo calculada.
- Conteos de objetos y registros coincidentes.
- Huellas MD5 parcialmente visibles y coincidentes en los caracteres observados.
- Coincidencia completa de las huellas MD5 no corroborada.

### Pruebas funcionales

Se reutilizó el archivo:

`database/postgresql/pruebas_esquema_actualizado.sql`

Se obtuvieron 10 de 10 grupos de pruebas satisfactorios sobre la base restaurada.

Las operaciones de prueba finalizaron mediante ROLLBACK.

## 5. Resultados MongoDB

| Elemento | Resultado |
|---|---:|
| Colecciones recuperadas | 1 |
| Documentos originales | 100 |
| Documentos restaurados | 100 |
| Documentos fallidos | 0 |
| Índices recuperados | 3 |
| Código de salida | 0 |
| Tiempo de restauración | 1 segundo |

### Verificación de integridad

- Huellas SHA-256 coincidentes entre Windows y Docker.
- Huellas MD5 coincidentes entre la colección original y la restaurada.
- Cantidad de documentos coincidente.
- Tres índices recuperados: `_id_`, `id_evento_1` e `id_campus_1`.
- Restauración finalizada sin documentos fallidos.

### Prueba funcional de agregación

| Campus | Eventos originales | Eventos restaurados | Total original | Total restaurado |
|---|---:|---:|---:|---:|
| 1 | 34 | 34 | 1445 | 1445 |
| 2 | 33 | 33 | 1395 | 1395 |
| 3 | 33 | 33 | 1410 | 1410 |
| Total | 100 | 100 | 4250 | 4250 |

Las agregaciones de ambas bases presentaron resultados idénticos.

## 6. Resultados de las pruebas esenciales

| ID | Prueba | Resultado |
|---|---|---|
| P01 | Generación y verificación de respaldos | Respaldos generados. SHA-256 calculado en PostgreSQL y coincidencia verificada en MongoDB. |
| P02 | Restauración PostgreSQL | Satisfactoria. |
| P03 | Integridad funcional PostgreSQL | Conteos coincidentes y 10/10 pruebas satisfactorias. Huella MD5 completa no corroborada. |
| P04 | Restauración MongoDB | Satisfactoria. 100 documentos recuperados y cero fallidos. |
| P05 | Integridad funcional MongoDB | Satisfactoria. Documentos, índices, huellas y agregaciones coincidentes. |
| P06 | Conservación de bases originales | Procedimiento no destructivo. No se eliminaron ni sobrescribieron las bases originales. |

## 7. Tiempos de recuperación

| Motor | Tiempo registrado |
|---|---|
| PostgreSQL | No registrado |
| MongoDB | 1 segundo |

El tiempo de MongoDB se obtuvo mediante la diferencia entre las marcas temporales de inicio y finalización del comando mongorestore, con resolución de segundos enteros.

Estos resultados corresponden a una prueba controlada de laboratorio y no acreditan el cumplimiento integral de los objetivos RPO y RTO en producción.

## 8. Seguridad y conservación de datos

- Se utilizaron bases de recuperación independientes.
- No se eliminaron ni sobrescribieron las bases originales.
- No se eliminaron contenedores ni volúmenes existentes.
- No se modificaron las conexiones de las aplicaciones.
- Los archivos de respaldo se conservaron fuera del repositorio.
- No se publicaron archivos de respaldo ni credenciales.

## 9. Scripts y documentación

### PostgreSQL

- `database/postgresql/respaldos_dat23/README.md`
- `database/postgresql/respaldos_dat23/verificar_restauracion.sql`

### MongoDB

- `database/mongodb/respaldos_dat23/README.md`
- `database/mongodb/respaldos_dat23/preparar_datos.js`
- `database/mongodb/respaldos_dat23/verificar_restauracion.js`

Los scripts consolidados documentan los procedimientos y consultas ejecutados manualmente e incluyen mejoras de reproducibilidad que no fueron ejecutadas de forma independiente.

## 10. Evidencias

Ruta:

`docs/ingenieria/evidencias_ingenieria/issue_92/`

Se publicaron 18 capturas PNG correspondientes a:

1. Configuración del respaldo PostgreSQL.
2. Respaldo PostgreSQL exitoso.
3. Cálculo SHA-256 PostgreSQL.
4. Configuración de restauración PostgreSQL.
5. Restauración PostgreSQL exitosa.
6. Estructura PostgreSQL original.
7. Estructura PostgreSQL restaurada.
8. Datos PostgreSQL originales.
9. Datos PostgreSQL restaurados.
10. Pruebas funcionales PostgreSQL.
11. Datos MongoDB originales.
12. Respaldo MongoDB exitoso.
13. SHA-256 MongoDB en Windows.
14. Restauración MongoDB exitosa.
15. Datos MongoDB restaurados.
16. Prueba funcional MongoDB restaurada.
17. Prueba funcional MongoDB original.
18. SHA-256 MongoDB dentro del contenedor.

## 11. Limitaciones

- No se registró el tiempo exacto de restauración PostgreSQL.
- No se corroboró la coincidencia de los 32 caracteres completos de las huellas MD5 de PostgreSQL.
- No se documentó una segunda medición SHA-256 del respaldo PostgreSQL para comprobar su coincidencia.
- No se ejecutó una prueba independiente de disponibilidad posterior de las bases originales.
- No se verificó la recuperación integral de roles globales ni del clúster distribuido.
- No se implementaron respaldos programados.
- No se realizaron pruebas de estrés ni simulaciones de pérdidas destructivas.
- No se acredita el cumplimiento integral de RPO y RTO en producción.

## 12. Conclusión

Las pruebas permitieron demostrar la recuperación funcional de respaldos lógicos en PostgreSQL y MongoDB.

En PostgreSQL se recuperaron las estructuras y los registros esperados, obteniendo resultados satisfactorios en los diez grupos de pruebas funcionales.

En MongoDB se recuperaron los 100 documentos sintéticos y los tres índices, verificando la coincidencia de las huellas y las agregaciones por campus.

La restauración se realizó en bases independientes, evitando modificaciones destructivas sobre las bases originales.

Se considera satisfactoria la recuperación funcional local correspondiente a DAT-23, dentro del alcance y las limitaciones documentadas.

## 13. Trazabilidad

- Issue #92 — DAT-23.
- Issue #82 — DAT-22.
- DEC-023 — Política de respaldos.
- DEC-025 — Restauración independiente y verificación funcional.
- Rama: `feature/dat23-pruebas-restauracion`.
- Pull Request: #96.
- Bitácora IA: `docs/bitacora_ia.md`.
- Registro de decisiones: `docs/registro_decisiones.md`.