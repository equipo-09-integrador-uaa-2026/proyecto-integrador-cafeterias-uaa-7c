# Modelo relacional de PostgreSQL — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA\
**Materia:** Ingeniería de Datos I\
**Responsable:** Vanessa Carolina Torres Rojas\
**Actualización:** 2026-11-27\
**Issues relacionados:** #16 (antecedente), #80 (tercera entrega)\
**Rúbrica:** DAT-02, DAT-04 y DAT-05\
**Motor:** PostgreSQL 18

## 1. Objetivo
Describir el esquema consolidado y sus relaciones. El Issue #16 implementó 18 tablas; el #80 sustituye FAQ por tres entidades de foro y agrega comentarios y controles de negocio. El resultado es de 20 tablas.

## 2. Organización de archivos
`database/postgresql/crear_bd.sql` construye el esquema nuevo; `actualizar_esquema.sql` migra el anterior; `pruebas_esquema_actualizado.sql` verifica diez grupos de casos. Los objetos DAT-07, DAT-06 y DAT-08 se instalan por separado. Véanse los documentos de normalización, integridad, índices, reconstrucción y compatibilidad de esta carpeta.

## 3. Estructura del modelo relacional
| Tabla | Propósito | PK |
|---|---|---|
| `campus` | Campus universitarios | `id_campus` |
| `cafeteria` | Cafeterías por campus | `id_cafeteria` |
| `establecimiento` | Establecimientos por cafetería; activo | `id_establecimiento` |
| `usuario` | Cuentas globales; hash de contraseña | `id_usuario` |
| `rol` | Catálogo de roles | `id_rol` |
| `usuario_rol` | Asignaciones de roles | `id_usuario`, `id_rol` |
| `usuario_establecimiento` | Administradores vinculados a establecimientos | `id_usuario`, `id_establecimiento` |
| `historial_roles` | Historial de asignaciones y revocaciones | `id_historial` |
| `categoria` | Categorías | `id_categoria` |
| `producto` | Fichas de productos | `id_producto` |
| `menu` | Precio y disponibilidad por establecimiento y producto | `id_establecimiento`, `id_producto` |
| `pedido` | Pedido de un usuario a un establecimiento | `id_pedido` |
| `detalle_pedido` | Cantidad, precio histórico y comentario opcional | `id_pedido`, `id_producto` |
| `historial_pedido` | Historial de estados | `id_historial` |
| `cargo_pendiente` | Cargo ficticio por pedido | `id_cargo` |
| `pago` | Pago simulado con destino exclusivo | `id_pago` |
| `movimiento_cargo` | Movimientos del cargo | `id_movimiento` |
| `foro` | Foro general o particular | `id_foro` |
| `pregunta` | Preguntas de usuarios | `id_pregunta` |
| `respuesta` | Respuestas a preguntas | `id_respuesta` |

Los seis grupos originales se mantienen: campus/cafeterías/establecimientos; usuarios/roles; categorías/productos/menús; pedidos; cargos/pagos; foros (antes FAQ). Campus Central, Posta Zootécnica y Campus Sur usan identificadores 1, 2 y 3. Roles: USUARIO_GENERAL, ADMIN_ESTABLECIMIENTO y ADMIN_GENERAL.

## 4. Identificadores y relaciones
Se utilizan SMALLINT en campus y rol; UUID en las demás entidades principales. Las cuatro tablas intermedias utilizan PK compuesta. Las relaciones N:M son usuario–rol, usuario–establecimiento, establecimiento–producto y pedido–producto.

### 4.1. Relaciones mediante FK
| Principal | FK dependiente | Cardinalidad desde principal | Referencia |
|---|---|---|---|
| `campus` | `cafeteria.id_campus` | 1:N | Obligatoria |
| `cafeteria` | `establecimiento.id_cafeteria` | 1:N | Obligatoria |
| `campus` | `usuario.id_campus_origen` | 1:N | Opcional |
| `usuario` | `usuario_rol.id_usuario` | 1:N | Obligatoria |
| `rol` | `usuario_rol.id_rol` | 1:N | Obligatoria |
| `usuario` | `usuario_rol.asignado_por` | 1:N | Opcional |
| `usuario` | `usuario_establecimiento.id_usuario` | 1:N | Obligatoria |
| `establecimiento` | `usuario_establecimiento.id_establecimiento` | 1:N | Obligatoria |
| `usuario` | `historial_roles.id_usuario` | 1:N | Obligatoria |
| `rol` | `historial_roles.id_rol` | 1:N | Obligatoria |
| `usuario` | `historial_roles.realizado_por` | 1:N | Opcional |
| `categoria` | `producto.id_categoria` | 1:N | Obligatoria |
| `establecimiento` | `menu.id_establecimiento` | 1:N | Obligatoria |
| `producto` | `menu.id_producto` | 1:N | Obligatoria |
| `usuario` | `pedido.id_usuario` | 1:N | Obligatoria |
| `establecimiento` | `pedido.id_establecimiento` | 1:N | Obligatoria |
| `campus` | `pedido.id_campus` | 1:N | Obligatoria |
| `pedido` | `detalle_pedido.id_pedido` | 1:N | Obligatoria |
| `producto` | `detalle_pedido.id_producto` | 1:N | Obligatoria |
| `pedido` | `historial_pedido.id_pedido` | 1:N | Obligatoria |
| `usuario` | `historial_pedido.cambiado_por` | 1:N | Opcional |
| `pedido` | `cargo_pendiente.id_pedido` | 1:0..1 | Obligatoria |
| `usuario` | `cargo_pendiente.id_usuario` | 1:N | Obligatoria |
| `pedido` | `pago.id_pedido` | 1:N | Opcional |
| `cargo_pendiente` | `pago.id_cargo` | 1:N | Opcional |
| `cargo_pendiente` | `movimiento_cargo.id_cargo` | 1:N | Obligatoria |
| `pago` | `movimiento_cargo.id_pago` | 1:N | Opcional |
| `establecimiento` | `foro.id_establecimiento` | 1:0..1 | Opcional |
| `foro` | `pregunta.id_foro` | 1:N | Obligatoria |
| `usuario` | `pregunta.id_usuario` | 1:N | Obligatoria |
| `campus` | `pregunta.id_campus` | 1:N | Opcional |
| `pregunta` | `respuesta.id_pregunta` | 1:N | Obligatoria |
| `usuario` | `respuesta.id_usuario` | 1:N | Obligatoria |

