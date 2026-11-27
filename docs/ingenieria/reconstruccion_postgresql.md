# Reconstrucción del esquema PostgreSQL — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA\
**Materia:** Ingeniería de Datos I\
**Responsable:** Vanessa Carolina Torres Rojas\
**Actualización:** 2026-11-27\
**Issues relacionados:** #16 (antecedente), #80 (tercera entrega)\
**Rúbrica:** DAT-02, DAT-04 y DAT-05\
**Motor:** PostgreSQL 18

## 1. Objetivo
Comprobar la reproducibilidad del esquema consolidado mediante actualización de una base existente y reconstrucción independiente.

## 2. Entorno de prueba
PostgreSQL 18, pgAdmin, 27/11/2026. Migración: `cafeterias_uaa_dev`. Reconstrucción: `cafeterias_uaa_prueba_issue80`.

## 3. Procedimiento
### 3.1. Migración única
1. Respaldar la base si contiene datos y detener clientes que escriben. Usar propietario de tablas.
2. Abrir Query Tool conectado a `cafeterias_uaa_dev` (nombre exigido por el script).
3. Ejecutar `database/postgresql/actualizar_esquema.sql` completo. No ejecutar crear_bd.sql sobre tablas existentes.
4. El script exige las 17 tablas originales y acepta FAQ opcional vacía; si FAQ contiene información o existen inconsistencias, aborta. Los detalles históricos que ya no pertenecen al menú requieren revisión antes de migrar. No está diseñado para repetirse ni para nodos fragmentados.
5. Verificar tablas, índices, funciones, triggers, campus, roles, foro y comentario.

### 3.2. Reconstrucción nueva
Crear `cafeterias_uaa_prueba_issue80` vacía, conectar Query Tool y ejecutar `database/postgresql/crear_bd.sql` completo. No ejecutar actualizar_esquema.sql.

### 3.3. Instalación común y pruebas
En cada base ejecutar, en este orden (rutas relativas a database/postgresql/):
1. `funciones/calcular_total_pedido.sql`
2. `procedimientos/actualizar_total_pedido.sql`
3. `triggers/actualizar_total_pedido_trigger.sql`
4. `pruebas_esquema_actualizado.sql`

Los tres primeros instalan DAT-07/06/08; el último utiliza una transacción y ROLLBACK.

## 4. Resultados obtenidos
| Verificación | Migración | Reconstrucción |
|---|---|---|
| Ejecución de esquema | Correcta | Correcta |
| Tablas | 20 verificadas | 20 definidas |
| Índices personalizados | 13 verificados | 13 definidos |
| Funciones tras instalación | 13 verificadas | Scripts ejecutados sin error |
| Procedimientos | 1 verificado | Script ejecutado sin error |
| Triggers | 13 verificados | Scripts ejecutados sin error |
| Campus y roles | 3 y 3 | Datos iniciales del script |
| Pruebas | 10/10 | 10/10 |
| ROLLBACK | Correcto | Correcto |

Los conteos de la base reconstruida no se presentan como una segunda consulta independiente; se documenta ejecución satisfactoria de los scripts y pruebas.

## 5. Evidencias
Carpeta `evidencias_ingenieria/issue_80/`:
- issue80_01_verificacion_esquema_actualizado.png
- issue80_02_columna_comentario_pedido.png
- issue80_03_verificacion_funciones_procedimientos_triggers.png
- issue80_04_pruebas_integridad_esquema_actualizado.png
- issue80_05_reconstruccion_esquema.png
- issue80_06_reconstruccion_funcion_dat07.png
- issue80_07_reconstruccion_procedimiento_dat06.png
- issue80_08_reconstruccion_trigger_dat08.png
- issue80_09_pruebas_reconstruccion_esquema.png

### 5.1. Antecedente histórico
El 17/11/2026 el Issue #16 reconstruyó `cafeterias_uaa_prueba` con 18 tablas, 8 índices, 3 campus y 3 roles; última instrucción ALTER TABLE satisfactoria. Evidencias `issue16_reconstruccion_bd.png` e `issue16_ejecucion_script.png` en issue_16.

## 6. Limitaciones
La migración local partió de 17 tablas sin datos de negocio (solo campus y roles). No prueba preservación de un catálogo poblado ni migración de FAQ con registros. No se ensayó restauración de respaldo, concurrencia, distribución ni integración API.

## 7. Conclusión
Ambas modalidades fueron ejecutadas localmente y superaron los diez grupos de pruebas.

## 8. Referencias
Scripts indicados, `modelo_relacional.md`, `integridad_postgresql.md`, Issues #16 y #80.
