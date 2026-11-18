
# Fragmentación horizontal PostgreSQL por campus — DAT-11

**Proyecto:** Sistema multiplataforma de Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 18 de noviembre de 2026  
**Issue:** #44 — DAT-11  
**Estado:** Implementación inicial verificada con datos sintéticos.

## 1. Objetivo

Implementar y verificar una primera fragmentación horizontal de datos PostgreSQL por campus para el sistema Cafeterías UAA, utilizando Docker Compose para ejecutar instancias de bases de datos independientes en una sola computadora.

La implementación tiene como propósito demostrar la separación de pedidos y sus detalles según el campus, validar la integridad de los registros, comprobar las propiedades de completitud, disyunción y reconstrucción, y verificar la persistencia de los datos después de reiniciar los contenedores.

## 2. Antecedentes

La implementación parte de los siguientes recursos:

- `Definición_BD`: planeación original de la arquitectura distribuida.
- `database/postgresql/crear_bd.sql`: esquema PostgreSQL de 18 tablas.
- `docs/ingenieria/modelo_relacional.md`: documentación del modelo relacional.
- `docs/ingenieria/arquitectura_distribuida_postgresql.md`: propuesta de arquitectura distribuida de DAT-09.

En DAT-09 se documentó una arquitectura formada por un nodo central N0 y tres nodos asociados a campus, N1, N2 y N3.

La planeación original contempla la fragmentación horizontal de pedidos por campus y la fragmentación derivada de sus detalles.

DAT-11 implementa una primera demostración de esa distribución mediante instancias PostgreSQL independientes, sin incluir todavía replicación automática, failover ni consultas distribuidas desde la API Python.

## 3. Herramientas utilizadas

| Herramienta | Versión o configuración | Uso |
|---|---|---|
| Docker Engine | 28.1.1 | Ejecución de contenedores |
| Docker Compose | v2.35.1-desktop.1 | Configuración y administración de nodos |
| PostgreSQL | Imagen `postgres:18`; versión observada 18.7 | Motor de base de datos |
| Windows PowerShell | Entorno Windows | Ejecución de comandos y pruebas |
| SQL y PL/pgSQL | PostgreSQL | Creación de tablas, restricciones, funciones y triggers |
| Visual Studio Code | Editor de desarrollo | Organización de scripts y documentación |

Todas las instancias se ejecutan en una sola computadora. Los contenedores son independientes a nivel de base de datos, pero comparten la infraestructura física del equipo.

## 4. Arquitectura implementada

Se configuraron cuatro contenedores PostgreSQL mediante Docker Compose.

| Nodo | Base de datos | Puerto local | Función |
|---|---|---|---|
| N0 | `cafeterias_n0` | 5433 | Nodo central preparado para futuras funciones de coordinación |
| N1 | `cafeterias_n1` | 5434 | Fragmento de pedidos de Campus Central |
| N2 | `cafeterias_n2` | 5435 | Fragmento de pedidos de Posta Zootécnica |
| N3 | `cafeterias_n3` | 5436 | Fragmento de pedidos de Campus Sur |

Los puertos se vincularon a `127.0.0.1`, para permitir el acceso local desde el equipo de desarrollo.

Se utilizaron volúmenes Docker independientes para almacenar los datos de cada instancia.

### 4.1. Función del nodo central N0

N0 se incluyó para conservar la estructura N0–N3 planteada en DAT-09.

En DAT-11 se inicializaron en N0 el catálogo de campus y las tablas de referencia necesarias para la demostración.

No se implementó un coordinador de consultas globales, replicación automática desde los campus ni un mecanismo de enrutamiento desde la API Python.

La reconstrucción global de pedidos se realizó mediante un script PowerShell que consulta individualmente N1, N2 y N3.

### 4.2. Distribución de los campus

| Identificador | Campus | Nodo |
|---|---|---|
| 1 | Campus Central | N1 |
| 2 | Posta Zootécnica | N2 |
| 3 | Campus Sur | N3 |

N0 no representa al Campus Central: es un nodo central lógico separado.

## 5. Diseño de fragmentación

### 5.1. Fragmentación horizontal de `pedido`

Se utilizó el campo `pedido.id_campus` como criterio de fragmentación.

Los fragmentos lógicos se definen como:

- `PEDIDO_1 = σ(id_campus = 1)(PEDIDO)`
- `PEDIDO_2 = σ(id_campus = 2)(PEDIDO)`
- `PEDIDO_3 = σ(id_campus = 3)(PEDIDO)`

Cada fragmento se almacena en una instancia PostgreSQL independiente.

Para impedir que un nodo almacene pedidos de otro campus, se agregó la restricción `chk_pedido_campus_fragmento`.

