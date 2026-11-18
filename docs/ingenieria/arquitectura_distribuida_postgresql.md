# Arquitectura distribuida PostgreSQL — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 18 de noviembre de 2026  
**Issue:** #38 — DAT-09  
**Motor del esquema implementado:** PostgreSQL 18  
**Estado:** Diseño conceptual revisado; fragmentación, replicación y pruebas distribuidas pendientes.

## 1. Objetivo y alcance

Diseñar y justificar una arquitectura distribuida para la información transaccional y de consulta del sistema Cafeterías UAA, tomando como punto de partida la **Actividad 9, `Definición_BD.pdf`**, elaborada el 22 de octubre de 2026, y contrastándola con el esquema PostgreSQL actualmente implementado.

El diseño describe nodos lógicos, distribución de datos, fragmentación, replicación, acceso mediante la API Python, procesamiento de consultas y postura ante particiones de red mediante CAP. **No demuestra que ya exista un despliegue físico distribuido.** La ejecución de instancias separadas, la configuración de réplicas y las pruebas de fallos corresponden a actividades posteriores.

### 1.1. Fuentes y criterio de revisión

| Fuente | Función en este documento |
|---|---|
| `Definición_BD.pdf` — Actividad 9 | Antecedente de las decisiones originales del equipo: requisitos, consultas C1–C8, fragmentación, nodos N0–N3, replicación y transacciones. |
| `database/postgresql/crear_bd.sql` | Fuente de verdad para las tablas, columnas, claves y restricciones efectivamente definidas en el esquema actual. |
| `docs/ingenieria/modelo_relacional.md` | Documentación y diagrama del modelo de 18 tablas. |
| `docs/registro_decisiones.md` | Acuerdos posteriores, en especial DEC-002, DEC-008, DEC-009 y DEC-014. |
| Issues #25, #28 y #34 | Función, procedimiento y trigger desarrollados para el total de los pedidos. |

**Regla de trazabilidad:** una decisión del PDF se conserva como *planeación original* aunque se proponga modificarla. Las diferencias con el SQL o con acuerdos posteriores se declaran explícitamente. Ningún cambio propuesto en este documento modifica por sí mismo la base de datos.

## 2. Contexto y requisitos

La solución proyectada sigue el flujo **Flutter → API REST Python → PostgreSQL**. Flutter muestra cafeterías, establecimientos, productos y pedidos; la API centraliza autenticación, autorización, reglas de negocio, consultas y rutas de acceso a los datos. PostgreSQL gestiona la información estructurada. MongoDB se contempla por separado para información semiestructurada y análisis, pero no se despliega en DAT-09.

Se consideran tres campus: **Campus Central, Posta Zootécnica y Campus Sur**. En el PDF los nodos N1, N2 y N3 se denominan genéricamente «Campus 1», «Campus 2» y «Campus 3»; la asignación exacta de cada nombre a cada número de nodo debe establecerse antes de una implementación física. **N0 (nodo central de coordinación y datos compartidos) no debe confundirse con el Campus Central.**

### 2.1. Requerimientos originales de `Definición_BD`

| ID | Requerimiento de la planeación |
|---|---|
| RF1 | Consultar negocios, menús, precios, disponibilidad y horarios desde cualquier cafetería. |
| RF2 | Buscar alimentos, ingredientes y alérgenos entre campus. |
| RF3 | Realizar un pedido por negocio, con pago y seguimiento de estado. |
| RF4 | Consultar preguntas frecuentes e historial propio de pedidos. |
| RF5 | Permitir al personal autorizado administrar menú, precios, disponibilidad y pedidos. |
| RF6 | Elaborar reportes consolidados de ventas para la administración. |
| RNF1 | Meta de latencia inferior a un segundo para consultas y pedidos locales. |
| RNF2 | Meta de disponibilidad de al menos 99.5 % en horario operativo y autonomía local ante pérdida de la red entre campus. |
| RNF3 | Consistencia fuerte para pedidos y comprobación de disponibilidad antes de aceptar una compra. |
| RNF4 | Admitir consistencia eventual en determinados catálogos y menús consultados desde otros campus. |
| RNF5 | Poder incorporar un nuevo campus sin rediseñar por completo el esquema. |
| RNF6 | Proteger la seguridad y privacidad de los datos de los usuarios. |

