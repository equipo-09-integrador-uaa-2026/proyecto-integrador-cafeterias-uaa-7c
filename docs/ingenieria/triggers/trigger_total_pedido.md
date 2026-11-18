# Trigger PostgreSQL para actualizar automáticamente el total de un pedido — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 2026-11-18  
**Issue relacionado:** #34  
**Rúbrica interna propuesta:** DAT-08  
**Motor:** PostgreSQL 18

## 1. Objetivo

Implementar y verificar un trigger en PostgreSQL que mantenga actualizado automáticamente el campo `pedido.total` cuando se inserten, modifiquen o eliminen productos de la tabla `detalle_pedido`.

El trigger reutiliza el procedimiento almacenado `actualizar_total_pedido(UUID)` desarrollado en DAT-06, que a su vez utiliza la función `calcular_total_pedido(UUID)` implementada en DAT-07.

Este mecanismo permite automatizar el cálculo y almacenamiento del importe de los pedidos, evitando que las operaciones habituales sobre sus detalles requieran una llamada manual al procedimiento.

## 2. Archivos utilizados

| Archivo | Propósito |
|---|---|
| `database/postgresql/triggers/actualizar_total_pedido_trigger.sql` | Implementación de la función de trigger y creación del trigger. |
| `database/postgresql/pruebas_trigger_total_pedido.sql` | Script de nueve pruebas funcionales reproducibles. |
| `database/postgresql/procedimientos/actualizar_total_pedido.sql` | Procedimiento DAT-06 utilizado por el trigger. |
| `database/postgresql/funciones/calcular_total_pedido.sql` | Función DAT-07 que calcula el importe del pedido. |
| `docs/ingenieria/triggers/trigger_total_pedido.md` | Documentación técnica del trigger. |
| `docs/ingenieria/evidencias_ingenieria/issue_34/` | Capturas de creación, verificación y pruebas. |

## 3. Descripción del trigger

El trigger `trg_actualizar_total_pedido` está asociado a la tabla `detalle_pedido` y se ejecuta después de operaciones `INSERT`, `UPDATE` o `DELETE`.

Su función es detectar el pedido afectado e invocar el procedimiento `actualizar_total_pedido(UUID)` para recalcular y almacenar su importe total.

| Elemento | Descripción |
|---|---|
| Nombre del trigger | `trg_actualizar_total_pedido` |
| Tabla asociada | `detalle_pedido` |
| Función ejecutada | `fn_trigger_actualizar_total_pedido()` |
| Lenguaje | PL/pgSQL |
| Momento de ejecución | `AFTER` |
| Eventos | `INSERT`, `UPDATE`, `DELETE` |
| Nivel de ejecución | `FOR EACH ROW` |
| Procedimiento utilizado | `actualizar_total_pedido(UUID)` |
| Campo actualizado | `pedido.total` |

### 3.1. Relación entre DAT-07, DAT-06 y DAT-08

La actualización automática se realiza mediante tres componentes:

**DAT-07 — Función de cálculo**

`calcular_total_pedido(UUID)`

Calcula la suma de los importes registrados en `detalle_pedido`, utilizando las cantidades y los precios unitarios, sin modificar registros.

**DAT-06 — Procedimiento almacenado**

`actualizar_total_pedido(UUID)`

Invoca la función DAT-07 y actualiza el campo `pedido.total` con el importe calculado.

**DAT-08 — Trigger**

`trg_actualizar_total_pedido`

Detecta modificaciones en `detalle_pedido` e invoca automáticamente el procedimiento DAT-06.

De esta manera, la lógica de cálculo se reutiliza y no necesita duplicarse dentro del trigger.

## 4. Funcionamiento

El trigger responde a tres operaciones principales.

### 4.1. INSERT: agregar productos

Cuando se inserta un registro en `detalle_pedido`, el trigger obtiene `NEW.id_pedido` y ejecuta el procedimiento de actualización.

El nuevo producto se incluye en el cálculo del importe total.

### 4.2. UPDATE: modificar productos

Cuando se modifica un registro de `detalle_pedido`, el trigger identifica el pedido afectado.

Si el detalle permanece asociado al mismo pedido, se recalcula su total mediante `NEW.id_pedido`.

Si cambia el identificador `id_pedido`, el trigger actualiza ambos pedidos:

1. El pedido de origen, identificado mediante `OLD.id_pedido`.
2. El pedido de destino, identificado mediante `NEW.id_pedido`.

Esto permite actualizar los dos importes cuando un detalle se traslada entre pedidos.

### 4.3. DELETE: eliminar productos

Cuando se elimina un registro de `detalle_pedido`, el trigger utiliza `OLD.id_pedido` para recalcular el importe del pedido afectado.