| Nodo | Restricción |
|---|---|
| N1 | `CHECK (id_campus = 1)` |
| N2 | `CHECK (id_campus = 2)` |
| N3 | `CHECK (id_campus = 3)` |

Se conservaron los campos principales, tipos de datos, claves foráneas y validaciones de la tabla `pedido` del esquema original.

### 5.2. Fragmentación horizontal derivada de `detalle_pedido`

La tabla `detalle_pedido` se distribuye de acuerdo con el fragmento al que pertenece su pedido.

Cada detalle se almacena en el mismo nodo que el registro de `pedido` correspondiente.

La clave foránea `detalle_pedido.id_pedido` permite verificar la existencia de su pedido dentro de la misma instancia.

### 5.3. Validación del campus del establecimiento

Se creó la función PL/pgSQL `validar_campus_pedido()` y el trigger `trg_validar_campus_pedido`.

Antes de insertar un pedido o actualizar su campus o establecimiento, el trigger consulta las tablas `establecimiento` y `cafeteria` para verificar que el campus indicado coincida con el campus real del establecimiento.

Si existe una diferencia, PostgreSQL rechaza la operación.

Este mecanismo complementa la restricción `CHECK` específica de cada fragmento.

La coherencia depende de que las referencias locales sean correctas. No se implementó sincronización automática de catálogos ni protección específica frente a cambios posteriores en el campus de una cafetería.

### 5.4. Tablas de referencia

Se prepararon las siguientes tablas:

- `campus`
- `cafeteria`
- `establecimiento`
- `usuario`
- `categoria`
- `producto`
- `menu`

El catálogo de campus se instaló en los cuatro nodos. Los datos sintéticos necesarios para probar pedidos se insertaron manualmente en N1, N2 y N3.

Esto no representa replicación automática.

El esquema existente incluye `usuario.id_campus_origen`; sin embargo, esta práctica no fragmenta usuarios. La propuesta de identidades globales de DAT-09 continúa pendiente de su implementación definitiva.

## 6. Implementación y archivos

La configuración y los scripts se organizaron en:

`database/postgresql/fragmentacion/`

### 6.1. Configuración de Docker

| Archivo | Propósito |
|---|---|
| `compose.yaml` | Definir cuatro instancias PostgreSQL |
| `.env.example` | Mostrar variables requeridas sin publicar credenciales privadas |
| `.gitignore` | Excluir `.env`, respaldos y archivos locales sensibles |

El archivo `.env` contiene valores de configuración exclusivamente locales y está excluido del control de versiones.

La configuración `compose.yaml` utiliza `${POSTGRES_USER}` y `${POSTGRES_PASSWORD}` en lugar de escribir la contraseña directamente.

### 6.2. Scripts SQL

| Archivo | Función |
|---|---|
| `sql/01_catalogo_campus.sql` | Crear y cargar el catálogo de campus |
| `sql/02_tablas_referencia.sql` | Crear las tablas de referencia necesarias |
| `sql/03_fragmentos_pedidos.sql` | Crear pedidos, detalles, restricciones, trigger e índices |
| `sql/04_datos_referencia_prueba.sql` | Insertar referencias sintéticas |
| `sql/05_pedidos_prueba.sql` | Insertar pedidos y detalles de prueba |

### 6.3. Scripts de verificación

| Archivo | Función |
|---|---|
| `pruebas/01_verificar_fragmentos.sql` | Revisar restricciones, ubicación, totales e integridad |
| `pruebas/02_verificar_reconstruccion.ps1` | Consultar los fragmentos y comprobar reconstrucción, completitud y disyunción |

Los scripts se desarrollaron para un entorno de pruebas controlado. La instalación inicial debe ejecutarse respetando el orden de dependencias.

`03_fragmentos_pedidos.sql` está diseñado para la inicialización inicial de las tablas; no debe asumirse que todas sus instrucciones son repetibles indefinidamente sobre una base ya configurada.

## 7. Procedimiento de ejecución

### 7.1. Preparación del entorno

Desde la carpeta `database/postgresql/fragmentacion/`, se ejecutó:

```powershell
docker compose config --quiet
docker compose up -d
docker compose ps
```

La configuración se validó sin errores y los cuatro nodos alcanzaron el estado `Healthy`.

### 7.2. Comprobación de conexiones

Se ejecutaron consultas con `psql` en los cuatro contenedores para verificar el acceso a:

- `cafeterias_n0`
- `cafeterias_n1`
- `cafeterias_n2`
- `cafeterias_n3`

Inicialmente las cuatro bases no contenían tablas.

### 7.3. Instalación de los scripts

Se ejecutaron los scripts en el siguiente orden:

1. `01_catalogo_campus.sql` en N0, N1, N2 y N3.
2. `02_tablas_referencia.sql` en N0, N1, N2 y N3.
3. `03_fragmentos_pedidos.sql` en N1, N2 y N3, utilizando el valor `campus_id` correspondiente.
4. `04_datos_referencia_prueba.sql` en N1, N2 y N3.
5. `05_pedidos_prueba.sql` en N1, N2 y N3.