Las metas de latencia, disponibilidad y autonomía son **requisitos previstos en el PDF, no resultados medidos**. Las pruebas de rendimiento y continuidad quedan pendientes.

### 2.2. Situación implementada y diferencias

El esquema actual de PostgreSQL 18 incluye **18 tablas**: `campus`, `cafeteria`, `establecimiento`, `usuario`, `rol`, `usuario_rol`, `usuario_establecimiento`, `historial_roles`, `categoria`, `producto`, `menu`, `pedido`, `detalle_pedido`, `historial_pedido`, `cargo_pendiente`, `pago`, `movimiento_cargo` y `faq`.

También se desarrollaron la función `calcular_total_pedido(UUID)`, el procedimiento `actualizar_total_pedido(UUID)` y el trigger `trg_actualizar_total_pedido`. Las pruebas realizadas corresponden al esquema existente, **no a una configuración repartida entre servidores**.

El modelo actual contempla **pagos en efectivo y tarjeta simulada, sin transacciones bancarias reales**. Esta decisión sustituye la propuesta anterior de una pasarela de cobro real.

## 3. Análisis de consultas y localidad C1–C8

Se recupera el análisis original del equipo para justificar qué conviene consultar localmente y qué requiere acceso global.

| Consulta | Operación | Localidad propuesta en el PDF | Datos y consideración actual |
|---|---|---|---|
| **C1** | Ver menú, precio y disponibilidad de un negocio. | Mayormente local; el PDF estima aproximadamente 80 % en el mismo campus. | `menu`, `producto`, `establecimiento`. La cifra es una **estimación**, no una medición. |
| **C2** | Buscar productos o alérgenos entre negocios de todos los campus. | Global. | `producto`, `menu`, `establecimiento`. La estructura actual debe revisarse para asegurar cobertura de alérgenos. |
| **C3** | Consultar cafeterías, negocios, horarios y ubicación. | Global. | `campus`, `cafeteria`, `establecimiento`. |
| **C4** | Registrar un pedido y validar disponibilidad. | Local al establecimiento. | `pedido`, `detalle_pedido`, `menu`; escritura crítica. |
| **C5** | Consultar seguimiento e historial personal de pedidos. | Campus de origen y otros en el diseño inicial. | `usuario`, `pedido`, `historial_pedido`; la versión revisada **no depende** de que el usuario tenga campus de origen. |
| **C6** | Actualizar precios, disponibilidad o estado de pedidos. | Local al establecimiento. | `menu`, `pedido`, `historial_pedido`; escritura controlada. |
| **C7** | Consultar FAQ. | Global. | `faq`; hay entradas generales y otras ligadas a una cafetería. |
| **C8** | Elaborar reportes consolidados por campus. | Global; analítica de menor frecuencia. | Agregaciones de `pedido`, `detalle_pedido` y `establecimiento`. |

El PDF supone que **C1, C4, C5 y C6 representan aproximadamente el 80 % del tráfico**. Esa proporción debe tratarse como hipótesis para el diseño, no como evidencia de tráfico observado.

## 4. Topología lógica propuesta: N0–N3

Se conserva la topología de la sección 5 de `Definición_BD` como **arquitectura de referencia**.

| Nodo | Función prevista | Tipo de información |
|---|---|---|
| **N0 — Nodo central lógico** | Directorio, coordinación de consultas globales y alojamiento de datos compartidos o réplicas de lectura. | Referencias globales, componentes de catálogo y réplicas de fragmentos locales según la política futura. |
| **N1 — Campus 1** | Primario de las operaciones locales del campus asignado. | Menús, pedidos y detalles de ese campus. |
| **N2 — Campus 2** | Primario de las operaciones locales del campus asignado. | Menús, pedidos y detalles de ese campus. |
| **N3 — Campus 3** | Primario de las operaciones locales del campus asignado. | Menús, pedidos y detalles de ese campus. |

**Esta tabla define responsabilidades lógicas, no cuatro servidores ya instalados.** El PDF propone además un *hot standby* síncrono dentro de cada campus, pero su configuración, capacidad y efectos sobre la disponibilidad no han sido validados.

### 4.1. Acceso desde Flutter y la API Python