Si el pedido ya no contiene productos, la función DAT-07 devuelve `0.00`, y el procedimiento DAT-06 almacena ese valor en `pedido.total`.

### 4.4. Elementos de PostgreSQL utilizados

| Elemento | Función |
|---|---|
| `RETURNS TRIGGER` | Define una función que puede ser utilizada por un trigger. |
| `TG_OP` | Identifica la operación realizada: INSERT, UPDATE o DELETE. |
| `NEW` | Contiene los valores nuevos de la fila. |
| `OLD` | Contiene los valores anteriores de la fila. |
| `AFTER` | Ejecuta el trigger después de la operación sobre la tabla. |
| `FOR EACH ROW` | Ejecuta la función por cada fila afectada. |
| `CALL` | Invoca el procedimiento almacenado DAT-06. |

## 5. Implementación en PostgreSQL

La implementación se realizó en el archivo:

`database/postgresql/triggers/actualizar_total_pedido_trigger.sql`

Este archivo contiene tres operaciones:

1. Creación o reemplazo de la función `fn_trigger_actualizar_total_pedido()`.
2. Eliminación del trigger anterior mediante `DROP TRIGGER IF EXISTS`, en caso de existir.
3. Creación de `trg_actualizar_total_pedido` sobre `detalle_pedido`.

El trigger se define para ejecutarse después de inserciones, modificaciones y eliminaciones.

Su lógica utiliza el identificador correspondiente al evento para invocar el procedimiento `actualizar_total_pedido(UUID)`.

### 5.1. Dependencias

Para utilizar el trigger deben existir previamente, en la misma base de datos:

- El esquema relacional de PostgreSQL.
- La función `calcular_total_pedido(UUID)` de DAT-07.
- El procedimiento `actualizar_total_pedido(UUID)` de DAT-06.

La función DAT-07 y el procedimiento DAT-06 fueron desarrollados y verificados en los Issues #25 y #28, respectivamente.

### 5.2. Creación del trigger

El script se ejecutó en PostgreSQL 18 mediante pgAdmin.

Los mensajes de ejecución confirmaron la creación de la función y del trigger:

```text
CREATE FUNCTION
DROP TRIGGER
CREATE TRIGGER
```

La recreación del trigger permite ejecutar nuevamente el script de implementación sin conservar una definición anterior.

## 6. Verificación del trigger

Para comprobar que el trigger quedó registrado y habilitado en PostgreSQL, se utilizó la siguiente consulta:

```sql
SELECT
    tgname AS nombre_trigger,
    tgrelid::regclass AS tabla,
    tgenabled AS habilitado
FROM pg_trigger
WHERE tgname = 'trg_actualizar_total_pedido'
  AND NOT tgisinternal;
```

### 6.1. Resultado observado

| Nombre del trigger | Tabla | Habilitado |
|---|---|---|
| `trg_actualizar_total_pedido` | `detalle_pedido` | `O` |

El valor `O` indica que el trigger se encuentra habilitado para su ejecución habitual en PostgreSQL.

Esta consulta confirmó que el trigger estaba registrado y habilitado antes de realizar las pruebas funcionales.

## 7. Pruebas ejecutadas

Se desarrolló un script de pruebas reproducibles que genera datos ficticios y realiza operaciones sobre `detalle_pedido`.

**Archivo:**

`database/postgresql/pruebas_trigger_total_pedido.sql`

Las pruebas fueron ejecutadas en PostgreSQL 18 mediante pgAdmin.

### 7.1. Resultados

| Prueba | Operación | Resultado observado |
|---|---|---|
| 1 | INSERT de un producto | Total actualizado a `31.00` |
| 2 | INSERT de otro producto | Total actualizado a `55.75` |
| 3 | UPDATE de cantidad | Total actualizado a `86.75` |
| 4 | UPDATE de precio unitario | Total actualizado a `92.00` |
| 5 | DELETE de un producto | Total actualizado a `30.00` |
| 6 | UPDATE de `id_pedido` | Origen `0.00`, destino `30.00` |
| 7 | UPDATE de cantidad en el segundo pedido | Total actualizado a `20.00` |
| 8 | DELETE del último producto | Total actualizado a `0.00` |
| 9 | Verificación de otros campos del pedido | Sin modificaciones inesperadas |

**Resultado general:** nueve pruebas superadas.

### 7.2. Mecanismo de pruebas

El script utiliza un bloque `DO` de PL/pgSQL para crear registros ficticios de cafeterías, establecimientos, usuarios, categorías, productos y pedidos.

Durante las pruebas se realizan inserciones, actualizaciones y eliminaciones sobre `detalle_pedido`.

Después de cada operación se consulta el valor almacenado en `pedido.total` y se compara con el importe esperado.

