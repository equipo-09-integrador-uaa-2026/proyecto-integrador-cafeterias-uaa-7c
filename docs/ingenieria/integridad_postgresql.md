# Integridad y restricciones de PostgreSQL — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 2026-11-17  
**Issue relacionado:** #16  
**Rúbrica:** DAT-04  
**Motor:** PostgreSQL 18

## 1. Objetivo

Implementar y verificar restricciones de integridad en el modelo relacional del sistema Cafeterías UAA, asegurando que los datos cumplan las condiciones básicas establecidas y que no se acepten determinadas operaciones inválidas.

## 2. Archivos utilizados

| Archivo | Propósito |
|---|---|
| `database/postgresql/crear_bd.sql` | Definición de tablas, claves y restricciones. |
| `database/postgresql/pruebas_integridad.sql` | Pruebas de validación mediante instrucciones SQL. |
| `docs/ingenieria/evidencias_ingenieria/issue_16/` | Capturas de ejecución en pgAdmin. |

## 3. Restricciones implementadas

El esquema utiliza los siguientes mecanismos de integridad:

| Restricción | Función | Ejemplo |
|---|---|---|
| PRIMARY KEY | Identifica registros y evita claves duplicadas. | `campus.id_campus` |
| FOREIGN KEY | Verifica que existan los registros relacionados. | `cafeteria.id_campus` |
| UNIQUE | Evita valores duplicados donde se requiere unicidad. | `rol.nombre` |
| NOT NULL | Impide valores nulos en campos obligatorios. | `usuario.correo` |
| CHECK | Valida condiciones sobre los valores. | `menu.precio >= 0` |
| Índice único | Evita duplicados mediante una expresión. | `idx_usuario_correo` |

Además, el esquema incluye restricciones para controlar estados de pedidos, métodos de pago, cantidades, precios y cargos simulados.

## 4. Pruebas ejecutadas

Se prepararon cuatro pruebas controladas en `pruebas_integridad.sql`.

### 4.1. Correo electrónico inválido

Se intentó insertar un usuario con un correo sin formato válido.

**Resultado documentado:** rechazo mediante `check_violation`.

**Evidencia:** `issue16_prueba_correo_invalido.png`.

### 4.2. Identificador de campus duplicado

Se intentó insertar un campus con el identificador `1`, que ya existe en los datos iniciales.

**Resultado documentado:** rechazo mediante `unique_violation`.

**Evidencia:** `issue16_prueba_campus_duplicado.png`.

### 4.3. Clave foránea inexistente

Se intentó registrar una cafetería asociada al campus ficticio `999`.

**Resultado documentado:** rechazo mediante `foreign_key_violation`.

**Evidencia:** `issue16_prueba_clave_foranea.png`.

### 4.4. Correo electrónico duplicado

Se utilizaron dos direcciones equivalentes, diferenciadas únicamente por mayúsculas y minúsculas.

El índice `idx_usuario_correo`, definido sobre `LOWER(correo)`, impide registrar ambos correos.

**Resultado documentado:** rechazo mediante `unique_violation`.

**Evidencia:** `issue16_prueba_correo_duplicado.png`.

## 5. Mecanismo de ejecución

Las pruebas utilizan bloques anónimos `DO` de PL/pgSQL y manejo de excepciones.

Cada prueba intenta ejecutar una operación inválida y controla la excepción correspondiente.

El manejo de errores permite comprobar el rechazo esperado y evitar que las inserciones de prueba permanezcan guardadas cuando se produce la excepción.

## 6. Resultados

| Prueba | Resultado esperado | Evidencia |
|---|---|---|
| Correo inválido | Rechazo | Captura registrada |
| Campus duplicado | Rechazo | Captura registrada |
| Clave foránea inexistente | Rechazo | Captura registrada |
| Correo duplicado | Rechazo | Captura registrada |

Estas pruebas verifican cuatro casos específicos, pero no equivalen a una validación exhaustiva del esquema.

### 6.1. Verificación de las restricciones registradas

Se ejecutó una consulta al catálogo `pg_constraint` de PostgreSQL 18 para verificar las restricciones definidas en el esquema `public`.

La consulta permitió enumerar **68 restricciones** correspondientes a claves primarias (`PRIMARY KEY`), claves foráneas (`FOREIGN KEY`), restricciones de unicidad (`UNIQUE`) y restricciones de comprobación (`CHECK`).

En las 68 filas mostradas, la columna `convalidated`, presentada como `validada`, indicó el valor `true`.

#### 6.1.1. Resumen de restricciones

Se ejecutó una consulta de agrupación sobre `pg_constraint` para comprobar la cantidad y el estado de validación de las restricciones del esquema `public`.

| Tipo de restricción | Total | Validadas | No validadas |
|---|---:|---:|---:|
| CHECK | 17 | 17 | 0 |
| FOREIGN KEY | 28 | 28 | 0 |
| PRIMARY KEY | 18 | 18 | 0 |
| UNIQUE | 5 | 5 | 0 |
| **Total** | **68** | **68** | **0** |

Los resultados confirman que las 68 restricciones registradas aparecen validadas en PostgreSQL.

#### 6.1.2. Restricciones identificadas

Se identificaron, entre otras, restricciones relacionadas con:

- Identificadores únicos y relaciones entre entidades.
- Validación básica del correo electrónico.
- Precios y cantidades permitidas.
- Estados de pedidos y cargos pendientes.
- Métodos de pago exclusivamente simulados.
- Asociación exclusiva de un pago con un pedido o un cargo pendiente.

#### 6.1.3. Evidencias

Las capturas se encuentran en `docs/ingenieria/evidencias_ingenieria/issue_16/`:

- `issue16_restricciones_esquema_1.png`
- `issue16_restricciones_esquema_2.png`
- `issue16_restricciones_esquema_3.png`
- `issue16_resumen_restricciones.png`

#### 6.1.4. Alcance de la verificación

Los resultados confirman que las restricciones declaradas en el esquema inicial aparecen registradas y validadas en PostgreSQL.

Esta verificación no demuestra por sí sola la correcta aplicación de todas las reglas de negocio. Las validaciones adicionales deberán implementarse y probarse en las actividades correspondientes.

## 7. Limitaciones y pendientes

Aunque existen claves primarias, foráneas y restricciones básicas, algunas reglas de negocio necesitan controles adicionales.

Entre ellas se encuentran:

- Garantizar que el campus registrado en `pedido` corresponda al establecimiento asociado.
- Comprobar que el usuario de `cargo_pendiente` coincida con el usuario del pedido.
- Limitar a tres los administradores asignados a cada establecimiento.
- Garantizar que solamente el administrador general pueda asignar roles administrativos.
- Comprobar la pertenencia de los productos de `detalle_pedido` al menú del establecimiento correspondiente.
- Validar importes y transiciones de estado según las reglas del negocio.

Estas actividades requieren definiciones y pruebas posteriores; no se consideran verificadas por las cuatro pruebas iniciales.

## 8. Conclusión

Se implementaron restricciones de integridad en PostgreSQL y se realizaron cuatro pruebas controladas que documentan el rechazo de operaciones inválidas.

Las pruebas aportan evidencia del funcionamiento de la validación de correo, unicidad y referencias entre tablas.

El esquema todavía requiere controles adicionales para asegurar la integridad completa de las operaciones del sistema.

## 9. Referencias

- `database/postgresql/crear_bd.sql`.
- `database/postgresql/pruebas_integridad.sql`.
- `docs/ingenieria/evidencias_ingenieria/issue_16/`.
- GitHub Issue #16.