1. Flutter envía una solicitud a la API REST Python; no se conecta directamente a PostgreSQL.
2. La API autentica al usuario y verifica los permisos que corresponden a la operación.
3. Para una consulta local obtiene el campus por la relación `establecimiento → cafeteria → campus`.
4. La API localiza el conjunto de datos autorizado para ese campus y ejecuta la consulta o transacción.
5. Para consultas globales, combina resultados o utiliza réplicas, según la frescura requerida.
6. La API informa los errores y **no confirma** una escritura cuando desconoce su resultado.

El *gateway*, la selección automática de nodos, la federación de resultados y la gestión de fallos son **propuestas de implementación**, no funciones ya disponibles en la API.

## 5. Fragmentación de los datos

### 5.1. Propuesta original de `Definición_BD`

| Relación o fragmento | Tipo planteado | Definición o finalidad original |
|---|---|---|
| `campus`, `cafeteria`, `establecimiento`, `categoria`, `faq` | Sin fragmentar; replicación total. | Relativamente pequeños y consultados desde todos los campus. |
| `PRODUCTO_V1` | Vertical. | `id_producto`, `id_categoria`, `nombre`, `descripcion`, `alergenos`. |
| `PRODUCTO_V2` | Vertical. | `id_producto`, `info_nutricional`, `imagen_url`. |
| `USUARIO_k` | Horizontal primaria. | Selección por `id_campus_origen = k`. |
| `ESTAB_k` | Vista lógica horizontal derivada. | Establecimientos de cafeterías pertenecientes al campus `k`. |
| `MENU_k` | Horizontal derivada. | Menús asociados con `ESTAB_k`. |
| `PEDIDO_k` | Horizontal derivada. | Pedidos asociados con `ESTAB_k`. |
| `DETALLE_k` | Horizontal derivada. | Detalles asociados con `PEDIDO_k`. |

La división de `PRODUCTO` se planteó para separar atributos de consulta frecuente de datos pesados o menos utilizados. **No está implementada** en `crear_bd.sql`: antes de adoptarla hay que comprobar qué atributos existen realmente en `producto` y si conviene añadir los faltantes en otro Issue. Igualmente, `USUARIO_k` representa la idea original, no una recomendación automática para el esquema actual.

### 5.2. Revisión para el modelo de 18 tablas

**Identidad global.** DEC-002 establece que una cuenta pueda utilizarse en diferentes campus sin depender de un origen. Por ello, se propone **no fragmentar físicamente `usuario` por `id_campus_origen`**. Existe una discrepancia pendiente: el SQL actual todavía incluye la columna opcional `usuario.id_campus_origen`, mientras que DEC-002 indica que no debería almacenarse. DAT-09 documenta el conflicto; no altera el esquema.

**Datos locales.** Conforme a DEC-008, se mantiene `id_campus`, derivado del establecimiento, como clave lógica de distribución. Las entidades `cafeteria`, `establecimiento`, `menu`, `pedido`, `detalle_pedido`, `historial_pedido`, `cargo_pendiente`, `pago` y `movimiento_cargo` requieren una política de localización coherente con sus relaciones. No todas contienen `id_campus` directamente.

**Datos globales o mixtos.** `campus`, `rol`, `categoria` y ciertas partes de los catálogos son referencia compartida. `usuario_rol`, `historial_roles` y `usuario_establecimiento` requieren cuidado especial por las autorizaciones globales y referencias a negocios locales. `faq` tiene registros globales y registros vinculados con cafeterías. La ubicación de `producto` y sus posibles fragmentos verticales sigue sujeta a revisión.

**Integridad entre nodos.** Una clave foránea que hoy se verifica en una base PostgreSQL no garantiza por sí sola integridad referencial entre bases independientes. Antes de fragmentar, debe diseñarse cómo se mantendrán las referencias global-local y cómo se evitan pedidos que mezclen artículos de distintos establecimientos.

### 5.3. Propiedades que debe cumplir la fragmentación

Se conservan los tres criterios académicos expuestos en el PDF:

- **Completitud:** cada fila de una relación fragmentada debe pertenecer a algún fragmento.
- **Reconstrucción:** la relación original debe poder recuperarse; para fragmentación horizontal, mediante unión de fragmentos, y para vertical, mediante reunión por su identificador.
- **Disyunción:** los fragmentos horizontales exclusivos por campus no deben duplicar filas; en la división vertical, los fragmentos comparten la clave necesaria para reconstrucción.

