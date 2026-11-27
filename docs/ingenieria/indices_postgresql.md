# Índices y optimización de consultas en PostgreSQL — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA\
**Materia:** Ingeniería de Datos I\
**Responsable:** Vanessa Carolina Torres Rojas\
**Actualización:** 2026-11-27\
**Issues relacionados:** #16 (antecedente), #80 (tercera entrega)\
**Rúbrica:** DAT-05\
**Motor:** PostgreSQL 18

## 1. Objetivo
Documentar los índices personalizados y sus patrones de acceso, sin inferir mejoras de tiempo no medidas.

## 2. Archivos utilizados
`database/postgresql/crear_bd.sql`, `actualizar_esquema.sql`, `evidencias_ingenieria/issue_16/` y `evidencias_ingenieria/issue_80/`.

## 3. Concepto de índice
Los índices apoyan búsqueda, filtrado, ordenamiento y unicidad. El optimizador decide según estadísticas, tamaño y costo; requieren almacenamiento y mantenimiento. Un Seq Scan puede ser adecuado para tablas pequeñas.

## 4. Índices implementados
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

## 5. Justificación de los índices
Los ocho originales conservan su finalidad: unicidad de correo con LOWER, navegación campus/cafetería/establecimiento, productos por categoría, ofertas por producto, pedidos por campus/fecha, usuario/fecha y establecimiento/estado. Los cinco nuevos permiten consultar preguntas por foro y fecha, filtrar el foro general por campus, localizar preguntas por autor, ordenar respuestas por pregunta y localizar respuestas por autor. El orden de columnas compuestas importa.

## 6. Verificación de existencia
La migración registró 13 índices personalizados (prefijo idx_), frente a los ocho del #16. No incluye índices automáticos de PK y UNIQUE. Evidencia `issue80_01_verificacion_esquema_actualizado.png`.

## 7. Consultas de ejemplo
Ejemplos ilustrativos; los UUID deben sustituirse por registros existentes.
```sql
SELECT * FROM cafeteria WHERE id_campus=1;
SELECT * FROM producto WHERE id_categoria='00000000-0000-0000-0000-000000000001';
SELECT * FROM pedido WHERE id_campus=1 ORDER BY fecha_hora DESC;
SELECT * FROM pedido WHERE id_establecimiento='00000000-0000-0000-0000-000000000001' AND estado='PENDIENTE';
SELECT * FROM pregunta WHERE id_foro='00000000-0000-0000-0000-000000000001' ORDER BY fecha_creacion DESC;
SELECT * FROM pregunta WHERE id_foro='00000000-0000-0000-0000-000000000001' AND id_campus=1 ORDER BY fecha_creacion DESC;
SELECT * FROM respuesta WHERE id_pregunta='00000000-0000-0000-0000-000000000001' ORDER BY fecha_creacion;
```

## 8. Análisis de planes de ejecución
EXPLAIN muestra el plan estimado; EXPLAIN ANALYZE ejecuta la consulta y permite analizar tiempos. Se requieren datos representativos y estadísticas actualizadas.

## 9. Resultados y evidencias
### 9.1. Issue #16 (histórico)
| Consulta | Índice | Plan observado |
|---|---|---|
| Cafeterías por campus | idx_cafeteria_campus | Index Scan |
| Productos por categoría | idx_producto_categoria | Index Scan |
| Pedidos por campus y fecha | idx_pedido_campus_fecha | Bitmap Index Scan, Bitmap Heap Scan, Sort |
| Pedidos por establecimiento y estado | idx_pedido_establecimiento | Index Scan |

Capturas: `issue16_indices.png`, `issue16_explain_cafeterias.png`, `issue16_explain_productos.png`, `issue16_explain_pedidos_campus.png`, `issue16_explain_pedidos_establecimiento.png` (carpeta issue_16).

### 9.2. Issue #80
Se confirmó el conteo de 13 índices tras migración; se reconstruyó el esquema sin errores. No se ejecutaron nuevos EXPLAIN para foros ni mediciones de rendimiento.

## 10. Limitaciones
No se dispone de carga representativa ni comparaciones de tiempos. Revisar los planes de consultas reales de FastAPI y nodos distribuidos.

## 11. Conclusión
Se conservan ocho índices originales y se incorporan cinco para foros. Existencia comprobada localmente; beneficio cuantitativo pendiente.

## 12. Referencias
Scripts de sección 2, `modelo_relacional.md`, Issues #16 y #80.
