# Modelo relacional de PostgreSQL — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 2026-11-17  
**Issue relacionado:** #16  
**Rúbrica:** DAT-02, con implementación inicial de DAT-04 y DAT-05  
**Motor:** PostgreSQL 18

## 1. Objetivo

Diseñar e implementar el esquema relacional inicial que permitirá almacenar la información de campus, cafeterías, establecimientos, usuarios, roles, productos, menús, pedidos y pagos simulados.

El modelo utiliza relaciones mediante claves primarias y foráneas, restricciones de integridad e índices para facilitar la consulta de información.

## 2. Organización de archivos

| Archivo | Responsabilidad |
|---|---|
| `database/postgresql/crear_bd.sql` | Crear las tablas, relaciones, restricciones, datos iniciales e índices. |
| `database/postgresql/pruebas_integridad.sql` | Ejecutar pruebas controladas sobre restricciones. |
| `docs/ingenieria/modelo_relacional.md` | Describir el esquema implementado. |
| `docs/ingenieria/normalizacion.md` | Documentar el análisis de normalización. |
| `docs/ingenieria/integridad_postgresql.md` | Documentar las verificaciones de integridad. |
| `docs/ingenieria/indices_postgresql.md` | Explicar los índices y las consultas que apoyan. |

## 3. Estructura del modelo relacional

El esquema inicial está compuesto por **18 tablas**, organizadas en seis grupos funcionales.

### 3.1. Campus, cafeterías y establecimientos

| Tabla | Propósito |
|---|---|
| `campus` | Registrar los campus considerados en el proyecto. |
| `cafeteria` | Registrar las cafeterías y relacionarlas con un campus. |
| `establecimiento` | Registrar los establecimientos que pertenecen a cada cafetería. |

La estructura principal del catálogo es:

**Campus → Cafetería → Establecimiento**

Cada cafetería pertenece a un campus y cada establecimiento pertenece a una cafetería.

### 3.2. Usuarios, roles y permisos

| Tabla | Propósito |
|---|---|
| `usuario` | Almacenar cuentas de usuarios y sus datos básicos. |
| `rol` | Definir los tipos de roles disponibles. |
| `usuario_rol` | Relacionar usuarios con roles asignados. |
| `usuario_establecimiento` | Relacionar usuarios con los establecimientos que administran. |
| `historial_roles` | Registrar asignaciones y revocaciones de roles. |

Se consideran tres roles iniciales:

- `USUARIO_GENERAL`
- `ADMIN_ESTABLECIMIENTO`
- `ADMIN_GENERAL`

Las tablas intermedias permiten representar relaciones de muchos a muchos entre usuarios, roles y establecimientos.

La restricción de un máximo de tres administradores por establecimiento y la autorización exclusiva del administrador general para asignar roles todavía requieren implementación adicional.

### 3.3. Categorías, productos y menús

| Tabla | Propósito |
|---|---|
| `categoria` | Clasificar los productos. |
| `producto` | Registrar los datos descriptivos de cada producto. |
| `menu` | Relacionar productos con establecimientos y almacenar precio y disponibilidad. |

El precio y la disponibilidad se almacenan en `menu`, ya que pueden variar según el establecimiento que ofrece cada producto.

La tabla `menu` utiliza una clave primaria compuesta por `id_establecimiento` e `id_producto`.

### 3.4. Pedidos e historial

| Tabla | Propósito |
|---|---|
| `pedido` | Registrar pedidos realizados por usuarios a establecimientos. |
| `detalle_pedido` | Registrar productos, cantidades y precios unitarios de cada pedido. |
| `historial_pedido` | Conservar un registro de los estados por los que pasa cada pedido. |

Cada pedido pertenece a un usuario y a un establecimiento.

La tabla `pedido` también contiene `id_campus`, previsto como referencia para la futura fragmentación horizontal de datos.

El detalle permite incluir varios productos dentro de un mismo pedido.

### 3.5. Cargos y pagos simulados

| Tabla | Propósito |
|---|---|
| `cargo_pendiente` | Registrar cargos ficticios derivados de pedidos no recogidos. |
| `pago` | Registrar operaciones de pago exclusivamente simuladas. |
| `movimiento_cargo` | Conservar movimientos relacionados con los cargos pendientes. |

Los métodos registrados en el modelo son `EFECTIVO` y `TARJETA_SIMULADA`.