Estos criterios serán **verificados cuando se implemente** la fragmentación; el presente documento no afirma que ya se comprobaron mediante consultas ejecutadas.

## 6. Asignación y replicación propuestas

El PDF diferencia **P = copia primaria (lectura/escritura)**, **R = réplica de solo lectura** y **— = sin copia**. La siguiente tabla recupera el planteamiento original, pendiente de revisión y despliegue.

| Información | N0 | N1–N3 | Política planeada en el PDF |
|---|---|---|---|
| `campus`, `cafeteria`, `establecimiento`, `categoria`, `faq`, `PRODUCTO_V1` | P | R en los tres campus | Principal en N0; replicación asíncrona, meta original inferior a 1 minuto. |
| `PRODUCTO_V2` | P | — | Consulta bajo demanda y caché con TTL. |
| `USUARIO_k` | R | P en el campus `k` | Primario por origen y copia en N0; **se propone revisar** por DEC-002. |
| `MENU_k` | R | P en el campus `k` | Cambios locales y consulta remota desde N0 con fecha de actualización. |
| `PEDIDO_k`, `DETALLE_k` | R | P en el campus `k` | Envío asíncrono a N0, meta original inferior a 5 segundos; archivo histórico de más de 180 días en N0. |

El PDF también propone un *hot standby* síncrono en cada campus y **dos copias locales más una en N0** para determinados datos operativos. No se han comprobado tiempos de sincronización, capacidad de almacenamiento, RPO, RTO ni promoción de réplicas. Los objetivos «menos de 1 minuto», «menos de 5 segundos» y «180 días» son parámetros de **planeación original**, sujetos a evaluación.

### 6.1. Ajustes recomendados sin implementación inmediata

- Mantener **un solo primario autorizado** para escrituras de cada conjunto transaccional y evitar conflictos de doble primario.
- Revisar el directorio y almacenamiento de identidades globales antes de aplicar `USUARIO_k`.
- Incluir en la futura estrategia de distribución las tablas de historial, cargos, pagos simulados y movimientos, que no estaban detalladas en el esquema reducido del PDF.
- Elegir entre replicación síncrona y asíncrona en función de requisitos verificables; replicar no implica recuperación automática ni consistencia fuerte por defecto.
- Definir cuál es el comportamiento de los servicios locales si N0 está inaccesible, especialmente cuando requieren validar identidad, permisos o datos globales.

## 7. Procesamiento de consultas distribuidas

La sección 6 del PDF propone reducir el tráfico de red mediante localización de fragmentos, proyección y selección tempranas. Se recuperan estas ideas como hipótesis de diseño.

| Consulta | Procesamiento originalmente planteado | Revisión necesaria |
|---|---|---|
| **C1** Menú | Resolver `MENU_k` junto a `PRODUCTO_V1` replicado en el nodo local. | Requiere implementar esa réplica y confirmar qué atributos se incluyen. |
| **C2** Búsqueda global | Filtrar productos localmente y cruzarlos con menús disponibles en N0. | Validar alérgenos y actualización real de réplicas. |
| **C5** Historial | Usar `id_usuario` para buscar pedidos por campus o en la réplica de N0. | No depender de un «campus de origen» obligatorio para localizar a una persona. |
| **C8** Reporte | Calcular `SUM`/`COUNT` con `GROUP BY` en cada campus y combinar resultados en N0. | Distinguir períodos, cortes de actualización, resultados parciales y pagos simulados. |

Las operaciones C3 y C7 podrían servirse desde referencias compartidas y las C4/C6 deben dirigirse a la fuente transaccional autorizada. Las estrategias de semijoin, agregación en dos fases y enrutamiento seguirán siendo propuestas hasta disponer de un prototipo y pruebas.

## 8. Transacciones y consistencia

### 8.1. T1 — Registro de pedido

La planeación del equipo propone una transacción **ACID local** en el nodo responsable del establecimiento. Debe validar la disponibilidad y registrar `pedido` con sus `detalle_pedido` sin dividir una misma compra entre campus.

Esta idea es compatible con la regla de **un pedido por establecimiento**. Si sus datos relacionados se encuentran en el mismo nodo transaccional, no se requeriría 2PC para la operación local. El diseño final deberá asegurar esa ubicación conjunta y el acceso controlado a los productos o catálogos globales.

