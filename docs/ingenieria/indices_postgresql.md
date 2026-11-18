# Índices y optimización de consultas en PostgreSQL — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 2026-11-17  
**Issue relacionado:** #16  
**Rúbrica:** DAT-05  
**Motor:** PostgreSQL 18

## 1. Objetivo

Implementar y documentar índices en PostgreSQL para apoyar las consultas principales del sistema de cafeterías UAA, incluyendo la búsqueda de usuarios, cafeterías, establecimientos, productos y pedidos.

También se busca comprobar la existencia de los índices y analizar las consultas para las que fueron diseñados.

## 2. Archivos utilizados

| Archivo | Propósito |
|---|---|
| `database/postgresql/crear_bd.sql` | Definición de las tablas y los ocho índices personalizados. |
| `docs/ingenieria/indices_postgresql.md` | Documentación técnica de los índices. |
| `docs/ingenieria/evidencias_ingenieria/issue_16/` | Capturas de verificación en PostgreSQL. |

## 3. Concepto de índice

Un índice es una estructura de datos que permite localizar registros de manera más eficiente en determinadas consultas.

PostgreSQL utiliza índices para apoyar operaciones de búsqueda, filtrado, ordenamiento y validación de unicidad.

Los índices se seleccionan según las columnas consultadas y los patrones de acceso a la información.

Sin embargo, su existencia no garantiza que PostgreSQL los utilice siempre. El optimizador decide entre diferentes planes de ejecución de acuerdo con el tamaño de las tablas, las estadísticas y el costo estimado.

Los índices también requieren espacio de almacenamiento y mantenimiento durante las operaciones de inserción, actualización y eliminación.

## 4. Índices implementados

El script `crear_bd.sql` define ocho índices personalizados.

| Índice | Tabla | Columnas | Propósito |
|---|---|---|---|
| `idx_usuario_correo` | `usuario` | `LOWER(correo)` | Evitar correos duplicados sin distinguir mayúsculas y minúsculas. |
| `idx_cafeteria_campus` | `cafeteria` | `id_campus` | Consultar cafeterías de un campus. |
| `idx_establecimiento_cafeteria` | `establecimiento` | `id_cafeteria` | Consultar establecimientos de una cafetería. |
| `idx_producto_categoria` | `producto` | `id_categoria` | Filtrar productos por categoría. |
| `idx_menu_producto` | `menu` | `id_producto` | Consultar establecimientos que ofrecen un producto. |
| `idx_pedido_campus_fecha` | `pedido` | `id_campus, fecha_hora DESC` | Consultar pedidos de un campus ordenados por fecha. |
| `idx_pedido_usuario_fecha` | `pedido` | `id_usuario, fecha_hora DESC` | Consultar el historial de pedidos de un usuario. |
| `idx_pedido_establecimiento` | `pedido` | `id_establecimiento, estado` | Consultar pedidos por establecimiento y estado. |

## 5. Justificación de los índices

### 5.1. Índice único de correo

`idx_usuario_correo` utiliza la expresión `LOWER(correo)` y una restricción de unicidad mediante `CREATE UNIQUE INDEX`.

Su propósito es impedir el registro de dos usuarios con direcciones de correo equivalentes que solo difieran en mayúsculas y minúsculas.

La consulta de búsqueda también puede utilizar `LOWER(correo)` para aprovechar la expresión indexada.

### 5.2. Índices del catálogo

`idx_cafeteria_campus`, `idx_establecimiento_cafeteria` e `idx_producto_categoria` apoyan consultas relacionadas con la navegación del catálogo.

Estos accesos corresponden al flujo principal del sistema:

**Campus → Cafetería → Establecimiento → Productos**

El índice `idx_menu_producto` permite consultar las ofertas asociadas con un producto específico.

### 5.3. Índices de pedidos

Los índices de pedidos se diseñaron considerando consultas frecuentes por campus, usuario y establecimiento.

`idx_pedido_campus_fecha` facilita el acceso a registros filtrados por campus y ordenados por fecha descendente.

`idx_pedido_usuario_fecha` apoya la consulta del historial de pedidos de un usuario.

`idx_pedido_establecimiento` permite filtrar pedidos por establecimiento y estado.

Los índices compuestos consideran el orden de sus columnas, por lo que resultan especialmente pertinentes para consultas que utilizan las columnas iniciales del índice.

## 6. Verificación de existencia

Para comprobar que los índices personalizados están registrados, se utiliza el catálogo `pg_indexes`.

La verificación del esquema inicial registró ocho índices personalizados.