El esquema no procesa transacciones bancarias reales.

La tabla `pago` utiliza una restricción para asociar cada registro con un pedido o con un cargo pendiente, pero no con ambos simultáneamente.

### 3.6. Preguntas frecuentes

| Tabla | Propósito |
|---|---|
| `faq` | Almacenar preguntas frecuentes generales o relacionadas con una cafetería. |

Cuando `id_cafeteria` es nulo, la pregunta puede considerarse general del sistema.


## 4. Identificadores y relaciones

El modelo relacional implementado en `database/postgresql/crear_bd.sql` está compuesto por 18 tablas.

Se utilizan:

- `SMALLINT` como clave primaria en `campus` y `rol`.
- `UUID` como clave primaria en la mayoría de las entidades.
- Claves primarias compuestas en `usuario_rol`, `usuario_establecimiento`, `menu` y `detalle_pedido`.
- Claves foráneas para representar las relaciones entre tablas.

Las relaciones documentadas corresponden al esquema PostgreSQL implementado, no a relaciones propuestas para versiones futuras.

### 4.1. Relaciones uno a muchos (1:N)

La siguiente tabla identifica las relaciones basadas en claves foráneas del esquema actual.

| Tabla principal (1) | Tabla relacionada (N) | Clave foránea | Observación |
|---|---|---|---|
| `campus` | `cafeteria` | `cafeteria.id_campus` | Obligatoria |
| `cafeteria` | `establecimiento` | `establecimiento.id_cafeteria` | Obligatoria |
| `campus` | `usuario` | `usuario.id_campus_origen` | Opcional |
| `usuario` | `usuario_rol` | `usuario_rol.id_usuario` | Obligatoria |
| `rol` | `usuario_rol` | `usuario_rol.id_rol` | Obligatoria |
| `usuario` | `usuario_rol` | `usuario_rol.asignado_por` | Opcional; usuario que asignó el rol |
| `usuario` | `usuario_establecimiento` | `usuario_establecimiento.id_usuario` | Obligatoria |
| `establecimiento` | `usuario_establecimiento` | `usuario_establecimiento.id_establecimiento` | Obligatoria |
| `usuario` | `historial_roles` | `historial_roles.id_usuario` | Obligatoria |
| `rol` | `historial_roles` | `historial_roles.id_rol` | Obligatoria |
| `usuario` | `historial_roles` | `historial_roles.realizado_por` | Opcional; usuario que realizó la acción |
| `categoria` | `producto` | `producto.id_categoria` | Obligatoria |
| `establecimiento` | `menu` | `menu.id_establecimiento` | Obligatoria |
| `producto` | `menu` | `menu.id_producto` | Obligatoria |
| `usuario` | `pedido` | `pedido.id_usuario` | Obligatoria |
| `establecimiento` | `pedido` | `pedido.id_establecimiento` | Obligatoria |
| `campus` | `pedido` | `pedido.id_campus` | Obligatoria |
| `pedido` | `detalle_pedido` | `detalle_pedido.id_pedido` | Obligatoria |
| `producto` | `detalle_pedido` | `detalle_pedido.id_producto` | Obligatoria |
| `pedido` | `historial_pedido` | `historial_pedido.id_pedido` | Obligatoria |
| `usuario` | `historial_pedido` | `historial_pedido.cambiado_por` | Opcional |
| `usuario` | `cargo_pendiente` | `cargo_pendiente.id_usuario` | Obligatoria |
| `pedido` | `pago` | `pago.id_pedido` | Opcional; destino alternativo del pago |
| `cargo_pendiente` | `pago` | `pago.id_cargo` | Opcional; destino alternativo del pago |
| `cargo_pendiente` | `movimiento_cargo` | `movimiento_cargo.id_cargo` | Obligatoria |
| `pago` | `movimiento_cargo` | `movimiento_cargo.id_pago` | Opcional |
| `cafeteria` | `faq` | `faq.id_cafeteria` | Opcional; NULL representa una FAQ general |

En las relaciones marcadas como opcionales, la clave foránea admite `NULL`.

En las relaciones obligatorias, cada registro de la tabla relacionada debe referenciar un registro de la tabla principal.

La tabla principal puede tener cero, uno o varios registros relacionados, salvo que existan restricciones adicionales.

### 4.2. Relación uno a uno opcional (1:0..1)

Existe una relación especial entre `pedido` y `cargo_pendiente`.