La función DAT-07, el procedimiento DAT-06 y el trigger DAT-08 se diseñaron para actualizar el total del pedido en la base actual; su operación tras la fragmentación necesita pruebas específicas.

### 8.2. T2 — Pago simulado y cargos pendientes

El PDF original describía una *saga* con cobro en una pasarela real y una compensación si fallaba el pago. **Ese flujo no se conserva como requisito vigente**, ya que la aplicación utiliza únicamente métodos de pago simulados.

En el esquema actual existen `pago`, `cargo_pendiente` y `movimiento_cargo`. Sus cambios deben mantener estados y montos coherentes, evitar registros duplicados y respetar la restricción que permite que un pago se vincule **a un pedido o a un cargo, pero no a ambos simultáneamente**. No deben generarse cargos reales a tarjetas bancarias.

Si una confirmación simulada depende de distintas bases de datos físicas, deberán estudiarse alternativas transaccionales o de coordinación en otro Issue. No se afirma que ya exista una *saga* implementada.

### 8.3. T3 — Operaciones multinodo

El PDF contemplaba **2PC coordinado por N0** para cambios excepcionales entre campus, incluido el traslado de un usuario entre fragmentos `USUARIO_k`.

Como la identidad global evita depender de un campus de origen, el ejemplo de traslado de `USUARIO_i` a `USUARIO_j` **ya no se adopta como operación necesaria**. El uso de 2PC puede investigarse para otras modificaciones realmente distribuidas, pero debe evaluarse su costo, bloqueo ante fallos y compatibilidad con la implementación elegida. **PostgreSQL no ejecuta automáticamente una transacción coordinada entre bases independientes solo porque se declare 2PC en el diseño.**

## 9. Análisis CAP

Ante una **partición de red**, los componentes que no pueden comunicarse deben decidir si responden una operación aun sin verificar la versión autorizada de los datos (**disponibilidad**) o si restringen esas operaciones para mantener la **consistencia** acordada.

CAP no significa que una base de datos sea «CP» o «AP» de manera idéntica para todas sus funciones. Se deben distinguir lecturas, escrituras y requisitos de cada conjunto de datos. El PDF original planteaba operaciones ACID locales, réplicas asíncronas para ciertas lecturas y autonomía de campus. DEC-009 precisa una prioridad: **proteger escrituras críticas si no se puede confirmar la autoridad del primario**.

### 9.1. Política propuesta

| Operación | Política conceptual ante partición | Consecuencia |
|---|---|---|
| Alta de pedidos y cambios de detalles | Escribir únicamente en el primario autorizado y con las validaciones necesarias. | Puede rechazar o aplazar operaciones si el primario no es accesible. |
| Cambios de disponibilidad que afectan compras | Validar en la fuente autorizada antes de confirmar pedidos. | Evita confirmar ventas con una copia remota posiblemente obsoleta. |
| Pagos y cargos simulados | Evitar confirmaciones incompatibles o duplicadas. | Puede suspender temporalmente la confirmación. |
| Roles y permisos | Exigir información de autorización confiable para acciones sensibles. | Ciertas acciones administrativas pueden quedar indisponibles. |
| Catálogos, FAQ e información general | Permitir determinadas lecturas de réplicas desactualizadas, si se indica su carácter informativo. | Mejora disponibilidad de lectura, pero no garantiza la última versión. |
| Reportes globales | Aceptar una respuesta parcial **solo** cuando se identifique como tal y se informe el corte temporal. | No presentar cifras incompletas como totales definitivos. |

### 9.2. Escenarios solicitados en el Issue #38

**Escenario 1 — Pedido en condiciones normales.** La API localiza el establecimiento, valida los datos y registra el pedido en su fuente transaccional autorizada. La confirmación depende de que la transacción termine correctamente.

**Escenario 2 — Pedido durante partición de red.** Si no es posible acceder o verificar el primario legítimo, no se acepta una escritura alternativa en una réplica de solo lectura. Se devuelve un estado de error o indisponibilidad, sin prometer que el pedido fue creado.

**Escenario 3 — Catálogo desde réplica desactualizada.** La consulta informativa puede continuar, señalando la posibilidad de datos no recientes. Precio y disponibilidad se vuelven a validar antes de confirmar la compra.

