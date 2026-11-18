# Procedimiento PostgreSQL para actualizar el total de un pedido — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 2026-11-18  
**Issue relacionado:** #28  
**Rúbrica interna propuesta:** DAT-06  
**Motor:** PostgreSQL 18

## 1. Objetivo

Implementar y verificar un procedimiento almacenado en PostgreSQL que actualice el importe total registrado en la columna `pedido.total`, utilizando el resultado de la función `calcular_total_pedido(UUID)` desarrollada en el Issue #25 (DAT-07).

El procedimiento permite guardar en la tabla `pedido` el importe calculado a partir de las cantidades y los precios unitarios de los productos asociados.

## 2. Archivos utilizados

| Archivo | Propósito |
|---|---|
| `database/postgresql/procedimientos/actualizar_total_pedido.sql` | Implementación del procedimiento almacenado. |
| `database/postgresql/pruebas_procedimiento_total_pedido.sql` | Script de pruebas reproducibles. |
| `database/postgresql/funciones/calcular_total_pedido.sql` | Función DAT-07 utilizada por el procedimiento. |
| `docs/ingenieria/procedimientos/procedimiento_total_pedido.md` | Documentación técnica del procedimiento. |
| `docs/ingenieria/evidencias_ingenieria/issue_28/` | Capturas de creación y pruebas. |

## 3. Descripción del procedimiento

El procedimiento `actualizar_total_pedido` recibe el identificador UUID de un pedido, utiliza la función `calcular_total_pedido` para obtener su importe y actualiza el valor almacenado en `pedido.total`.

| Elemento | Descripción |
|---|---|
| Nombre | `actualizar_total_pedido` |
| Parámetro | `p_id_pedido` |
| Tipo de parámetro | `UUID` |
| Lenguaje | `PL/pgSQL` |
| Invocación | `CALL actualizar_total_pedido(UUID)` |
| Tabla modificada | `pedido` |
| Columna modificada | `total` |
| Dependencia | `calcular_total_pedido(UUID)` — DAT-07 |

A diferencia de una función que devuelve un importe, este procedimiento realiza una operación de actualización sobre los registros.

### 3.1. Relación entre DAT-07 y DAT-06

**DAT-07 — Función:** calcula y devuelve el total de un pedido, sin modificar registros.

**DAT-06 — Procedimiento:** invoca esa función y utiliza el resultado para actualizar la columna `pedido.total`.

La operación corresponde a:

**pedido.total = calcular_total_pedido(id_pedido)**

El procedimiento no recalcula directamente los subtotales, sino que reutiliza la función implementada anteriormente.

## 4. Funcionamiento

El procedimiento realiza las siguientes operaciones:

1. Recibe el identificador UUID del pedido.
2. Invoca la función `calcular_total_pedido(p_id_pedido)`.
3. La función comprueba que el identificador no sea `NULL` y que el pedido exista.
4. La función suma los importes de `detalle_pedido`, calculados mediante `cantidad * precio_unitario`.
5. El procedimiento guarda el importe obtenido en la variable `v_total`.
6. Ejecuta una instrucción `UPDATE` sobre la tabla `pedido`, modificando únicamente la columna `total` del pedido correspondiente.

### 4.1. Validaciones y manejo de errores

Las validaciones de identificadores son realizadas por la función DAT-07.

| Situación | Comportamiento |
|---|---|
| Identificador `NULL` | La función lanza una excepción SQLSTATE `22004`. |
| Pedido inexistente | La función lanza una excepción SQLSTATE `P0002`. |
| Pedido existente sin productos | Se actualiza `pedido.total` a `0.00`. |
| Pedido existente con productos | Se actualiza `pedido.total` con la suma calculada. |

El procedimiento no implementa validaciones adicionales ni captura estas excepciones; los errores de la función se propagan a la llamada del procedimiento.

### 4.2. Ejemplo de actualización

Se creó un pedido ficticio con `pedido.total` inicialmente registrado en `999.99`.

Sus productos asociados fueron:

| Cantidad | Precio unitario | Subtotal |
|---:|---:|---:|
| 2 | $15.50 | $31.00 |
| 3 | $8.25 | $24.75 |
| | **Total calculado** | **$55.75** |

Al ejecutar el procedimiento, el campo `pedido.total` se actualizó de `999.99` a `55.75`.

## 5. Implementación en PostgreSQL

El procedimiento se implementó utilizando `CREATE OR REPLACE PROCEDURE` en PL/pgSQL.

El código obtiene el importe mediante la función DAT-07 y posteriormente actualiza la tabla `pedido` utilizando una condición `WHERE id_pedido = p_id_pedido`.

Se utilizó una variable de tipo `NUMERIC(10,2)` para almacenar temporalmente el resultado del cálculo.

**Archivo de implementación:**

`database/postgresql/procedimientos/actualizar_total_pedido.sql`

**Dependencia:**

`database/postgresql/funciones/calcular_total_pedido.sql`

