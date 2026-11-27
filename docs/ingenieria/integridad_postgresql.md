# Integridad y restricciones de PostgreSQL — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA\
**Materia:** Ingeniería de Datos I\
**Responsable:** Vanessa Carolina Torres Rojas\
**Actualización:** 2026-11-27\
**Issues relacionados:** #16 (antecedente), #80 (tercera entrega)\
**Rúbrica:** DAT-04\
**Motor:** PostgreSQL 18

## 1. Objetivo
Documentar restricciones declarativas y controles de negocio, distinguiendo los resultados históricos de la consolidación.

## 2. Archivos utilizados
`database/postgresql/crear_bd.sql`, `actualizar_esquema.sql`, `pruebas_integridad.sql` (histórico), `pruebas_esquema_actualizado.sql` y los scripts DAT-07, DAT-06 y DAT-08. Evidencias en `evidencias_ingenieria/issue_16/` y `evidencias_ingenieria/issue_80/`.

## 3. Restricciones implementadas
PK identifica filas; FK exige referencias existentes; UNIQUE evita duplicados; NOT NULL exige valores; CHECK valida estados, importes, cantidades y formato de correo. El índice LOWER(correo) impide duplicados sin distinguir mayúsculas. El pago debe referenciar exclusivamente pedido o cargo. Foro utiliza UNIQUE NULLS NOT DISTINCT; pregunta y respuesta requieren texto no vacío y fecha de edición no anterior a la creación.

### 3.1. Triggers del esquema consolidado
| Trigger | Evento y tabla | Función |
|---|---|---|
| `trg_proteger_campus_cafeteria` | `BEFORE UPDATE OF id_campus ON cafeteria FOR EACH ROW` | `fn_proteger_campus_cafeteria` |
| `trg_proteger_cafeteria_establecimiento` | `BEFORE UPDATE OF id_cafeteria ON establecimiento FOR EACH ROW` | `fn_proteger_cafeteria_establecimiento` |
| `trg_validar_limite_administradores` | `BEFORE INSERT OR UPDATE OF id_establecimiento ON usuario_establecimiento FOR EACH ROW` | `fn_validar_limite_administradores` |
| `trg_validar_campus_pedido` | `BEFORE INSERT OR UPDATE OF id_campus, id_establecimiento ON pedido FOR EACH ROW` | `fn_validar_campus_pedido` |
| `trg_proteger_origen_pedido` | `BEFORE UPDATE OF id_usuario, id_establecimiento, id_campus ON pedido FOR EACH ROW` | `fn_proteger_origen_pedido` |
| `trg_validar_producto_pedido` | `BEFORE INSERT OR UPDATE OF id_pedido, id_producto ON detalle_pedido FOR EACH ROW` | `fn_validar_producto_pedido` |
| `trg_validar_usuario_cargo` | `BEFORE INSERT OR UPDATE OF id_pedido, id_usuario ON cargo_pendiente FOR EACH ROW` | `fn_validar_usuario_cargo` |
| `trg_crear_foro_establecimiento` | `AFTER INSERT ON establecimiento FOR EACH ROW` | `fn_crear_foro_establecimiento` |
| `trg_validar_ambito_foro` | `BEFORE UPDATE OF id_establecimiento ON foro FOR EACH ROW` | `fn_validar_ambito_foro` |
| `trg_validar_campus_pregunta` | `BEFORE INSERT OR UPDATE ON pregunta FOR EACH ROW` | `fn_validar_campus_pregunta` |
| `trg_proteger_foro_eliminacion` | `BEFORE DELETE ON foro FOR EACH ROW` | `fn_proteger_foro` |
| `trg_proteger_foro_truncado` | `BEFORE TRUNCATE ON foro FOR EACH STATEMENT` | `fn_proteger_foro` |

