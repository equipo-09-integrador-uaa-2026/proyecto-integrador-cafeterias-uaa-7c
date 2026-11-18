# Función PostgreSQL para calcular el total de un pedido — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 2026-11-18  
**Issue relacionado:** #25  
**Rúbrica:** DAT-07  
**Motor:** PostgreSQL 18

## 1. Objetivo

Implementar y verificar una función almacenada en PostgreSQL que calcule el importe total de un pedido a partir de las cantidades y precios unitarios registrados en `detalle_pedido`.

La función debe devolver el importe calculado sin modificar los datos almacenados, permitiendo reutilizar este cálculo en procedimientos y triggers posteriores.

## 2. Archivos utilizados

| Archivo | Propósito |
|---|---|
| `database/postgresql/funciones/calcular_total_pedido.sql` | Implementación de la función. |
| `database/postgresql/pruebas_funcion_total_pedido.sql` | Script de pruebas reproducibles. |
| `docs/ingenieria/funciones/funcion_total_pedido.md` | Documentación técnica de la función. |
| `docs/ingenieria/evidencias_ingenieria/issue_25/` | Capturas de ejecución y resultados. |

## 3. Descripción de la función

La función `calcular_total_pedido` recibe el identificador UUID de un pedido y devuelve su importe total calculado.

| Elemento | Descripción |
|---|---|
| Nombre | `calcular_total_pedido` |
| Parámetro | `p_id_pedido` |
| Tipo del parámetro | `UUID` |
| Tipo de retorno | `NUMERIC(10,2)` |
| Lenguaje | `PL/pgSQL` |
| Volatilidad | `STABLE` |
| Modificación de registros | No |

La función consulta las tablas `pedido` y `detalle_pedido`.

La operación realizada es:

**Total = SUM(cantidad × precio_unitario)**

El cálculo utiliza el precio unitario registrado en cada detalle, sin depender del precio actual del producto en el menú.

## 4. Funcionamiento

La función realiza las siguientes operaciones:

1. Recibe el identificador del pedido.
2. Comprueba que el identificador no sea `NULL`.
3. Verifica que el pedido exista en la tabla `pedido`.
4. Consulta los detalles relacionados con el pedido.
5. Multiplica la cantidad por el precio unitario de cada producto.
6. Suma los importes obtenidos.
7. Devuelve `0.00` si el pedido existe, pero no contiene productos.
8. Devuelve el total calculado sin modificar registros.

### 4.1. Validaciones y manejo de errores

| Situación | Comportamiento |
|---|---|
| Identificador `NULL` | Lanza una excepción con código SQLSTATE `22004`. |
| Pedido inexistente | Lanza una excepción con código SQLSTATE `P0002`. |
| Pedido existente sin productos | Devuelve `0.00`. |
| Pedido con productos | Devuelve la suma calculada. |

### 4.2. Ejemplo de cálculo

Para un pedido ficticio con los siguientes productos:

| Cantidad | Precio unitario | Subtotal |
|---:|---:|---:|
| 2 | $15.50 | $31.00 |
| 3 | $8.25 | $24.75 |
| | **Total** | **$55.75** |

El resultado esperado es `55.75`.

## 5. Implementación en PostgreSQL

La función se implementó mediante `CREATE OR REPLACE FUNCTION`, utilizando PL/pgSQL.

El cálculo se realiza mediante `SUM(cantidad * precio_unitario)`, mientras que `COALESCE` permite retornar cero cuando no existen detalles asociados.

La función se declara `STABLE`, ya que consulta datos de la base y no realiza escrituras.

**Archivo de implementación:**

`database/postgresql/funciones/calcular_total_pedido.sql`

## 6. Pruebas ejecutadas

Se preparó el script `pruebas_funcion_total_pedido.sql`, que genera datos ficticios para comprobar distintos comportamientos de la función.

Las pruebas se ejecutaron en PostgreSQL 18 mediante pgAdmin.

### 6.1. Resultados

| Prueba | Resultado esperado | Resultado observado |
|---|---|---|
| Pedido con varios productos | `55.75` | `55.75` — Correcto |
| Pedido existente sin productos | `0.00` | `0.00` — Correcto |
| Pedido inexistente | Rechazar identificador inexistente | Rechazado — Correcto |
| Identificador `NULL` | Rechazar identificador nulo | Rechazado — Correcto |
| Función sin modificaciones | Conservar `pedido.total` y los detalles | Sin cambios según las verificaciones del script |

**Resultado general:** cinco pruebas superadas.

### 6.2. Mecanismo de pruebas

El script utiliza bloques `DO` de PL/pgSQL para generar registros ficticios y realizar las validaciones.

Los casos de error se controlan mediante manejo de excepciones.

La ejecución se encuentra dentro de una transacción que comienza con `BEGIN` y termina con `ROLLBACK`.

Esto permite revertir los datos ficticios creados durante las pruebas, evitando que permanezcan almacenados.

### 6.3. Resultados de ejecución

La ejecución en pgAdmin mostró los siguientes mensajes:

```text
NOTICE: OK PRUEBA 1: total calculado = 55.75
NOTICE: OK PRUEBA 2: pedido sin productos = 0.00
NOTICE: OK PRUEBA 3: pedido inexistente rechazado
NOTICE: OK PRUEBA 4: identificador NULL rechazado
NOTICE: OK PRUEBA 5: pedido.total y detalles sin cambios
NOTICE: DAT-07: TODAS LAS PRUEBAS SUPERADAS
ROLLBACK
```

## 7. Evidencias

Las capturas se encuentran en:

`docs/ingenieria/evidencias_ingenieria/issue_25/`

| Archivo | Evidencia |
|---|---|
| `issue25_creacion_funcion.png` | Ejecución satisfactoria de `CREATE FUNCTION`. |
| `issue25_pruebas_funcion_total.png` | Ejecución de las cinco pruebas y reversión de datos ficticios. |

Las capturas permiten comprobar la creación de la función y los resultados observados durante las pruebas.

El archivo SQL permite reproducir estas verificaciones.

## 8. Limitaciones y actividades posteriores

Esta función solamente realiza el cálculo del importe total.

No actualiza automáticamente la columna `pedido.total`, ni implementa procedimientos almacenados o triggers.

La consistencia entre el total calculado y el total almacenado deberá mantenerse mediante mecanismos adicionales.

La función tampoco valida que los productos de un pedido pertenezcan al menú del establecimiento correspondiente.

Estas actividades se abordarán posteriormente, junto con las reglas de negocio identificadas en el modelo relacional.

## 9. Conclusión

Se implementó y verificó una función PostgreSQL que calcula el total de un pedido utilizando los datos de `detalle_pedido`.

Las cinco pruebas ejecutadas permitieron comprobar el cálculo correcto, el tratamiento de pedidos sin productos, el rechazo de identificadores inválidos y la ausencia de modificaciones observadas en los registros verificados.

La función constituye un componente reutilizable para implementar posteriormente procedimientos almacenados y triggers destinados a mantener la coherencia de los importes del sistema.

## 10. Referencias

- `database/postgresql/funciones/calcular_total_pedido.sql`.
- `database/postgresql/pruebas_funcion_total_pedido.sql`.
- `docs/ingenieria/modelo_relacional.md`.
- `docs/ingenieria/integridad_postgresql.md`.
- `docs/ingenieria/evidencias_ingenieria/issue_25/`.
- GitHub Issue #25.