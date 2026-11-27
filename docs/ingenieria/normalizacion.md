# Normalización del modelo relacional — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA\
**Materia:** Ingeniería de Datos I\
**Responsable:** Vanessa Carolina Torres Rojas\
**Actualización:** 2026-11-27\
**Issues relacionados:** #16 (antecedente), #80 (tercera entrega)\
**Rúbrica:** DAT-03\
**Motor:** PostgreSQL 18

## 1. Objetivo
Actualizar el análisis de las 18 tablas del Issue #16 a las 20 del Issue #80, sin declarar que las redundancias controladas equivalen a 3FN.

## 2. Conceptos de normalización
1FN: valores indivisibles dentro del modelo adoptado y sin grupos repetitivos. 2FN: atributos no clave dependientes de la clave completa. 3FN: ausencia de dependencias transitivas indebidas entre atributos no clave.

## 3. Análisis de las 20 tablas
| Tabla | Propósito y dependencia | PK |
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

## 4. Primera forma normal
Las colecciones de productos, roles, preguntas y respuestas se representan mediante filas relacionadas. Ingredientes y alérgenos permanecen TEXT: si contienen listas consultables individualmente, su 1FN estricta requiere revisión. El comentario TEXT opcional es un valor de la línea, no una colección de personalizaciones por unidad.

## 5. Segunda forma normal
Las claves compuestas de usuario_rol, usuario_establecimiento, menu y detalle_pedido identifican asignaciones u ofertas/líneas completas. Precio y disponibilidad dependen de establecimiento y producto; cantidad, precio histórico y comentario dependen de pedido y producto. No se duplican fichas descriptivas en estas tablas.

## 6. Tercera forma normal y redundancias
### 6.1. Campus del pedido
id_establecimiento determina indirectamente id_campus. Se conserva este último para enrutamiento lógico. El trigger valida el campus y otros triggers impiden cambios de origen y ubicación. P02, P07 (propietario) y P10 aportan evidencia local; no acreditan distribución física.
### 6.2. Usuario del cargo
id_pedido determina id_usuario; se conserva para consultas operativas y se valida con trigger. P06 verifica aceptación del propietario y rechazo de otro usuario; P07 impide cambiar propietario.
### 6.3. Total del pedido
El total almacenado deriva de SUM(cantidad * precio_unitario). DAT-07 calcula, DAT-06 actualiza, DAT-08 ejecuta el procedimiento tras cambios de detalle. P05 comprueba 50, 75 y 0. No se acredita protección frente a toda escritura directa o concurrencia.
### 6.4. Ingredientes y alérgenos
Se mantienen TEXT por compatibilidad con el catálogo; separar entidades requiere acordar necesidades de consulta.
### 6.5. Foros
foro separa el ámbito de la pregunta y respuesta. No duplica el nombre del establecimiento. En foro particular el campus deriva de ubicación; pregunta.id_campus solo clasifica el foro general. Las respuestas se relacionan con la pregunta sin duplicar su contenido ni autor.

## 7. Anomalías que se busca evitar
Inserción: FK y reglas de negocio impiden vínculos inválidos. Actualización: se conservan precios históricos y origen; el total se recalcula al cambiar detalles. Eliminación: las FK y protección de foros impiden referencias huérfanas; los detalles históricos no dependen de la permanencia del producto en el menú actual.

## 8. Resultados del análisis
Los controles locales mitigan anomalías identificadas en #16, sin eliminar todas las redundancias. Las diez pruebas del #80 se aprobaron en dos bases PostgreSQL 18. No se declara cumplimiento absoluto de 3FN.

## 9. Actividades pendientes
Acordar representación de ingredientes/alérgenos, id_campus_origen frente a DEC-002, restricciones de cambios de ubicación y pruebas concurrentes/distribuidas. Revisar escrituras directas al total y políticas de autorización.

## 10. Conclusión
La separación de entidades y las dependencias identificadas justifican el modelo consolidado y sus redundancias operativas controladas.

## 11. Referencias
`database/postgresql/crear_bd.sql`, `pruebas_esquema_actualizado.sql`, `modelo_relacional.md`, DEC-014, Issues #16 y #80.
