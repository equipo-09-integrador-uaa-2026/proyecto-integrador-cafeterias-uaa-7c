# Bitácora de ejecución — DAT-17

**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #66  
**Fecha:** 25/11/2026 (hora local de Aguascalientes, UTC-06:00)

## 1. Registro de ejecución

Las horas se obtuvieron de los nombres originales de las capturas; corresponden a la toma de evidencia, no a mediciones exactas de duración de las operaciones.

| Intervalo aproximado | Actividad | Resultado |
|---|---|---|
| 18:00–18:21 | Preparación de archivos y validación Compose | `.env` ignorado; servicios n1 y n1r reconocidos. |
| 18:25–18:35 | Inicio de N1 y usuario de replicación | PostgreSQL 18.7; primario saludable; rol LOGIN y REPLICATION sin SUPERUSER. |
| 18:44–18:49 | HBA, autenticación y volúmenes | Regla SCRAM sin errores; IDENTIFY_SYSTEM satisfactorio; dos volúmenes. |
| 19:22–19:29 | Copia base, credenciales e inicio de réplica | 31 690 kB al 100 %; standby.signal; permisos 600; streaming async. |
| 19:33–19:37 | Datos iniciales y primera ejecución del script de estado | Dos registros en cada nodo; LSN 0/3036428. |
| 19:41–19:46 | Desconexión y verificación de streaming | Ambos nodos activos; N1-R fuera de red; cero filas de replicación; timeouts de 1min. |
| 19:47–19:49 | Escritura y comparación de registros; prueba negativa | N1: tres registros; N1-R: dos; escritura rechazada con código 1; roles conservados. |
| 19:52–19:57 | Medición WAL y verificación automatizada | 776 bytes de diferencia; 15 aprobadas, 0 fallidas; código 0. |
| 19:59–20:02 | Reconexión y estado final | Streaming restaurado; tres registros en ambos nodos; LSN 0/3036870 en las muestras finales. |

## 2. Incidencias

| Incidencia observada | Tratamiento |
|---|---|
| Primer intento de contraseña vacía para dat17_replica | Se repitió la asignación interactiva y se verificó la autenticación mediante IDENTIFY_SYSTEM. |
| Aviso de volumen N1-R creado fuera de Compose | Se conservó el volumen preparado mediante pg_basebackup; el contenedor inició y se verificó healthy. |
| Código 1 al intentar INSERT en réplica | Resultado esperado de la prueba negativa; no se insertó el ID 4. |

## 3. Inventario de evidencias

Se conservan 32 de las 64 capturas originales. Las restantes se excluyeron por redundancia o menor relevancia. No se observaron contraseñas visibles en las seleccionadas; contienen rutas locales, usuarios técnicos e IP privadas. Los nombres corresponden a la carpeta confirmada por la responsable.