| Tabla principal | Tabla relacionada | Clave foránea | Cardinalidad |
|---|---|---|---|
| `pedido` | `cargo_pendiente` | `cargo_pendiente.id_pedido` | 1:0..1 |

La columna `cargo_pendiente.id_pedido` está definida como `NOT NULL UNIQUE`.

Por lo tanto:

- Cada cargo pendiente pertenece a un único pedido.
- Un pedido puede no tener cargo pendiente.
- Un pedido puede tener como máximo un cargo pendiente.

Esta relación no debe representarse como 1:N en el diagrama.

### 4.3. Relaciones muchos a muchos (N:M)

Las relaciones N:M se implementan mediante tablas intermedias con claves primarias compuestas.

| Primera entidad | Tabla intermedia | Segunda entidad |
|---|---|---|
| `usuario` | `usuario_rol` | `rol` |
| `usuario` | `usuario_establecimiento` | `establecimiento` |
| `establecimiento` | `menu` | `producto` |
| `pedido` | `detalle_pedido` | `producto` |

**Usuarios y roles**

Un usuario puede tener varios roles y un rol puede asignarse a varios usuarios.

La tabla `usuario_rol` utiliza la clave primaria compuesta (`id_usuario`, `id_rol`).

**Usuarios y establecimientos**

Un usuario puede estar autorizado para administrar varios establecimientos y un establecimiento puede tener varios usuarios administradores.

La tabla `usuario_establecimiento` utiliza la clave primaria compuesta (`id_usuario`, `id_establecimiento`).

El límite de tres administradores por establecimiento todavía no está implementado en el esquema.

**Establecimientos y productos**

Un establecimiento puede ofrecer varios productos y un producto puede ofrecerse en distintos establecimientos.

La tabla `menu` utiliza la clave primaria compuesta (`id_establecimiento`, `id_producto`) y almacena el precio y la disponibilidad correspondientes a cada combinación.

**Pedidos y productos**

Un pedido puede contener distintos productos y un producto puede aparecer en diferentes pedidos.

La tabla `detalle_pedido` utiliza la clave primaria compuesta (`id_pedido`, `id_producto`) y almacena la cantidad y el precio unitario histórico.

En el diagrama físico, las relaciones N:M se representan mediante dos relaciones 1:N conectadas por la tabla intermedia.

### 4.4. Relaciones y restricciones especiales

**Pagos simulados**

La tabla `pago` contiene las claves foráneas `id_pedido` e `id_cargo`.

La restricción `chk_destino_pago` exige que cada pago esté relacionado con un pedido o con un cargo pendiente, pero no con ambos simultáneamente.

Los métodos de pago permitidos son `EFECTIVO` y `TARJETA_SIMULADA`.

**Preguntas frecuentes**

La tabla `faq` puede referenciar una cafetería mediante `id_cafeteria`.

Cuando esta columna contiene `NULL`, la pregunta frecuente se considera general del sistema.

**Campus de origen del usuario**

El esquema SQL actual incluye `usuario.id_campus_origen` como clave foránea opcional hacia `campus`.

Esta columna debe revisarse porque DEC-002 establece que la identidad de los usuarios sea global, sin depender de un campus de origen.

**Campus del pedido**

La tabla `pedido` contiene `id_campus` y `id_establecimiento`.

El campus real del establecimiento puede determinarse mediante:

`pedido → establecimiento → cafeteria → campus`

Se debe garantizar posteriormente que `pedido.id_campus` coincida con el campus real del establecimiento, especialmente antes de implementar la fragmentación por campus.

### 4.5. Consideraciones para el diagrama relacional

El diagrama debe mostrar:

1. Las 18 tablas del esquema.
2. Sus claves primarias (PK).
3. Sus claves foráneas (FK).
4. Las relaciones 1:N.
5. La relación especial 1:0..1 entre `pedido` y `cargo_pendiente`.
6. Las relaciones N:M mediante tablas intermedias.
7. Las claves foráneas opcionales.
8. Las restricciones especiales que afectan la cardinalidad.

El diseño debe coincidir con `database/postgresql/crear_bd.sql`.

No deben añadirse entidades, relaciones o restricciones que todavía no estén implementadas.


### 4.6. Diagrama del modelo relacional

El diagrama del esquema PostgreSQL se encuentra en:

`docs/ingenieria/diagramas/modelo_relacional_cafeterias_uaa.svg`

