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

Se utilizan diferentes tipos de identificadores según la entidad.

- `SMALLINT` para los catálogos iniciales `campus` y `rol`.
- `UUID` para las principales entidades, como usuarios, cafeterías, establecimientos, productos y pedidos.
- Claves primarias compuestas para `usuario_rol`, `usuario_establecimiento`, `menu` y `detalle_pedido`.

Las claves foráneas relacionan las entidades y evitan referencias hacia registros inexistentes.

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