| Hora de captura | Evidencia |
|---|---|
| 18:00:41 | [issue66_env_ignorado.png](evidencias_ingenieria/issue_66/issue66_env_ignorado.png) |
| 18:04:47 | [issue66_validacion_compose.png](evidencias_ingenieria/issue_66/issue66_validacion_compose.png) |
| 18:26:20 | [issue66_creacion_primario.png](evidencias_ingenieria/issue_66/issue66_creacion_primario.png) |
| 18:31:02 | [issue66_version_postgresql.png](evidencias_ingenieria/issue_66/issue66_version_postgresql.png) |
| 18:35:13 | [issue66_usuario_replicacion.png](evidencias_ingenieria/issue_66/issue66_usuario_replicacion.png) |
| 18:47:00 | [issue66_regla_hba.png](evidencias_ingenieria/issue_66/issue66_regla_hba.png) |
| 18:47:47 | [issue66_conexion_replicacion.png](evidencias_ingenieria/issue_66/issue66_conexion_replicacion.png) |
| 18:49:55 | [issue66_volumenes.png](evidencias_ingenieria/issue_66/issue66_volumenes.png) |
| 19:22:56 | [issue66_copia_base.png](evidencias_ingenieria/issue_66/issue66_copia_base.png) |
| 19:23:34 | [issue66_standby_signal.png](evidencias_ingenieria/issue_66/issue66_standby_signal.png) |
| 19:26:22 | [issue66_permisos_pgpass.png](evidencias_ingenieria/issue_66/issue66_permisos_pgpass.png) |
| 19:27:18 | [issue66_nodos_activos.png](evidencias_ingenieria/issue_66/issue66_nodos_activos.png) |
| 19:33:36 | [issue66_datos_sinteticos.png](evidencias_ingenieria/issue_66/issue66_datos_sinteticos.png) |
| 19:37:18 | [issue66_estado_inicial_1.png](evidencias_ingenieria/issue_66/issue66_estado_inicial_1.png) |
| 19:37:38 | [issue66_estado_inicial_2.png](evidencias_ingenieria/issue_66/issue66_estado_inicial_2.png) |
| 19:41:43 | [issue66_red_inicial.png](evidencias_ingenieria/issue_66/issue66_red_inicial.png) |
| 19:42:30 | [issue66_desconexion_replica.png](evidencias_ingenieria/issue_66/issue66_desconexion_replica.png) |
| 19:46:12 | [issue66_timeouts_wal.png](evidencias_ingenieria/issue_66/issue66_timeouts_wal.png) |
| 19:47:23 | [issue66_escritura_primario.png](evidencias_ingenieria/issue_66/issue66_escritura_primario.png) |
| 19:47:46 | [issue66_datos_primario_particion.png](evidencias_ingenieria/issue_66/issue66_datos_primario_particion.png) |
| 19:48:06 | [issue66_datos_replica_particion.png](evidencias_ingenieria/issue_66/issue66_datos_replica_particion.png) |
| 19:48:27 | [issue66_rechazo_escritura_replica.png](evidencias_ingenieria/issue_66/issue66_rechazo_escritura_replica.png) |
| 19:48:46 | [issue66_codigo_salida_prueba_negativa.png](evidencias_ingenieria/issue_66/issue66_codigo_salida_prueba_negativa.png) |
| 19:54:13 | [issue66_diferencia_wal_bytes.png](evidencias_ingenieria/issue_66/issue66_diferencia_wal_bytes.png) |
| 19:54:55 | [issue66_estado_particion_1.png](evidencias_ingenieria/issue_66/issue66_estado_particion_1.png) |
| 19:55:14 | [issue66_estado_particion_2.png](evidencias_ingenieria/issue_66/issue66_estado_particion_2.png) |
| 19:56:36 | [issue66_verificacion_automatizada.png](evidencias_ingenieria/issue_66/issue66_verificacion_automatizada.png) |
| 19:57:03 | [issue66_codigo_salida_verificacion.png](evidencias_ingenieria/issue_66/issue66_codigo_salida_verificacion.png) |
| 19:59:34 | [issue66_red_restaurada.png](evidencias_ingenieria/issue_66/issue66_red_restaurada.png) |
| 20:01:35 | [issue66_registro_recuperado_replica.png](evidencias_ingenieria/issue_66/issue66_registro_recuperado_replica.png) |
| 20:02:08 | [issue66_estado_final_1.png](evidencias_ingenieria/issue_66/issue66_estado_final_1.png) |
| 20:02:23 | [issue66_estado_final_2.png](evidencias_ingenieria/issue_66/issue66_estado_final_2.png) |

## 4. Resultado final

- Pruebas automatizadas aprobadas: 15 de 15.
- Código de salida: 0.
- Diferencia WAL durante la partición: 776 bytes.
- Registro C recuperado tras reconectar la réplica.
- Ambos nodos conservan sus roles originales.

La evidencia corresponde a psql y PowerShell, no a pgAdmin. El estado final no constituye una prueba de failover ni de recuperación del antiguo primario.

## 5. Seguimiento

La implementación y las pruebas locales están verificadas mediante capturas. La actualización de bitácora IA, registro de decisiones, rúbrica Excel, revisión del PR e integración a main permanece pendiente de confirmación. No se asigna un commit ni PR inexistente.