Las operaciones se ejecutaron mediante PowerShell y `docker exec`, utilizando `psql` con `ON_ERROR_STOP=1` para detenerse ante errores de SQL.

### 7.4. Corrección de codificación

Durante la carga inicial del catálogo se detectó que la palabra `Zootécnica` se había almacenado con caracteres `??`.

Se comprobó el problema consultando la representación hexadecimal de los valores UTF-8.

Para corregirlo, se utilizó `chr(233)` en PostgreSQL y se actualizó el script de carga del catálogo.

La verificación final confirmó la presencia de la secuencia UTF-8 `c3a9`, correspondiente a la letra `é`, en los cuatro nodos.

## 8. Pruebas de fragmentación

### 8.1. Inserción de pedidos sintéticos

Se insertó un pedido ficticio en cada nodo de campus.

Cada pedido tiene un detalle con dos unidades de un producto sintético, a $45.00 por unidad.

| Nodo | Campus | Pedidos | Importe |
|---|---|---:|---:|
| N1 | Campus Central | 1 | $90.00 |
| N2 | Posta Zootécnica | 1 | $90.00 |
| N3 | Campus Sur | 1 | $90.00 |
| **Total** | **Tres campus** | **3** | **$270.00** |

Los identificadores de los pedidos fueron definidos para las pruebas y no corresponden a operaciones comerciales reales.

### 8.2. Rechazo de un pedido incorrecto

Se intentó insertar en N1 un pedido que indicaba `id_campus = 2`.

La función `validar_campus_pedido()` rechazó la operación porque el establecimiento proporcionado pertenecía al Campus Central.

Después se verificó que N1 conservaba únicamente su pedido válido.

Esta prueba demuestra el rechazo mediante el trigger. La presencia de la restricción `CHECK` se verificó por separado consultando su definición en cada nodo.

### 8.3. Comprobación de restricciones

La consulta de `pg_constraint` confirmó:

- N1: `CHECK (id_campus = 1)`
- N2: `CHECK (id_campus = 2)`
- N3: `CHECK (id_campus = 3)`

Las restricciones están asociadas a las tablas `pedido` de cada instancia.

## 9. Completitud, disyunción y reconstrucción

Se consultaron los tres fragmentos mediante PowerShell, reuniendo los resultados en un conjunto lógico.

Posteriormente, la comprobación se guardó en `pruebas/02_verificar_reconstruccion.ps1`.

| Propiedad verificada | Resultado |
|---|---|
| Completitud del conjunto sintético conocido | True |
| Disyunción entre los fragmentos consultados | True |
| Ubicación de pedidos según campus | True |
| Pedidos reconstruidos | 3 |
| Importe reconstruido | $270.00 |

La ejecución terminó con:

`PRUEBA APROBADA: reconstruccion correcta.`

La completitud se evaluó frente a los tres identificadores sintéticos esperados. No corresponde a una comparación con una tabla maestra real ni a una prueba exhaustiva de pedidos futuros.

La reconstrucción se realizó desde PowerShell y no mediante consultas automáticas ejecutadas por N0.

## 10. Integridad y persistencia

### 10.1. Integridad de detalles

Se verificó que cada pedido tenía un detalle asociado y que el importe calculado a partir de sus detalles coincidía con el total almacenado.

| Nodo | Líneas de detalle | Total del pedido | Total de detalles | Coincide |
|---|---:|---:|---:|---|
| N1 | 1 | $90.00 | $90.00 | Sí |
| N2 | 1 | $90.00 | $90.00 | Sí |
| N3 | 1 | $90.00 | $90.00 | Sí |

Las verificaciones de `01_verificar_fragmentos.sql` obtuvieron, en cada nodo:

- Cero pedidos fuera del fragmento.
- Cero detalles sin pedido.
- Totales de los pedidos y detalles coincidentes.

Estas pruebas no comprueban todavía la ejecución de los componentes de cálculo automático de DAT-06, DAT-07 y DAT-08 en las instancias fragmentadas.

### 10.2. Persistencia después del reinicio

Se ejecutó:

```powershell
docker compose restart
docker compose ps
```

Los cuatro contenedores regresaron al estado `Healthy`.

Posteriormente, se comprobaron nuevamente los pedidos y sus importes en N1, N2 y N3.

| Nodo | Pedidos conservados | Importe |
|---|---:|---:|
| N1 | 1 | $90.00 |
| N2 | 1 | $90.00 |
| N3 | 1 | $90.00 |

Se confirmó la persistencia de los datos mediante los volúmenes Docker después de un reinicio normal.