En 1:N la entidad principal puede tener cero filas dependientes. Un foro general no referencia establecimiento; un establecimiento tiene un foro particular generado automáticamente. La unicidad NULLS NOT DISTINCT impide duplicar el foro general o el particular. Un pedido tiene como máximo un cargo. Pago referencia exclusivamente pedido o cargo. Las FK opcionales admiten NULL.

### 4.2. Reglas especiales
El campus del pedido se obtiene de establecimiento → cafeteria → campus; se conserva id_campus para distribución lógica. El origen del pedido y las ubicaciones de cafetería y establecimiento no se pueden modificar. El usuario del cargo coincide con el propietario del pedido. El producto debe pertenecer al menú al registrar el detalle; el precio histórico y el comentario corresponden a la línea completa. Se limitan a tres las asignaciones por establecimiento; la autorización por rol queda en la API. Solo el foro general admite clasificación directa por campus. Se conservan foros incluso al desactivar un establecimiento. No hay borrado en cascada.

La columna opcional usuario.id_campus_origen se conserva por compatibilidad; difiere de DEC-002 y requiere decisión del equipo. No restringe el acceso por campus.

### 4.3. Diagrama
[Diagrama relacional actualizado](diagramas/modelo_relacional_cafeterias_uaa.svg): 20 tablas, columnas, PK y FK. Las reglas de negocio adicionales se documentan en integridad; no representa fragmentación física.

## 5. Restricciones de integridad
PK, FK, UNIQUE, NOT NULL, CHECK y el índice único LOWER(correo) se conservan. Se añaden funciones y triggers de integridad y foros. Consulte `integridad_postgresql.md` para los controles y sus pruebas. Los pagos siguen siendo simulados, sin pasarela real.

## 6. Índices implementados
| Índice | Tabla | Columnas |
|---|---|---|
| `idx_usuario_correo` | `usuario` | `LOWER(correo)` |
| `idx_cafeteria_campus` | `cafeteria` | `id_campus` |
| `idx_establecimiento_cafeteria` | `establecimiento` | `id_cafeteria` |
| `idx_producto_categoria` | `producto` | `id_categoria` |
| `idx_menu_producto` | `menu` | `id_producto` |
| `idx_pedido_campus_fecha` | `pedido` | `id_campus, fecha_hora DESC` |
| `idx_pedido_usuario_fecha` | `pedido` | `id_usuario, fecha_hora DESC` |
| `idx_pedido_establecimiento` | `pedido` | `id_establecimiento, estado` |
| `idx_pregunta_foro_fecha` | `pregunta` | `id_foro, fecha_creacion DESC` |
| `idx_pregunta_foro_campus_fecha` | `pregunta` | `id_foro, id_campus, fecha_creacion DESC` |
| `idx_pregunta_usuario` | `pregunta` | `id_usuario` |
| `idx_respuesta_pregunta_fecha` | `respuesta` | `id_pregunta, fecha_creacion` |
| `idx_respuesta_usuario` | `respuesta` | `id_usuario` |

## 7. Verificaciones realizadas
Issue #16: 18 tablas, ocho índices personalizados, validaciones de correo y FK; evidencias en `evidencias_ingenieria/issue_16/`. Issue #80: 20 tablas, 13 índices personalizados, 3 campus, 3 roles, 1 foro general en la base migrada; tras instalar DAT-07/06/08: 13 funciones, un procedimiento y 13 triggers. Diez grupos de pruebas aprobados en desarrollo y reconstrucción. Evidencias en `evidencias_ingenieria/issue_80/`.

## 8. Limitaciones y actividades pendientes
No se ha comprobado concurrencia, autorización de roles, integración completa de pedidos/foros con FastAPI y Flutter, ni aplicación del esquema a nodos distribuidos. Falta acordar disponibilidad al confirmar pedidos, transición de estados, cargos y liquidación, además de la política de cambios de ubicación. No se declara normalización absoluta.

## 9. Conclusión
El esquema consolidado amplía el modelo inicial y cuenta con pruebas locales reproducibles de migración y reconstrucción.

## 10. Referencias
Issues #16 y #80; DEC-002, DEC-003, DEC-004, DEC-014; scripts PostgreSQL y evidencias de ambos issues.
