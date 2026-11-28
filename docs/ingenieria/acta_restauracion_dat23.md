# Acta de prueba de recovery — DAT-23

**Proyecto:** Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 27/11/2026  
**Issue:** #92  
**Antecedente:** DAT-22, Issue #82, DEC-023.

## Objetivo
Recuperar datos desde respaldos lógicos y verificar su integridad funcional sin destruir las bases originales.

## Entorno y procedimiento
PostgreSQL 18 local, pgAdmin y herramientas pg_dump/pg_restore 18.6. Origen `cafeterias_uaa_dev`, destino `cafeterias_uaa_recovery_dat23`. Respaldo Custom mediante pgAdmin y restauración a base vacía. MongoDB 8.0.38 en el contenedor existente de analítica, herramientas 100.20.1. La base de analítica no tenía colecciones; se creó `cafeterias_uaa_prueba_dat23` con 100 eventos sintéticos y se restauró en `cafeterias_uaa_recovery_dat23` mediante mongodump/mongorestore, archivo comprimido y renombrado de namespace. Se guardaron los respaldos fuera del repositorio. No se modificaron las conexiones de las aplicaciones.

## Resultados PostgreSQL

| Elemento | Origen | Restaurada |
|---|---:|---:|
| Tablas | 20 | 20 |
| Índices personalizados | 13 | 13 |
| Restricciones según consulta de catálogo | 162 | 162 |
| Funciones | 13 | 13 |
| Procedimientos | 1 | 1 |
| Triggers | 13 | 13 |
| Registros totales | 7 | 7 |

pgAdmin notificó finalización satisfactoria del respaldo y restauración. Las huellas MD5 visibles coincidieron; la coincidencia de los 32 caracteres completos no se ha corroborado en la evidencia revisada. La prueba funcional existente del Issue #80 obtuvo 10/10 grupos satisfactorios y ROLLBACK en la base recuperada. Tiempo de restauración PostgreSQL: no registrado en los resultados compartidos. Huella SHA-256: pendiente de corroborar.

## Resultados MongoDB

| Campus | Eventos origen | Eventos restaurados | Total origen | Total restaurado |
|---|---:|---:|---:|---:|
| 1 | 34 | 34 | 1445 | 1445 |
| 2 | 33 | 33 | 1395 | 1395 |
| 3 | 33 | 33 | 1410 | 1410 |
| Total | 100 | 100 | 4250 | 4250 |

Tiempo informado de restauración: 1 segundo (resolución de segundos enteros). La agregación restaurada coincide exactamente con la original. Los tres índices esperados son `_id_`, `id_evento_1` (único) e `id_campus_1`; pendiente corroborar la salida completa de índices recuperados, huellas de contenido, coincidencia SHA-256 y resumen/código de salida de mongorestore. La responsable informó que la copia y cálculo de huella externa se realizaron.

## Pruebas esenciales

| ID | Resultado |
|---|---|
| P01 | Respaldos generados; corroboración completa SHA-256 pendiente. |
| P02 | Restauración PostgreSQL satisfactoria. |
| P03 | Conteos de objetos y registros coincidentes; 10/10 pruebas funcionales; huella completa pendiente. |
| P04 | Restauración MongoDB realizada, con 100 eventos observados en agregación; resumen de herramienta pendiente de corroborar. |
| P05 | Agregación MongoDB coincidente; índices y huella completa pendientes. |
| P06 | Procedimiento no destructivo sobre orígenes; no se ejecutó una prueba separada de disponibilidad posterior. |

## Resultados finales

- PostgreSQL: 20 tablas, 162 restricciones, 13 índices personalizados, 13 funciones, 1 procedimiento y 13 triggers.
- PostgreSQL: 7 registros recuperados y 10/10 pruebas funcionales satisfactorias.
- MongoDB: 100 documentos restaurados, cero fallidos y tres índices recuperados.
- MongoDB: huellas MD5 coincidentes entre origen y destino.
- MongoDB: huellas SHA-256 coincidentes entre Windows y Docker.
- MongoDB: tiempo de restauración de 1 segundo y código de salida 0.
- PostgreSQL: SHA-256 calculado; tiempo exacto de restauración no registrado y huella MD5 parcialmente visible.
- Se conservaron las bases originales.
- Se seleccionaron 18 capturas PNG como evidencias.

## Evidencias
Ruta prevista: `docs/ingenieria/evidencias_ingenieria/issue_92/`. Numeración prevista 01–10 PostgreSQL y 11–16 MongoDB. Las capturas deben corresponder a resultados efectivamente obtenidos; no se afirma que las 16 estén ya guardadas o publicadas.

## Limitaciones y conclusión
La recuperación funcional local se demostró en ambos motores con datos de prueba. No se acredita recuperación completa de roles globales, clúster distribuido, seguridad, recuperación de producción ni cumplimiento integral RPO/RTO. No se programaron respaldos ni se simularon fallas destructivas. Los scripts nuevos consolidan comandos y consultas manuales, con mejoras de reproducibilidad no ejecutadas independientemente. Las comprobaciones documentales pendientes deben conservarse como tales hasta disponer de evidencia. Se mantiene la base de desarrollo original como fuente de trabajo.