Esta prueba no demuestra disponibilidad ante la pérdida de una máquina, recuperación automática ni replicación.

## 11. Evidencias del Issue #44

Las capturas están organizadas en:

`docs/ingenieria/evidencias_ingenieria/issue_44/`

| Evidencia | Descripción |
|---|---|
| [Nodos PostgreSQL saludables](evidencias_ingenieria/issue_44/issue_44_nodos_postgresql_healthy.png) | Ejecución de los cuatro contenedores |
| [Tablas de referencia creadas](evidencias_ingenieria/issue_44/issue_44_tablas_referencia_creadas.png) | Estructuras relacionales iniciales |
| [Pedidos fragmentados por campus](evidencias_ingenieria/issue_44/issue_44_pedidos_fragmentados_por_campus.png) | Inserción de los tres pedidos sintéticos |
| [Rechazo de pedido incorrecto](evidencias_ingenieria/issue_44/issue_44_rechazo_pedido_campus_incorrecto.png) | Validación mediante trigger |
| [Restricciones CHECK por nodo](evidencias_ingenieria/issue_44/issue_44_restricciones_check_por_nodo.png) | Restricciones específicas de N1–N3 |
| [Integridad de detalle de pedido](evidencias_ingenieria/issue_44/issue_44_integridad_detalle_pedido.png) | Coincidencia de importes de pedidos y detalles |
| [Nodos saludables tras reinicio](evidencias_ingenieria/issue_44/issue_44_nodos_healthy_tras_reinicio.png) | Estado de los contenedores después del reinicio |
| [Persistencia de pedidos](evidencias_ingenieria/issue_44/issue_44_persistencia_pedidos.png) | Conservación de los registros |
| [Verificación de N1](evidencias_ingenieria/issue_44/issue_44_verificacion_fragmento_n1.png) | Restricción, ubicación e integridad de N1 |
| [Verificación de N2](evidencias_ingenieria/issue_44/issue_44_verificacion_fragmento_n2.png) | Restricción, ubicación e integridad de N2 |
| [Verificación de N3](evidencias_ingenieria/issue_44/issue_44_verificacion_fragmento_n3.png) | Restricción, ubicación e integridad de N3 |
| [Reconstrucción lógica aprobada](evidencias_ingenieria/issue_44/issue_44_reconstruccion_logica_aprobada.png) | Completitud, disyunción y reconstrucción |
| [Configuración Docker validada](evidencias_ingenieria/issue_44/issue_44_configuracion_docker_validada.png) | Validación final de Docker Compose |

Las evidencias corresponden a la ejecución local del entorno de pruebas DAT-11 y no a un despliegue en producción.

## 12. Limitaciones y trabajo pendiente

DAT-11 implementa una primera demostración de fragmentación horizontal con datos sintéticos.

Quedan pendientes:

- Replicación automática entre nodos.
- Sincronización de catálogos y datos compartidos.
- Hot standby y failover.
- Enrutamiento de consultas desde la API Python.
- Consultas globales coordinadas por N0.
- Fragmentación de las demás entidades transaccionales.
- Tratamiento completo de identidades globales.
- Pruebas de concurrencia y rendimiento.
- Pruebas reales de particiones de red.
- Recuperación ante pérdida de servidores o almacenamiento.
- Integración y validación de la función, procedimiento y trigger de total de pedidos en el esquema distribuido.

La implementación utiliza una sola computadora y no demuestra tolerancia a fallos físicos entre equipos independientes.

## 13. Conclusión

Se implementó y verificó una fragmentación horizontal inicial de pedidos por campus mediante PostgreSQL 18 y Docker Compose.

Las instancias N1, N2 y N3 almacenaron pedidos y detalles correspondientes a sus campus. Las pruebas confirmaron las restricciones de fragmentación, el rechazo de una inserción inconsistente, la integridad local, la reconstrucción de los tres pedidos sintéticos sin duplicados y la persistencia después del reinicio.

N0 se conservó como parte de la arquitectura N0–N3, sin implementar todavía sus futuras funciones de coordinación y replicación.

Los resultados proporcionan una base experimental para continuar con la arquitectura distribuida del proyecto, manteniendo diferenciadas las funciones comprobadas de las actividades posteriores.

## 14. Referencias internas

- `database/postgresql/crear_bd.sql`
- `database/postgresql/fragmentacion/compose.yaml`
- `database/postgresql/fragmentacion/sql/`
- `database/postgresql/fragmentacion/pruebas/`
- `docs/ingenieria/modelo_relacional.md`
- `docs/ingenieria/arquitectura_distribuida_postgresql.md`
- `docs/registro_decisiones.md`
- `docs/bitacora_ia.md`
- `Definición_BD` — planeación original del equipo
- Issue #38 — DAT-09
- Issue #39 — DAT-10
- Issue #44 — DAT-11
