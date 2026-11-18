# Normalización del modelo relacional — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 2026-11-17  
**Issue relacionado:** #16  
**Rúbrica:** DAT-03  
**Motor:** PostgreSQL 18

## 1. Objetivo

Analizar la normalización del esquema relacional del sistema Cafeterías UAA, compuesto por 18 tablas, identificando sus claves, dependencias funcionales, relaciones y posibles redundancias.

El propósito es justificar la separación de las entidades y detectar condiciones que todavía requieren validaciones adicionales.

## 2. Conceptos de normalización

### Primera forma normal (1FN)

Una tabla cumple 1FN cuando sus columnas contienen valores indivisibles dentro del modelo adoptado y no almacena grupos repetitivos de datos.

### Segunda forma normal (2FN)

Una tabla cumple 2FN cuando satisface 1FN y sus atributos no clave dependen de la clave completa, no solamente de una parte de una clave compuesta.

### Tercera forma normal (3FN)

Una tabla cumple 3FN cuando satisface 2FN y no presenta dependencias transitivas indebidas entre atributos no clave.

La normalización busca reducir redundancias y anomalías de inserción, actualización y eliminación.

## 3. Análisis de las 18 tablas

| Tabla | Clave primaria | Análisis del diseño |
|---|---|---|
| `campus` | `id_campus` | El nombre depende del identificador del campus. |
| `cafeteria` | `id_cafeteria` | El campus se referencia mediante una FK, evitando repetir sus datos descriptivos. |
| `establecimiento` | `id_establecimiento` | Cada establecimiento referencia su cafetería, sin duplicar los datos completos de esta. |
| `usuario` | `id_usuario` | Los atributos de la cuenta dependen del usuario; el campus de origen es una referencia opcional. |
| `rol` | `id_rol` | Mantiene un catálogo independiente de roles. |
| `usuario_rol` | (`id_usuario`, `id_rol`) | Representa asignaciones sin duplicar datos completos del usuario ni del rol. |
| `usuario_establecimiento` | (`id_usuario`, `id_establecimiento`) | Representa la relación entre usuarios y establecimientos administrados. |
| `historial_roles` | `id_historial` | Conserva eventos históricos independientes de la asignación vigente. |
| `categoria` | `id_categoria` | Centraliza los nombres de las categorías. |
| `producto` | `id_producto` | Referencia la categoría sin repetir su descripción. |
| `menu` | (`id_establecimiento`, `id_producto`) | Precio y disponibilidad corresponden a una combinación específica de establecimiento y producto. |
| `pedido` | `id_pedido` | Identifica la operación, el usuario, el establecimiento y sus datos registrados. Requiere revisar la redundancia de `id_campus`. |
| `detalle_pedido` | (`id_pedido`, `id_producto`) | Cantidad y precio unitario corresponden a la línea del pedido; el precio se conserva como dato histórico. |
| `historial_pedido` | `id_historial` | Registra los cambios de estado asociados a un pedido. |
| `cargo_pendiente` | `id_cargo` | Registra el cargo y referencia el pedido; debe comprobarse la coherencia de `id_usuario`. |
| `pago` | `id_pago` | Registra una operación simulada vinculada a un pedido o cargo, con una restricción que impide asignar ambos destinos simultáneamente. |
| `movimiento_cargo` | `id_movimiento` | Registra movimientos asociados a un cargo pendiente. |
| `faq` | `id_faq` | Almacena preguntas y respuestas, con una referencia opcional a la cafetería. |

## 4. Justificación de la primera forma normal

El esquema utiliza tablas separadas para representar relaciones y colecciones de datos.

Por ejemplo, los productos de un pedido no se almacenan en columnas repetidas dentro de `pedido`; se representan mediante registros de `detalle_pedido`.

Del mismo modo, los roles se relacionan con usuarios mediante `usuario_rol`, y los productos ofrecidos por establecimientos mediante `menu`.

Sin embargo, `producto.ingredientes` y `producto.alergenos` se almacenan actualmente como texto. Si contienen listas de varios elementos que deban consultarse individualmente, sería necesario evaluar su separación en entidades relacionadas.

Por lo tanto, el cumplimiento estricto de 1FN para esos atributos depende del tratamiento funcional que se les dará.

## 5. Justificación de la segunda forma normal

Las tablas con claves primarias compuestas son:

- `usuario_rol`
- `usuario_establecimiento`
- `menu`
- `detalle_pedido`