Esta cantidad no incluye otros índices que PostgreSQL crea automáticamente para las claves primarias y restricciones de unicidad.

## 7. Consultas de ejemplo

### 7.1. Cafeterías por campus

```sql
SELECT *
FROM cafeteria
WHERE id_campus = 1;
```

Índice relacionado: `idx_cafeteria_campus`.

### 7.2. Productos por categoría

```sql
SELECT *
FROM producto
WHERE id_categoria = '00000000-0000-0000-0000-000000000001';
```

Índice relacionado: `idx_producto_categoria`.

El UUID de este ejemplo es ilustrativo y no representa necesariamente una categoría existente.

### 7.3. Pedidos por campus y fecha

```sql
SELECT *
FROM pedido
WHERE id_campus = 1
ORDER BY fecha_hora DESC;
```

Índice relacionado: `idx_pedido_campus_fecha`.

### 7.4. Pedidos por establecimiento y estado

```sql
SELECT *
FROM pedido
WHERE id_establecimiento = '00000000-0000-0000-0000-000000000001'
  AND estado = 'PENDIENTE';
```

Índice relacionado: `idx_pedido_establecimiento`.

El identificador del establecimiento es ilustrativo.

## 8. Análisis de planes de ejecución

PostgreSQL ofrece la instrucción `EXPLAIN` para consultar el plan que el optimizador selecciona para una operación SQL.

Mediante `EXPLAIN` es posible observar operaciones como `Seq Scan`, `Index Scan`, `Index Only Scan` o `Bitmap Index Scan`.

Un `Seq Scan` no demuestra que un índice esté mal definido. Puede ser la alternativa de menor costo cuando existen pocos registros.

Para evaluar beneficios de rendimiento se requieren datos representativos, estadísticas actualizadas y comparaciones de planes y tiempos de ejecución.

## 9. Resultados y evidencias

Se verificó la existencia de los ocho índices personalizados definidos en `crear_bd.sql` y se ejecutaron cuatro consultas `EXPLAIN` en PostgreSQL 18 para analizar los planes seleccionados.

| Consulta | Índice identificado | Plan observado |
|---|---|---|
| Cafeterías por campus | `idx_cafeteria_campus` | `Index Scan` |
| Productos por categoría | `idx_producto_categoria` | `Index Scan` |
| Pedidos por campus y fecha | `idx_pedido_campus_fecha` | `Bitmap Index Scan`, `Bitmap Heap Scan` y `Sort` |
| Pedidos por establecimiento y estado | `idx_pedido_establecimiento` | `Index Scan` |

Los resultados permiten comprobar que PostgreSQL seleccionó los índices correspondientes en estas cuatro consultas.

En la consulta de pedidos por campus se utilizó el índice para filtrar registros y posteriormente una operación `Sort` para ordenarlos por fecha descendente.

**Evidencias:**

- `issue16_indices.png`: existencia de los ocho índices personalizados.
- `issue16_explain_cafeterias.png`: plan de cafeterías por campus.
- `issue16_explain_productos.png`: plan de productos por categoría.
- `issue16_explain_pedidos_campus.png`: plan de pedidos por campus y fecha.
- `issue16_explain_pedidos_establecimiento.png`: plan de pedidos por establecimiento y estado.

Todas las capturas se encuentran en:

`docs/ingenieria/evidencias_ingenieria/issue_16/`

**Limitación:** estas pruebas comprueban la selección de índices, pero no miden mejoras de rendimiento. Para evaluar tiempos sería necesario utilizar `EXPLAIN ANALYZE`, datos representativos y comparaciones entre planes.

## 10. Limitaciones

El esquema inicial contiene datos de catálogo limitados y no dispone todavía de un volumen representativo de pedidos.

Por esta razón, la existencia de los índices no permite concluir que exista una mejora de tiempo de ejecución medible.

También será necesario revisar los índices cuando se implementen consultas reales desde el backend Python y la futura distribución de datos.

## 11. Conclusión

Se definieron ocho índices personalizados en PostgreSQL para apoyar consultas del catálogo, historial de pedidos y unicidad de correos electrónicos.

Los índices corresponden a patrones de consulta previstos para el sistema y se encuentran registrados en el esquema.

Su utilización y beneficio deberán comprobarse mediante planes de ejecución y mediciones con datos representativos.

## 12. Referencias

- `database/postgresql/crear_bd.sql`.
- `docs/ingenieria/modelo_relacional.md`.
- `docs/ingenieria/evidencias_ingenieria/issue_16/`.
- GitHub Issue #16.