El diagrama representa las 18 tablas implementadas, sus claves primarias y foráneas, tipos de datos, relaciones 1:N, relaciones N:M mediante tablas intermedias, campos opcionales y restricciones especiales.

Se elaboró a partir de `database/postgresql/crear_bd.sql`, conservando la estructura implementada. No representa todavía la fragmentación física ni la replicación de PostgreSQL.


## 5. Restricciones de integridad

El script incorpora restricciones como:

- `PRIMARY KEY`, para identificar registros.
- `FOREIGN KEY`, para establecer relaciones.
- `NOT NULL`, para campos obligatorios.
- `UNIQUE`, para evitar determinados valores duplicados.
- `CHECK`, para validar estados, métodos de pago, cantidades, precios y montos.
- `chk_usuario_correo`, para validar un formato básico de dirección de correo.

El índice único `idx_usuario_correo` evita registrar correos duplicados sin distinguir entre mayúsculas y minúsculas.

Estas validaciones corresponden al esquema inicial; algunas reglas de negocio requieren funciones, procedimientos o triggers adicionales.

## 6. Índices implementados

Se crearon ocho índices personalizados:

| Índice | Propósito |
|---|---|
| `idx_usuario_correo` | Evitar correos duplicados sin distinguir mayúsculas. |
| `idx_cafeteria_campus` | Facilitar consultas de cafeterías por campus. |
| `idx_establecimiento_cafeteria` | Facilitar consultas de establecimientos por cafetería. |
| `idx_producto_categoria` | Facilitar consultas de productos por categoría. |
| `idx_menu_producto` | Facilitar consultas de establecimientos que ofrecen un producto. |
| `idx_pedido_campus_fecha` | Apoyar consultas de pedidos por campus y fecha. |
| `idx_pedido_usuario_fecha` | Apoyar consultas del historial de pedidos de un usuario. |
| `idx_pedido_establecimiento` | Apoyar consultas de pedidos por establecimiento y estado. |

Estos índices se encuentran definidos en `crear_bd.sql`. Su beneficio de rendimiento debe evaluarse con consultas y planes de ejecución representativos.

## 7. Verificaciones realizadas

En PostgreSQL y pgAdmin se realizaron verificaciones iniciales de:

- Existencia de las 18 tablas.
- Existencia de los ocho índices personalizados.
- Relaciones mediante claves foráneas.
- Existencia de la restricción de formato de correo.
- Rechazo de correo inválido.
- Rechazo de campus duplicado.
- Rechazo de clave foránea inexistente.
- Rechazo de correo duplicado sin distinguir mayúsculas.

Las evidencias están en:

`docs/ingenieria/evidencias_ingenieria/issue_16/`

## 8. Limitaciones y actividades pendientes

El esquema corresponde a la implementación relacional inicial.

Todavía se requiere:

- Revisar y resolver los hallazgos de normalización documentados en normalizacion.md, particularmente las redundancias y dependencias funcionales identificadas.
- Evaluar redundancias y dependencias funcionales.
- Comprobar la reconstrucción del esquema desde una base vacía.
- Completar pruebas de integridad y de índices.
- Implementar las reglas de negocio que requieren funciones o triggers.
- Resolver la consistencia entre el campus de un pedido y el campus real del establecimiento.
- Implementar y verificar la fragmentación y replicación previstas para entregas posteriores.

La existencia de las tablas no demuestra por sí sola que todas las reglas de negocio estén implementadas.

## 9. Conclusión

Se implementó un esquema relacional inicial de 18 tablas en PostgreSQL 18, organizado según las necesidades del sistema de cafeterías UAA.

La separación de entidades permite representar usuarios, establecimientos, productos, pedidos y operaciones simuladas mediante relaciones explícitas.

Las verificaciones iniciales confirman la existencia del esquema y varias de sus restricciones. Sin embargo, todavía deben completarse la justificación de normalización, las pruebas de reconstrucción y las validaciones adicionales antes de considerar terminada la implementación.

## 10. Referencias

- Script principal: `database/postgresql/crear_bd.sql`.
- Script de pruebas: `database/postgresql/pruebas_integridad.sql`.
- Evidencias: `docs/ingenieria/evidencias_ingenieria/issue_16/`.
- Registro de decisiones: `docs/registro_decisiones.md` — DEC-014.
- GitHub Issue #16.