En `menu`, el precio y la disponibilidad se asocian con la combinación de establecimiento y producto. Un mismo producto puede tener condiciones distintas según el establecimiento.

En `detalle_pedido`, la cantidad y el precio unitario corresponden a un producto dentro de un pedido específico.

Las tablas de asignación almacenan información de la relación, como la fecha correspondiente, en lugar de repetir atributos descriptivos de las entidades relacionadas.

Este diseño favorece el cumplimiento de 2FN, sujeto a que las dependencias funcionales reales coincidan con las reglas de negocio establecidas.

## 6. Análisis de la tercera forma normal

La separación entre `campus`, `cafeteria` y `establecimiento` evita almacenar repetidamente el nombre y otros atributos de las entidades superiores.

De manera similar, `producto` referencia `categoria`, mientras que `menu` contiene los atributos que dependen de la oferta específica.

No obstante, se identifican posibles redundancias que requieren revisión.

### 6.1. Campus registrado en pedido

La tabla `pedido` incluye tanto `id_establecimiento` como `id_campus`.

El campus puede determinarse mediante la relación:

`pedido → establecimiento → cafeteria → campus`

Por lo tanto, almacenar ambos identificadores puede introducir redundancia. Se conserva `id_campus` por su utilidad prevista como clave de distribución lógica, pero debe implementarse una validación que garantice que coincida con el campus real del establecimiento.

Esta es una decisión de diseño que requiere justificación, no una prueba de cumplimiento automático de 3FN.

### 6.2. Usuario registrado en cargo pendiente

La tabla `cargo_pendiente` contiene `id_pedido` e `id_usuario`.

El usuario asociado a un pedido ya está registrado en `pedido`. Esto puede producir una inconsistencia si el cargo se registra a nombre de un usuario diferente.

Debe verificarse si se mantiene esa redundancia por razones operativas o si corresponde obtener el usuario mediante la relación con `pedido`.

### 6.3. Total del pedido

La columna `pedido.total` puede derivarse de las cantidades y precios de `detalle_pedido`.

Su almacenamiento permite conservar un importe registrado y facilita consultas, pero requiere mecanismos para mantener la coherencia con los detalles.

### 6.4. Ingredientes y alérgenos

Actualmente son atributos de tipo `TEXT` en `producto`.

Si el sistema requiere filtrar productos por ingredientes o alérgenos individuales, puede ser conveniente modelarlos mediante tablas independientes y relaciones de muchos a muchos.

## 7. Anomalías que se busca evitar

**Inserción:** mediante las FK se impide registrar determinadas relaciones con entidades inexistentes.

**Actualización:** los datos descriptivos del campus o de una categoría se conservan en sus respectivas tablas, evitando modificar numerosas filas relacionadas.

**Eliminación:** las relaciones mediante claves foráneas permiten controlar eliminaciones que podrían dejar referencias inválidas.

Las redundancias identificadas en pedidos y cargos requieren mecanismos adicionales para evitar inconsistencias.

## 8. Resultados del análisis

El esquema presenta una separación relacional que favorece la normalización mediante entidades independientes, claves primarias, claves foráneas y tablas intermedias.

Las estructuras de relaciones muchos a muchos y las dependencias de atributos de `menu` y `detalle_pedido` cuentan con una justificación funcional.

Sin embargo, no se declara un cumplimiento absoluto de tercera forma normal en las 18 tablas. Se identificaron aspectos que deben analizarse y, en su caso, ajustar o justificar formalmente.

## 9. Actividades pendientes

- Definir la representación definitiva de ingredientes y alérgenos según las necesidades de consulta del sistema.
- Justificar y controlar la coherencia de `pedido.id_campus`.
- Revisar la redundancia de `cargo_pendiente.id_usuario`.
- Establecer la validación del total del pedido.
- Documentar los ajustes de diseño que se implementen y comprobar su funcionamiento.

## 10. Conclusión

La normalización del modelo permite separar las entidades principales del sistema y representar sus relaciones mediante claves y tablas intermedias.

El análisis identifica decisiones que favorecen la integridad y la reducción de redundancias, así como aspectos específicos que requieren controles adicionales.

El esquema constituye una base relacional inicial para continuar con las reglas de negocio y la futura distribución de datos. Su cumplimiento definitivo de las formas normales debe validarse considerando las dependencias funcionales y decisiones del equipo.

## 11. Referencias

- `database/postgresql/crear_bd.sql`.
- `docs/ingenieria/modelo_relacional.md`.
- `docs/registro_decisiones.md` — DEC-014.
- Issue #16.