La prueba de traslado entre pedidos verifica tanto el total del pedido de origen como el del pedido de destino.

La prueba de conservación de datos utiliza una comparación `JSONB` del pedido, excluyendo la columna `total`, para comprobar que los demás campos no cambiaron.

### 7.3. Resultados de pgAdmin

La ejecución produjo los siguientes mensajes:

```text
NOTICE: OK PRUEBA 1: INSERT = 31.00
NOTICE: OK PRUEBA 2: varios productos = 55.75
NOTICE: OK PRUEBA 3: UPDATE cantidad = 86.75
NOTICE: OK PRUEBA 4: UPDATE precio = 92.00
NOTICE: OK PRUEBA 5: DELETE = 30.00
NOTICE: OK PRUEBA 6: origen = 0.00, destino = 30.00
NOTICE: OK PRUEBA 7: segundo pedido = 20.00
NOTICE: OK PRUEBA 8: pedido vacio = 0.00
NOTICE: OK PRUEBA 9: otros campos sin modificaciones
NOTICE: DAT-08: TODAS LAS PRUEBAS SUPERADAS
ROLLBACK
```

La consulta terminó satisfactoriamente en **67 milisegundos**, según la ejecución mostrada en pgAdmin.

### 7.4. Manejo de datos ficticios

Las pruebas se ejecutaron dentro de una transacción iniciada con `BEGIN` y terminada mediante `ROLLBACK`.

Esto permitió revertir las inserciones, actualizaciones y eliminaciones realizadas durante las pruebas.

El `ROLLBACK` del script de pruebas no elimina el trigger creado previamente.

## 8. Evidencias

Las evidencias están organizadas en:

`docs/ingenieria/evidencias_ingenieria/issue_34/`

| Archivo | Evidencia |
|---|---|
| `issue34_creacion_trigger.png` | Creación satisfactoria del trigger mediante `CREATE TRIGGER`. |
| `issue34_trigger_habilitado.png` | Verificación del trigger registrado y habilitado mediante `pg_trigger`. |
| `issue34_pruebas_trigger_total.png` | Resultados de las nueve pruebas funcionales y ejecución de `ROLLBACK`. |

Las capturas respaldan los resultados observados en pgAdmin, mientras que los scripts SQL permiten reproducir las verificaciones.

## 9. Limitaciones y actividades posteriores

El trigger automatiza el recálculo del total cuando cambian los registros de `detalle_pedido`, pero no implementa todas las reglas de negocio del sistema.

Entre las limitaciones identificadas se encuentran:

- No valida que cada producto pertenezca al menú del establecimiento del pedido.
- No verifica la disponibilidad de productos.
- No controla las transiciones permitidas entre los estados de un pedido.
- No implementa pagos reales ni modifica la lógica de pagos simulados.
- No impide que otros componentes autorizados modifiquen directamente `pedido.total` sin cambiar `detalle_pedido`.
- Las pruebas realizadas no incluyen escenarios de concurrencia entre transacciones.
- El trigger se ejecuta por cada fila afectada, por lo que las operaciones masivas pueden producir varios recálculos y actualizaciones del mismo pedido.

Las verificaciones de concurrencia y rendimiento, así como otras reglas de integridad, quedan pendientes para actividades posteriores.

## 10. Conclusión

Se implementó y verificó un trigger PostgreSQL que permite actualizar automáticamente el importe total de los pedidos cuando se agregan, modifican o eliminan productos de `detalle_pedido`.

Las nueve pruebas ejecutadas en pgAdmin comprobaron que el mecanismo funciona para operaciones INSERT, UPDATE y DELETE, incluyendo el traslado de detalles entre pedidos y el caso en que un pedido queda sin productos.

La implementación reutiliza la función DAT-07 y el procedimiento DAT-06, evitando duplicar la lógica de cálculo y actualización.

Con este desarrollo se cuenta con una función, un procedimiento almacenado y un trigger relacionados con una funcionalidad real del sistema de cafeterías universitarias, dando cumplimiento a esta parte del esquema relacional solicitada para la segunda entrega de Ingeniería de Datos I.

## 11. Referencias

- `database/postgresql/triggers/actualizar_total_pedido_trigger.sql`.
- `database/postgresql/pruebas_trigger_total_pedido.sql`.
- `database/postgresql/procedimientos/actualizar_total_pedido.sql`.
- `database/postgresql/funciones/calcular_total_pedido.sql`.
- `docs/ingenieria/procedimientos/procedimiento_total_pedido.md`.
- `docs/ingenieria/funciones/funcion_total_pedido.md`.
- `docs/ingenieria/evidencias_ingenieria/issue_34/`.
- GitHub Issues #34, #28 y #25.