El límite de administradores actualiza la fila padre sin alterar su valor activo para serializar asignaciones; requiere permiso UPDATE sobre establecimiento. Con aislamiento de snapshot fijo puede producirse 40001; no se realizaron pruebas concurrentes. El control cuenta asignaciones, no autentica ni autoriza roles. DAT-08 agrega un trigger AFTER INSERT/UPDATE/DELETE sobre detalle_pedido y llama al procedimiento DAT-06, que reutiliza DAT-07.

## 4. Pruebas ejecutadas
### 4.1. Antecedente Issue #16 (17/11/2026)
| Caso | Resultado histórico | Captura |
|---|---|---|
| Correo inválido | check_violation | issue16_prueba_correo_invalido.png |
| Campus duplicado | unique_violation | issue16_prueba_campus_duplicado.png |
| FK inexistente | foreign_key_violation | issue16_prueba_clave_foranea.png |
| Correo duplicado | unique_violation | issue16_prueba_correo_duplicado.png |

### 4.2. Issue #80 (27/11/2026)
| Grupo | Comprobación | Resultado en ambas bases |
|---|---|---|
| P01 | Tres asignaciones aceptadas; cuarta rechazada | OK |
| P02 | Campus correcto aceptado; incorrecto rechazado | OK |
| P03 | Producto del menú aceptado; ajeno rechazado | OK |
| P04 | Comentario texto y NULL | OK |
| P05 | INSERT, UPDATE, DELETE: total 50, 75, 0 | OK |
| P06 | Cargo del propietario aceptado; ajeno rechazado | OK |
| P07 | Cambio de propietario rechazado | OK |
| P08 | Foro general y foro automático | OK |
| P09 | Preguntas, respuesta, rechazo de campus particular y eliminación de foro | OK |
| P10 | Cambios de campus de cafetería y cafetería de establecimiento rechazados | OK |

## 5. Mecanismo de ejecución
Ejecutar el script completo después de instalar DAT-07, DAT-06 y DAT-08. Usa BEGIN, DO, datos ficticios, excepciones comprobadas y ROLLBACK. No confirma registros de prueba. P07 no prueba individualmente todas las columnas protegidas; P09 no prueba TRUNCATE ni todas las restricciones de foro.

## 6. Resultados y evidencias
### 6.1. Restricciones históricas del Issue #16
| Tipo | Total | Validadas | No validadas |
|---|---:|---:|---:|
| CHECK | 17 | 17 | 0 |
| FOREIGN KEY | 28 | 28 | 0 |
| PRIMARY KEY | 18 | 18 | 0 |
| UNIQUE | 5 | 5 | 0 |
| Total | 68 | 68 | 0 |

Conteo histórico, no atribuible al esquema nuevo. Capturas: issue16_restricciones_esquema_1.png, issue16_restricciones_esquema_2.png, issue16_restricciones_esquema_3.png, issue16_resumen_restricciones.png.

### 6.2. Issue #80
En la base migrada se observaron 20 tablas, 13 índices personalizados, 11 funciones y 12 triggers; después de instalar DAT-07/06/08, 13 funciones, un procedimiento y 13 triggers. Ambas bases superaron 10/10 grupos con ROLLBACK. Evidencias:
- `issue80_01_verificacion_esquema_actualizado.png`
- `issue80_02_columna_comentario_pedido.png`
- `issue80_03_verificacion_funciones_procedimientos_triggers.png`
- `issue80_04_pruebas_integridad_esquema_actualizado.png`
- `issue80_09_pruebas_reconstruccion_esquema.png`

## 7. Limitaciones y pendientes
No se verificaron autorización exclusiva de ADMIN_GENERAL, concurrencia, disponibilidad al confirmar pedido, transición de estados, generación/liquidación automática de cargos, integración API ni nodos distribuidos. No se comprobó conservación de datos de negocio preexistentes porque la base migrada solo tenía campus y roles. La protección de ubicaciones requiere acuerdo del equipo.

## 8. Conclusión
Se comprobaron diez grupos de controles locales tanto en migración como en reconstrucción. No equivalen a pruebas exhaustivas del sistema.

## 9. Referencias
Scripts indicados en sección 2; Issues #16 y #80; `modelo_relacional.md`.