Para ejecutar correctamente el procedimiento, la función DAT-07 debe existir previamente en la misma base de datos.

### 5.1. Ejemplo de invocación

```sql
CALL actualizar_total_pedido('uuid-del-pedido'::UUID);
```

El texto `uuid-del-pedido` representa un valor de ejemplo y debe sustituirse por un UUID válido correspondiente a un pedido existente.

## 6. Pruebas ejecutadas

Se desarrolló el script `pruebas_procedimiento_total_pedido.sql`, que crea registros ficticios y ejecuta verificaciones sobre el comportamiento del procedimiento.

Las pruebas se realizaron en PostgreSQL 18 mediante pgAdmin.

### 6.1. Resultados

| Prueba | Resultado esperado | Resultado observado |
|---|---|---|
| Pedido con varios productos | Actualizar `pedido.total` a `55.75` | `55.75` — Correcto |
| Pedido sin productos | Actualizar `pedido.total` a `0.00` | `0.00` — Correcto |
| Pedido inexistente | Rechazar identificador inexistente | Rechazado — Correcto |
| Identificador `NULL` | Rechazar identificador nulo | Rechazado — Correcto |
| Conservación de otros datos | No modificar otros campos ni detalles del pedido | Sin cambios — Correcto |

**Resultado general:** cinco pruebas superadas.

### 6.2. Mecanismo de pruebas

El script utiliza un bloque `DO` de PL/pgSQL para crear datos ficticios relacionados con campus, cafeterías, establecimientos, usuarios, categorías, productos y pedidos.

Las pruebas incluyen llamadas a `CALL actualizar_total_pedido(...)`.

Para verificar que el procedimiento no modificó otros datos, se compararon representaciones `JSONB` del pedido antes y después de la actualización, excluyendo únicamente la columna `total`.

También se compararon los registros de `detalle_pedido`.

Los identificadores inexistentes y nulos fueron evaluados mediante bloques de manejo de excepciones.

La ejecución comienza con `BEGIN` y termina con `ROLLBACK`, permitiendo revertir las inserciones y actualizaciones realizadas durante las pruebas.

### 6.3. Resultados de ejecución

La ejecución en pgAdmin mostró los siguientes mensajes:

```text
NOTICE: OK PRUEBA 1: pedido.total actualizado a 55.75
NOTICE: OK PRUEBA 2: pedido sin productos actualizado a 0.00
NOTICE: OK PRUEBA 3: pedido inexistente rechazado
NOTICE: OK PRUEBA 4: identificador NULL rechazado
NOTICE: OK PRUEBA 5: otros campos y detalles sin cambios
NOTICE: DAT-06: TODAS LAS PRUEBAS SUPERADAS
ROLLBACK
```

La consulta finalizó satisfactoriamente en 84 milisegundos, según el resultado mostrado en pgAdmin.

## 7. Evidencias

Las capturas de la implementación se encuentran en:

`docs/ingenieria/evidencias_ingenieria/issue_28/`

| Archivo | Evidencia |
|---|---|
| `issue28_creacion_procedimiento.png` | Creación satisfactoria del procedimiento mediante `CREATE PROCEDURE`. |
| `issue28_pruebas_procedimiento_total.png` | Resultados de las cinco pruebas y ejecución de `ROLLBACK`. |

El script SQL permite reproducir las verificaciones realizadas.

## 8. Limitaciones y actividades posteriores

El procedimiento actualiza `pedido.total` únicamente cuando se invoca explícitamente mediante `CALL`.

No se ejecuta automáticamente al insertar, actualizar o eliminar registros de `detalle_pedido`.

La automatización de esta operación mediante triggers se desarrollará en un Issue posterior.

El procedimiento tampoco valida que los productos pertenezcan al menú del establecimiento correspondiente ni implementa reglas adicionales sobre estados de pedidos.

La consistencia del total ante modificaciones simultáneas de un pedido requiere verificaciones adicionales de concurrencia.

Estas limitaciones se consideran actividades posteriores y no forman parte del alcance de DAT-06.

## 9. Conclusión

Se implementó y verificó un procedimiento almacenado en PostgreSQL que permite actualizar el importe total de un pedido mediante la reutilización de la función `calcular_total_pedido(UUID)`.

Las cinco pruebas ejecutadas comprobaron la actualización correcta del importe, el comportamiento ante pedidos sin productos, el rechazo de identificadores inválidos y la conservación de los demás datos verificados.

Esta implementación permite reutilizar la lógica de cálculo y constituye una base para desarrollar posteriormente triggers que automaticen la actualización de los totales del sistema.

## 10. Referencias

- `database/postgresql/procedimientos/actualizar_total_pedido.sql`.
- `database/postgresql/pruebas_procedimiento_total_pedido.sql`.
- `database/postgresql/funciones/calcular_total_pedido.sql`.
- `docs/ingenieria/funciones/funcion_total_pedido.md`.
- `docs/ingenieria/evidencias_ingenieria/issue_28/`.
- GitHub Issues #28 y #25.