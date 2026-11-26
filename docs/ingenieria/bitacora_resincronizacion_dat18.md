# Bitácora de ejecución — DAT-18

**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #69  
**Fecha:** 25/11/2026 (hora local de Aguascalientes, UTC-06:00)

## 1. Registro de ejecución

La secuencia se reconstruyó a partir de los resultados de terminal y capturas compartidas. Las horas indicadas corresponden a registros o capturas disponibles, no a mediciones de duración. Las actividades sin una hora comprobable se mantienen sin hora exacta.

| Momento local | Actividad | Resultado |
|---|---|---|
| Sin hora exacta | Preparación de rama, Compose y credenciales | Laboratorio independiente; `.env` ignorado. |
| Sin hora exacta | Inicio de N1 y configuración WAL | PostgreSQL 18.7; checksums activos; wal_keep_size 128 MB. |
| Sin hora exacta | Creación de réplica | Copia base 31 690 kB al 100 %, streaming async. |
| 22:37 | Datos iniciales | IDs 1 y 2 creados y replicados. |
| Antes del failover | Permisos de recuperación | Cuatro permisos EXECUTE confirmados y usuario replicado. |
| 22:44–22:47 aprox. | Detención de N1 y promoción de N1-R | Código 0; timeline 2; ID 3 creado a las 22:46:54. |
| 22:49–22:53 aprox. | Inspección y simulación de rewind | N1 shut down; autenticación corregida; no rewind required, código 0. |
| 22:56–23:00 aprox. | Respaldo y ejecución real de rewind | 6.8 MB; código 0; no rewind required. Configuración inversa y autenticación verificadas. |
| 23:02–23:04 aprox. | Reincorporación de N1 | Ambos healthy, streaming inverso, ID 3 recuperado. |
| 23:05 | Nueva escritura | ID 4 creado y replicado. |
| Posterior | Prueba negativa | INSERT ID 5 rechazado, código 1; ausente en ambos. |
| Posterior | Revocación de permisos | Cuatro permisos revocados y NOLOGIN en ambos nodos. |
| Posterior | Estado WAL final | 0/304FC78 en primario y réplica, diferencia observada 0 bytes. |
| Posterior | Scripts automatizados | Diagnóstico código 0; 20 aprobadas, 0 fallidas, código 0. |

## 2. Incidencias

| Incidencia | Tratamiento y resultado |
|---|---|
| Comando inicial de edición HBA afectado por comillas de PowerShell | Se agregó la regla desde Bash y se verificó una regla válida sin errores. |
| Aviso de volumen de réplica creado fuera de Compose | Se conservó el volumen poblado mediante pg_basebackup y se verificó el inicio. |
| ORDER BY funcion::TEXT falló al utilizar alias como expresión | Se corrigió a ORDER BY funcion y se verificaron cuatro permisos. |
| Primer dry-run: `fe_sendauth: no password supplied` | Se proporcionó PGPASSWORD temporalmente mediante entrada oculta, se repitió la operación y se eliminó la variable. |
| `no rewind required` | Resultado válido, no error; no se requirió reversión física. Se configuró la réplica inversa. |
| Respaldo inicialmente con permisos 644 | Se restringió a 600 y el directorio a 700. |
| INSERT en réplica rechazado | Resultado esperado, código 1; ID 5 ausente en ambos nodos. |
| Límite de carga de imágenes y carpeta Drive no accesible durante la revisión inicial | Se conservaron las capturas por separado y se validaron las últimas pruebas mediante texto de terminal. El 26/11/2026 se completó la revisión y organización de las evidencias mediante un archivo ZIP, seleccionando 36 de las 80 capturas originales. |

## 3. Inventario de evidencias

Ruta definitiva: `docs/ingenieria/evidencias_ingenieria/issue_69/`.

El 26/11/2026 se completó la organización de las evidencias gráficas correspondientes a DAT-18.

De las 80 capturas originales se seleccionaron 36 imágenes PNG, conservando las necesarias para demostrar la implementación, las pruebas y los resultados finales.

| Grupo de evidencias | Numeración | Cantidad | Estado |
|---|---|---:|---|
| Entorno, configuración inicial y protección de credenciales | 01–07 | 7 | Completo |
| Estado inicial, replicación y permisos de recuperación | 08–14 | 7 | Completo |
| Failover, cambio de timeline e ID 3 | 15–18 | 4 | Completo |
| Inspección, dry-run, respaldo y ejecución de pg_rewind | 19–22 | 4 | Completo |
| Reconfiguración del antiguo primario como réplica | 23–25 | 3 | Completo |
| Inicio de N1, streaming inverso y recuperación de registros | 26–30 | 5 | Completo |
| Rechazo de ID 5, revocación de permisos y WAL final | 31–35 | 5 | Completo |
| Verificación automatizada final 20/20 | 36 | 1 | Completo |
| **Total** | **01–36** | **36** | **Completo** |

### Convención de nombres

Todas las capturas utilizan la siguiente estructura:

`issue69_NN_descripcion.png`

### Resumen

- Capturas originales: 80.
- Capturas seleccionadas: 36.
- Capturas descartadas: 44.
- Formato: PNG.
- Prefijo: `issue69_`.
- Inventario gráfico: completo.

Las capturas documentan el escenario experimental ejecutado, incluyendo el resultado `no rewind required` de pg_rewind y la recuperación efectiva mediante reconfiguración del antiguo primario y reproducción de WAL.

## 4. Resultado final

- N1-R primario y N1 réplica, saludables y en timeline 2.
- Cuatro registros completos idénticos; ID 5 ausente.
- WAL final observado 0/304FC78 y diferencia 0 bytes.
- Usuario de recuperación sin LOGIN y sin los cuatro permisos especiales en ambos nodos.
- `pg_rewind` ejecutado con éxito, sin necesidad de rewind físico.
- Prueba automatizada: 20 aprobadas, 0 fallidas, código 0.

## 5. Seguimiento

| Actividad | Estado |
|---|---|
| Implementación y pruebas manuales | Completadas |
| Scripts de verificación | Completados y ejecutados |
| Documentación técnica | Completada |
| Inventario y selección de capturas | Completado: 36 imágenes PNG |
| Actualizar bitácora IA y registro de decisiones | Actualizado |
| Actualizar Excel | Completado |
| Commit, push, PR e integración a main | Completados |
| Cierre del Issue #69 | Pendiente |

Documentos asociados: [informe técnico](resincronizacion_postgresql_dat18.md) y [README del laboratorio](../../database/postgresql/resincronizacion_dat18/README.md).

## Trazabilidad en GitHub

- Issue: #69 — DAT-18.
- Rama: `feature/dat18-resincronizacion-postgresql`.
- Decisión relacionada: DEC-020.
- Commit de implementación: `a196bb1`.
- Commit de corrección de trazabilidad: `73a517e`.
- Commit de plantilla de variables de entorno: `f7526af`.
- Commit de actualización de la rama con main: `f0e2417`.
- Commit de incorporación de evidencias: `938d534`.
- Evidencias: `docs/ingenieria/evidencias_ingenieria/issue_69/`.
- Cantidad de evidencias: 36 capturas PNG.
- Pull Request: #77, fusionado a main.
- Commit de integración: `70630f9`.
- Archivos integrados: 46.
- Integración a main: completada.