**Escenario 4 — Actualización transaccional con fallo de comunicación.** No se afirma éxito cuando la confirmación no es conocida; antes de reintentar se verifica si la operación quedó registrada y se contemplan mecanismos de idempotencia.

**Escenario 5 — Consulta global de los tres campus.** N0 o la API reúnen resultados; si falta una fuente se decide entre error completo o respuesta parcial expresamente identificada. Las cifras no se presentan como consolidadas si omiten campus.

**Escenario 6 — Recuperación de la red.** Antes de restablecer escrituras se comprueba quién es el primario autorizado y el estado de sincronización. Se requieren políticas futuras de promoción, prevención de doble primario y reincorporación de nodos.

La posibilidad de que «cada campus opere solo si N0 cae», expresada en el PDF, **depende** de que los servicios y datos necesarios para validar usuarios, permisos y operaciones estén disponibles localmente. Se conserva como objetivo a evaluar, no como propiedad ya garantizada.

## 10. Riesgos, límites y decisiones pendientes

| Tema | Riesgo o diferencia detectada | Acción pendiente |
|---|---|---|
| `usuario.id_campus_origen` | Está en el SQL actual, pero DEC-002 propone identidades sin campus de origen. | Resolver en un Issue de revisión del esquema; DAT-09 no altera SQL. |
| `pedido.id_campus` | Puede no corresponder al campus de su establecimiento si no se valida explícitamente. | Definir verificación de coherencia antes de fragmentar. |
| `PRODUCTO_V1`/`PRODUCTO_V2` | División vertical planeada, pero no implementada; debe contrastarse con atributos disponibles. | Evaluar el beneficio de separar atributos y cómo representar alérgenos e información nutricional. |
| FKs entre nodos | Las restricciones de una base no se extienden automáticamente a bases independientes. | Diseñar estrategia de referencias global-local e integridad. |
| Identidad y permisos globales | La caída de N0 podría afectar autenticación y administración. | Diseñar cachés seguras, réplicas o servicios de autenticación disponibles. |
| Réplicas asíncronas | Puede haber desfase y pérdida de cambios aún no replicados ante ciertos fallos. | Medir retraso; establecer RPO/RTO y políticas de recuperación. |
| Réplicas síncronas | Pueden incrementar latencia o afectar escrituras cuando falla una réplica requerida. | Definir nivel de sincronía y probarlo. |
| Promoción de secundario | Riesgo de doble primario y divergencia. | Evaluar liderazgo, quórum, *fencing* y failover. |
| Objetivos <1 s y ≥99.5 % | No hay mediciones que demuestren cumplimiento. | Probar carga, tiempos y continuidad en un entorno autorizado. |
| Tabla de pagos/cargos | El PDF inicial no describía todas las entidades actuales. | Incluirlas en la posterior fragmentación y validación transaccional. |
| Consultas de 3 campus | Las réplicas pueden representar diferentes instantes. | Especificar corte de datos y manejo de respuestas parciales. |

## 11. Trazabilidad de decisiones del equipo

| Decisión de `Definición_BD` | Estado en DAT-09 | Justificación |
|---|---|---|
| N0 como nodo central y N1–N3 como campus | **Conservar como propuesta** | Mantiene la topología original; falta asignación y despliegue físicos. |
| Datos operativos fragmentados por campus | **Conservar y precisar** | Se alinea con DEC-008 y con `pedido.id_campus`. |
| Fragmentación vertical de `producto` | **Pendiente de evaluación** | No está implementada y hay que revisar atributos y necesidad de consultas. |
| Usuarios fragmentados por campus de origen | **Proponer modificación** | DEC-002 plantea usuarios globales; el SQL mantiene una columna contradictoria. |
| Datos de referencia y catálogos replicados | **Conservar como propuesta** | Útil para lecturas remotas; todavía falta definir réplicas y políticas de actualización. |
| Primario local más *hot standby* síncrono | **Conservar como alternativa** | Requiere evaluación de costos, latencia y recuperación. |
| Pedidos y detalles replicados asíncronamente en N0 | **Conservar como propuesta** | No hay configuración ni mediciones del objetivo de menos de 5 segundos. |
| Pasarela de pago real mediante *saga* | **Sustituir** | El alcance vigente admite solo operaciones de pago simuladas. |
| 2PC para traslado de usuarios entre campus | **Revisar** | El traslado deja de ser necesario con identidad global; 2PC no está implementado. |
| Autonomía local si cae N0 | **Meta condicionada** | Depende de identidad, permisos, catálogo y primarios disponibles localmente. |
| Consistencia fuerte en pedidos y eventual en catálogos remotos | **Conservar y fundamentar** | Compatible con el análisis por operación de DEC-009; requiere pruebas. |

