# Bitácora de ejecución — DAT-18

**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #69  
**Fecha:** 25/11/2026 (hora local de Aguascalientes, UTC-06:00)

## 1. Registro de ejecución

La secuencia se reconstruyó a partir de los resultados de terminal y capturas compartidas. Las horas indicadas corresponden a registros o capturas disponibles, no a mediciones de duración; el resto queda sin hora exacta hasta revisar las evidencias.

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
| Límite de carga de imágenes y carpeta Drive no accesible durante la revisión | Se conservaron las capturas por separado y se validaron las últimas pruebas mediante texto de terminal. Inventario gráfico pendiente. |

## 3. Inventario de evidencias

Ruta prevista: `docs/ingenieria/evidencias_ingenieria/issue_69/`.

| Grupo de evidencias | Estado |
|---|---|
| Entorno, Compose y protección de credenciales | Pendiente de inventario |
| Primario, roles, HBA y copia base | Pendiente de inventario |
| Datos iniciales y permisos de recuperación | Pendiente de inventario |
| Failover, cambio de timeline e ID 3 | Pendiente de inventario |
| Inspección, error de autenticación y dry-run | Pendiente de inventario |
| Respaldo, rewind y configuración de réplica | Pendiente de inventario |
| Inicio de N1, streaming inverso y registros | Pendiente de inventario |
| ID 4, rechazo ID 5, revocaciones y WAL final | Resultados textuales verificados; capturas pendientes de revisión |
| Scripts y resultado 20/20 | Resultados textuales verificados; capturas pendientes de revisión |

No se especifica número total ni nombres definitivos de imágenes hasta recibir y revisar el ZIP. Antes de versionar, comprobar que no aparezcan contraseñas ni contenido de `.pgpass` o `.env`.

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
| Documentación técnica | Borrador preparado |
| Inventario y selección de capturas | Pendiente |
| Actualizar bitácora IA, registro de decisiones y Excel | Pendiente |
| Commit, push, PR, integración y cierre del issue | Pendiente |

Documentos asociados: [informe técnico](resincronizacion_postgresql_dat18.md) y [README del laboratorio](../../database/postgresql/resincronizacion_dat18/README.md).
