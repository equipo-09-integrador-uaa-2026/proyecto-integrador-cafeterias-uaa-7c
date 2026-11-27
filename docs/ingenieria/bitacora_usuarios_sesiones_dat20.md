# Bitácora de ejecución — DAT-20

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #79 | **Materia:** Ingeniería de Datos I | **Entrega:** Segunda  
**Periodo:** 26–27/11/2026

## 1. Secuencia de ejecución

Las fechas corresponden a las salidas compartidas y al desarrollo del laboratorio. No se asignan horas exactas cuando no están disponibles.

| Orden | Actividad | Resultado |
|---|---|---|
| 1 | Inventario Docker y preparación DAT-17 | N1 y N1-R saludables, recuperación f/t y streaming async |
| 2 | Consulta inicial PostgreSQL | Dos roles, cero sesiones adicionales por nodo |
| 3 | Carga PowerShell de 90 segundos | Cuatro trabajos y cuatro sesiones activas identificadas; inicio registrado 26/11/2026 21:21:08–09 UTC |
| 4 | Autenticación local con contraseña inválida | Aceptada, código 0; investigación de HBA |
| 5 | Finalización PostgreSQL | Cero sesiones DAT-20 en cada nodo |
| 6 | Autenticación entre contenedores | Rechazada, código 2 |
| 7 | Preparación MongoDB con Compose existente | `.env` ignorado; imagen 8.0.38, red, volumen y contenedor creados |
| 8 | Inicio de sesión administrativa | Primer intento manual fallido; conexión con variables del contenedor exitosa |
| 9 | Usuarios y conexiones iniciales MongoDB | root, readWrite; 6 actuales y 2 activas |
| 10 | Primer intento de carga MongoDB | Dos trabajos fallidos por sintaxis de comillas |
| 11 | Carga corregida | Dos clientes autenticados; 16 conexiones globales y seis del usuario de aplicación |
| 12 | Autenticación inválida MongoDB | Rechazada, código 1 |
| 13 | Finalización MongoDB | Ambos trabajos Completed; 6 conexiones globales, 2 activas, filtro [] |
| 14 | Consolidación y recuperación de archivos | MongoDB movido a ruta correcta; scripts PostgreSQL recuperados con git stash apply |
| 15 | Verificación de script MongoDB | Código 0; 4 conexiones, 1 activa, filtro [] |
| 16 | Organización de evidencias | 18 capturas seleccionadas de 23 |

## 2. Incidencias y solución

| Incidencia | Solución y alcance |
|---|---|
| Contenedores DAT-17 detenidos con código 255 | Se iniciaron los existentes y se verificaron roles y replicación. No se determinó la causa exacta de la detención. |
| Contraseña inválida aceptada en loopback PostgreSQL | Regla trust confirmada; prueba por red Docker con SCRAM rechazada. HBA sin cambios. |
| Autenticación manual inicial MongoDB fallida | Se usaron variables de entorno del contenedor. No se determinó la causa exacta del fallo manual. |
| `db.runCommand` no reconocido | La terminal seguía en PowerShell tras el fallo de autenticación; se ingresó correctamente a mongosh. |
| Error `Syntax error: "(" unexpected` | Se sustituyó --eval dentro de sh por envío de JavaScript mediante entrada estándar. |
| Archivos MongoDB creados en otra rama y directorio | Cambio a rama DAT-20 y movimiento de los dos archivos a `database/mongodb/sesiones_dat20/pruebas/`. |
| Scripts PostgreSQL ausentes del árbol de trabajo | Se verificó el stash DAT-20 y se recuperó con apply, conservando el respaldo. |

## 3. Inventario de evidencias

Ruta: `docs/ingenieria/evidencias_ingenieria/issue_79/`.

| Núm. | Archivo |
|---|---|
| 01 | `issue79_01_postgresql_nodos_saludables.png` |
| 02 | `issue79_02_postgresql_roles_replicacion.png` |
| 03 | `issue79_03_postgresql_usuarios_sesiones_iniciales.png` |
| 04 | `issue79_04_postgresql_sesiones_durante_carga.png` |
| 05 | `issue79_05_postgresql_carga_finalizada.png` |
| 06 | `issue79_06_postgresql_incidencia_autenticacion_local.png` |
| 07 | `issue79_07_postgresql_sesiones_finales.png` |
| 08 | `issue79_08_postgresql_autenticacion_rechazada.png` |
| 09 | `issue79_09_mongodb_env_excluido_git.png` |
| 10 | `issue79_10_mongodb_contenedor_iniciado.png` |
| 11 | `issue79_11_mongodb_version_conexion.png` |
| 12 | `issue79_12_mongodb_usuario_administrador.png` |
| 13 | `issue79_13_mongodb_usuario_aplicacion_conexiones_iniciales.png` |
| 14 | `issue79_14_mongodb_clientes_concurrentes.png` |
| 15 | `issue79_15_mongodb_conexiones_durante_carga.png` |
| 16 | `issue79_16_mongodb_conexiones_usuario_aplicacion.png` |
| 17 | `issue79_17_mongodb_autenticacion_rechazada.png` |
| 18 | `issue79_18_mongodb_clientes_finalizados.png` |

Total: 23 originales, 18 seleccionadas, 5 excluidas de la selección. No se modificó el contenido de las imágenes. La revisión visual previa no detectó contraseñas privadas visibles; se recomienda confirmación final antes del push.

Resultados respaldados por texto de terminal, sin captura identificada en el ZIP: reglas HBA, estado final MongoDB (6 conexiones y filtro vacío) y ejecución independiente del JavaScript (código 0).

## 4. Resultado y seguimiento

| Actividad | Estado |
|---|---|
| Casos manuales PostgreSQL | 4/4, con corrección de P03 |
| Casos manuales MongoDB | 4/4, con corrección del comando de P02 |
| Scripts de consulta y carga PostgreSQL | Ejecutados |
| Script de consulta MongoDB | Ejecutado, código 0 |
| Script de carga MongoDB | Consolidado, sin ejecución independiente |
| Evidencias | 18 imágenes organizadas |
| Documentación técnica y README | Completados |
| Bitácora IA y DEC-022 | Actualizadas |
| Commit y push | Completados |
| Pull Request #81 | Creado |
| Integración a main | Pendiente |
| Actualización de Excel y cierre del Issue #79 | Pendientes |

## 5. Trazabilidad

- Issue: #79 — DAT-20.
- Rama: `feature/dat20-usuarios-sesiones-carga`.
- Decisión relacionada: DEC-022.
- Informe: [usuarios_sesiones_dat20.md](usuarios_sesiones_dat20.md).
- Commit de implementación, documentación y evidencias: `dbe1225`.
- Pull Request: #81.
- Evidencias: `docs/ingenieria/evidencias_ingenieria/issue_79/`.
- Cantidad de evidencias: 18 capturas PNG.
- Archivos publicados: 28.
- Casos manuales aprobados: 8 de 8.
- Integración a main: pendiente.