Los cambios propuestos deben discutirse con el equipo antes de considerarlos nuevas decisiones aceptadas. DEC-008 conserva su condición de decisión conceptual y DEC-009 su carácter de propuesta pendiente de pruebas de red.

## 12. Diagrama y evidencias

El diagrama visual de la arquitectura distribuida propuesta se encuentra en:

[Ver diagrama de arquitectura distribuida](diagramas/arquitectura_distribuida_cafeterias_uaa.svg)

El diagrama fue elaborado con apoyo de Claude, tomando como referencia el documento `Definición_BD` y las decisiones actuales del proyecto.

Representa los nodos lógicos N0–N3, la distribución propuesta de los datos, los nodos primarios, las réplicas y los mecanismos de respaldo considerados.

La arquitectura es conceptual. Los nodos, la fragmentación y la replicación todavía no se encuentran implementados físicamente.

### 12.1. Evidencias y limitaciones

El documento técnico y el diagrama SVG constituyen evidencias del diseño conceptual elaborado para el Issue #38 — DAT-09.

Estas evidencias permiten identificar los componentes y las decisiones de arquitectura propuestas, pero no demuestran el funcionamiento de la fragmentación, la replicación ni la recuperación ante fallos.

La implementación y las pruebas de estos mecanismos se realizarán en actividades posteriores.

## 13. Actividades posteriores

- Aprobar la revisión de la arquitectura y actualizar las decisiones correspondientes.
- Resolver discrepancias del esquema, reglas de negocio y datos de productos.
- Implementar y probar la fragmentación horizontal y, si se justifica, la vertical.
- Configurar instancias PostgreSQL, réplicas y política de escritura.
- Implementar el enrutamiento por campus desde Python y la agregación global.
- Verificar seguridad, autorización y relaciones global-local.
- Simular cortes de red, fallas de primario y recuperación.
- Medir retraso de réplica, latencia, disponibilidad, RPO y RTO.

## 14. Conclusión

El diseño original de `Definición_BD` proporciona una base concreta para una arquitectura distribuida: cuatro nodos lógicos N0–N3, operaciones locales fragmentadas por campus, referencias replicadas y procesamiento de consultas globales. DAT-09 recupera esas decisiones y las contrasta con el esquema de 18 tablas y los acuerdos posteriores del equipo.

La revisión conserva la distribución de datos de negocio por campus y la prioridad de consistencia en pedidos, actualizaciones críticas y operaciones de pago simulado. Propone revisar la fragmentación de usuarios, la fragmentación vertical de productos y los mecanismos de coordinación entre nodos para que el diseño se ajuste al sistema actual.

**El resultado de DAT-09 es una propuesta arquitectónica fundamentada, no una demostración experimental de alta disponibilidad, replicación, recuperación ni cumplimiento de métricas.** Dichas propiedades deberán implementarse y verificarse en Issues posteriores.

## 15. Referencias internas

- `Definición_BDx.pdf`, *Actividad 9: Base de datos distribuida para cafeterías universitarias*, 22/10/2026, elaborado por Valeria Bernal Salcedo, Valeria Paola Chávez Flores y Vanessa Carolina Torres Rojas.
- Issue #38 — DAT-09: arquitectura distribuida y justificación CAP.
- Issue #16: modelo relacional PostgreSQL.
- Issue #39 — DAT-10: diagrama visual del modelo relacional.
- Issue #25 — DAT-07: función de total de pedido.
- Issue #28 — DAT-06: procedimiento de actualización de total.
- Issue #34 — DAT-08: trigger de actualización de total.
- `database/postgresql/crear_bd.sql`.
- `docs/ingenieria/modelo_relacional.md`.
- `docs/registro_decisiones.md`: DEC-002, DEC-008, DEC-009 y DEC-014.
