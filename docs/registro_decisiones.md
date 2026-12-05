# Registro de decisiones de diseño

Cada decisión importante (fragmentación, shard key, postura CAP, distribución
de nodos, controles de seguridad) se justifica con datos del propio sistema.

> **Criterio de estados:** **Aceptada** indica acuerdo confirmado en la primera entrega o comunicado por el equipo. **Propuesta** identifica una decisión técnica del prototipo aún pendiente de aprobación. No se asignan números de Issue/PR hasta crearlos.

## DEC-001: Jerarquía campus, cafetería, establecimiento y producto
- **Fecha:** 2026-11-11
- **Responsable(s):** Valeria Bernal Salcedo; Valeria Paola Chávez Flores; Vanessa Carolina Torres Rojas
- **Estado:** Aceptada (primera entrega)
- **Contexto:** Se requiere mostrar productos por campus y negocio, sin compartir por accidente precios o disponibilidad entre establecimientos.
- **Alternativas consideradas:**
  1. **Catálogo global único de productos:** facilita el registro inicial, pero mezcla precios, ingredientes y permisos de negocios distintos.
  2. **Catálogo por establecimiento:** permite fichas y cambios independientes; exige más relaciones.
- **Decisión tomada:** Utilizar la jerarquía `campus → cafetería → establecimiento → producto`; cada establecimiento es dueño de sus fichas, precios, ingredientes y opciones.
- **Justificación con datos del sistema:** RF-01 y RF-02 del documento de primera entrega; se contempla que varios establecimientos puedan vender alimentos parecidos con precios diferentes.
- **Consecuencias / riesgos:** La API debe filtrar por establecimiento y campus; las FK del esquema relacional deben evitar vínculos cruzados. No publicar datos demo como catálogo oficial.

## DEC-002: Usuarios globales sin campus de origen
- **Fecha:** 2026-11-11
- **Responsable(s):** Valeria Bernal Salcedo; Valeria Paola Chávez Flores; Vanessa Carolina Torres Rojas
- **Estado:** Aceptada (primera entrega)
- **Contexto:** Una misma persona debe poder consultar y pedir en distintos campus sin abrir cuentas adicionales.
- **Alternativas consideradas:**
  1. **Cuentas separadas por campus:** autorización local sencilla, pero duplica usuarios y sesiones.
  2. **Identidad global compartida:** permite una cuenta única, pero requiere validar referencias entre servicios.
- **Decisión tomada:** No almacenar `id_campus_origen` en el usuario. Determinar el campus de cada pedido a partir del establecimiento.
- **Justificación con datos del sistema:** RF-03 y RF-04; se definieron consumidores registrados, visitantes y administradores, con acceso no vinculado al campus de procedencia.
- **Consecuencias / riesgos:** Separar cuentas globales de información local por campus; controlar que cada usuario solo consulte sus pedidos privados.

## DEC-003: Pedido anticipado por un solo establecimiento y pago presencial
- **Fecha:** 2026-11-11
- **Responsable(s):** Valeria Bernal Salcedo; Valeria Paola Chávez Flores; Vanessa Carolina Torres Rojas
- **Estado:** Aceptada (primera entrega)
- **Contexto:** La plataforma requiere encargos para recoger alimentos, pero no procesará cobros electrónicos.
- **Alternativas consideradas:**
  1. **Carrito multinegocio con pasarela de pago:** más amplio comercialmente, pero multiplica integraciones, riesgos y conflictos de entrega.
  2. **Un pedido por establecimiento con pago en mostrador:** simplifica la operación, sin cobro en la aplicación.
- **Decisión tomada:** Cada carrito y pedido contendrá productos de **un único establecimiento**; guardar cantidad, personalizaciones, comentarios y hora estimada de recolección. El pago será **en mostrador**.
- **Justificación con datos del sistema:** RF-05, RF-06 y RF-07 del alcance aprobado; el pedido se liga al campus del establecimiento seleccionado.
- **Consecuencias / riesgos:** La futura API deberá verificar pertenencia de todos los productos y guardar precios históricos. Estados, cancelación y tolerancia de recogida quedan por acordar.

## DEC-004: Disponibilidad manual y foros globales/locales
- **Fecha:** 2026-11-11
- **Responsable(s):** Valeria Bernal Salcedo; Valeria Paola Chávez Flores; Vanessa Carolina Torres Rojas
- **Estado:** Aceptada (primera entrega)
- **Contexto:** Cada negocio administra su oferta y las personas necesitan realizar preguntas generales y específicas.
- **Alternativas consideradas:**
  1. **Inventario automático y foro único:** centraliza operaciones, pero necesita control de insumos no contemplado.
  2. **Disponibilidad manual y foros por ámbito:** se ajusta al alcance; demanda permisos separados.
- **Decisión tomada:** El gestor cambia manualmente la disponibilidad. Habrá foro global del sistema y foro particular por establecimiento.
- **Justificación con datos del sistema:** RF-08, RF-10 y RF-11: la gestión corresponde al negocio autorizado y las respuestas deben respetar el ámbito de cada foro.
- **Consecuencias / riesgos:** No descontar ingredientes automáticamente; validar autorizaciones y revalidar disponibilidad en la confirmación futura de pedidos.

## DEC-005: Flutter multiplataforma con servicios Python
- **Fecha:** 2026-11-11
- **Responsable(s):** Valeria Bernal Salcedo; Valeria Paola Chávez Flores; Vanessa Carolina Torres Rojas
- **Estado:** Aceptada (primera entrega)
- **Contexto:** Se necesitan clientes Android, web y escritorio que compartan reglas y datos.
- **Alternativas consideradas:**
  1. **Tres aplicaciones y servidores independientes:** flexibilidad local, pero duplicación de lógica y mantenimiento.
  2. **Flutter con una API Python común:** unifica los contratos, pero requiere coordinación y pruebas entre equipos.
- **Decisión tomada:** Utilizar Flutter para los clientes y una API REST en Python con respuestas JSON para el catálogo y las operaciones aprobadas.
- **Justificación con datos del sistema:** La primera entrega contempla explícitamente Android, navegador y escritorio con una base Flutter compartida y servicios Python.
- **Consecuencias / riesgos:** Versionar las rutas `/api/v1`, documentar esquemas y respuestas HTTP y coordinar cambios contractuales con Flutter.

## DEC-006: Representación de precios sin números de punto flotante
- **Fecha:** 2026-11-15
- **Responsable(s):** Valeria Bernal Salcedo
- **Estado:** Propuesta (aplicada en el prototipo)
- **Contexto:** Los precios de alimentos deben conservar centavos exactos al pasar entre Python, JSON, Flutter y la base.
- **Alternativas consideradas:**
  1. **Usar `float`:** más directo, pero puede introducir representaciones inexactas.
  2. **Usar `Decimal` en Python y centavos enteros en JSON:** exactitud y contrato claro; exige conversión explícita.
- **Decisión tomada:** Emplear `Decimal` en dominio y representar importes expuestos en JSON mediante `precio_centavos` entero.
- **Justificación con datos del sistema:** El prototipo usa estas convenciones; todavía no hay mediciones de integración PostgreSQL/Flutter para declararlas definitivas.
- **Consecuencias / riesgos:** Alinear con `NUMERIC` de PostgreSQL, validaciones de valores positivos y modelos de Flutter antes de aceptar el contrato definitivo.

## DEC-007: Archivos CSV/JSON, limpieza pandas y eventos sintéticos reproducibles
- **Fecha:** 2026-11-15
- **Responsable(s):** Valeria Bernal Salcedo
- **Estado:** Propuesta (lectura/escritura CSV/JSON, limpieza pandas y generador de eventos sintéticos implementados; pendiente validación final del equipo).
- **Contexto:** La rúbrica requiere lectura/escritura de archivos, limpieza y pruebas sobre grandes volúmenes sin usar información personal real.
- **Alternativas consideradas:**
  1. **Cargar datos de personas y pedidos reales:** más realista, pero innecesario y riesgoso para privacidad.
  2. **Generar registros sintéticos deterministas:** repetible y apto para pruebas, aunque no representa operación real.
- **Decisión tomada:** Usar gestores de contexto `with` para CSV/JSON, pandas para depuración y un generador parametrizable de **100 000 eventos sintéticos**.
- **Justificación con datos del sistema:** En el Issue #5 se implementaron las operaciones JSON/CSV y la limpieza con pandas, utilizando 10 registros sintéticos, de los cuales 4 se conservaron y 6 se descartaron. En el Issue #6 se incorporó un generador configurable por cantidad, semilla y ruta de salida, con pruebas automatizadas que incluyen 100 000 eventos. La configuración de referencia utiliza la semilla 2026 y dos campus ficticios con 50 000 eventos cada uno. Las métricas reales de tiempo, tamaño y verificación se documentan en `docs/python/datos_sinteticos_python.md`.
- **Consecuencias / riesgos:** Etiquetar datos como sintéticos; no equiparar eventos con pedidos ni usar el conteo para afirmar que shards o réplicas funcionan.

## DEC-008: Clave lógica de fragmentación por campus
- **Fecha:** 2026-11-11
- **Responsable(s):** Valeria Bernal Salcedo; Valeria Paola Chávez Flores; Vanessa Carolina Torres Rojas
- **Estado:** Aceptada a nivel conceptual (implementación pendiente)
- **Contexto:** La información de pedidos y catálogo local debe distribuirse de forma coherente con la ubicación del establecimiento.
- **Alternativas consideradas:**
  1. **Fragmentar por usuario:** complica que un mismo usuario opere en varios campus.
  2. **Fragmentar por `id_campus` del establecimiento:** agrupa operaciones locales y permite enrutar pedidos por campus.
- **Decisión tomada:** Utilizar `id_campus` **derivado del establecimiento** como clave de distribución lógica de datos de negocio. Mantener identidad y foro global fuera de dicha fragmentación.
- **Justificación con datos del sistema:** La primera entrega describe explícitamente la distribución por campus; el documento técnico de segunda plantea `id_campus` en PK/FK de tablas locales.
- **Consecuencias / riesgos:** La asignación real campus→grupo A/B, nodos, versión de PostgreSQL, réplica y pruebas de partición deben ser justificadas por Ingeniería de Datos; no presentarlas como validadas.

## DEC-009: Postura CAP provisional: consistencia de escrituras
- **Fecha:** 2026-11-15
- **Responsable(s):** Valeria Bernal Salcedo; Vanessa Carolina Torres Rojas (revisión técnica pendiente)
- **Estado:** Propuesta (sin pruebas de red)
- **Contexto:** Un fallo o partición entre nodos no debe permitir aceptar dos versiones incompatibles de pedidos o disponibilidad.
- **Alternativas consideradas:**
  1. **Permitir escritura en ambos lados:** mayor disponibilidad aparente, pero riesgo de doble primario/conflictos.
  2. **Rechazar escrituras sin primario legítimo:** protege consistencia, reduce disponibilidad temporal.
- **Decisión tomada:** Ante partición, priorizar consistencia en **pedidos y disponibilidad**, bloqueando escrituras cuando no se compruebe el primario; tolerar lecturas de catálogo con marca de actualización.
- **Justificación con datos del sistema:** La propuesta se deriva de los requisitos de integridad de pedidos; no se han presentado resultados medidos de replicación, latencia, RPO, RTO ni failover.
- **Consecuencias / riesgos:** Definir réplica asíncrona/síncrona, quórum, fencing y promoción, y probar fallas en entorno autorizado antes de etiquetar esta postura como aceptada.

## DEC-010: Flujo de trabajo GitHub y trazabilidad de asistencia de IA
- **Fecha:** 2026-11-11
- **Responsable(s):** Valeria Bernal Salcedo; Valeria Paola Chávez Flores; Vanessa Carolina Torres Rojas
- **Estado:** Aceptada (primera entrega)
- **Contexto:** El proyecto académico requiere historial comprobable, revisión cruzada y registro de apoyo de IA.
- **Alternativas consideradas:**
  1. **Cambios directos a `main` sin revisión:** menor fricción, pero sin control de calidad ni segunda revisión.
  2. **Ramas, commits, issues y pull requests revisados:** mayor trazabilidad, requiere documentación y disciplina.
- **Decisión tomada:** Trabajar con ramas `feature/`, `docs/`, `fix/` y `test/`; integrar por PR revisado por **otra integrante**; registrar uso de IA en bitácora y mensaje de commit cuando aplique.
- **Justificación con datos del sistema:** README del repositorio y carta de uso de IA de primera entrega; `docs/bitacora_ia.md` ya contiene entradas del 7 al 15 de noviembre.
- **Consecuencias / riesgos:** No marcar revisión, PR aprobado ni CI verde sin evidencias. Relacionar issues y SHAs reales después de publicarlos.

## DEC-011: Pruebas de Python y controles automáticos en GitHub Actions
- **Fecha:** 2026-11-15
- **Responsable(s):** Valeria Bernal Salcedo
- **Estado:** Propuesta (workflow implementado y comprobado mediante ejecución satisfactoria de GitHub Actions; pendiente aceptación final del equipo).
- **Contexto:** La rúbrica requiere cobertura mínima de 60 %, PEP 8 y revisión de seguridad y dependencias en cada cambio.
- **Alternativas consideradas:**
  1. **Solo pruebas manuales:** poco esfuerzo inicial, resultados no repetibles.
  2. **pytest/pytest-cov, Ruff, Bandit y pip-audit en Actions:** control repetible, con costo de mantenimiento y atención a hallazgos.
- **Decisión tomada:** Configurar CI Python con **pytest y cobertura ≥60 %**, Ruff, Bandit y pip-audit; exigir validación real antes de fusionar.
- **Justificación con datos del sistema:** En el Issue #7 se implementó `.github/workflows/python-ci.yml` para automatizar Ruff, pytest/pytest-cov, Bandit y pip-audit. La primera ejecución aprobó 92 pruebas, alcanzó 98.06 % de cobertura y superó Ruff y Bandit según sus umbrales, pero pip-audit identificó vulnerabilidades en setuptools 79.0.1. Se incorporó una actualización a setuptools>=84.1.0 para remediar el hallazgo.
- **Consecuencias / riesgos:** Ejecutar comandos en laptop y GitHub, documentar logs y corregir alertas. No interpretar la existencia del YAML como éxito de CI.
- **Issue / PR relacionado:** #7; PR aprobado.


## DEC-012: Selección de FastAPI y arquitectura modular Python

- **Fecha:** 2026-11-16
- **Responsable(s):** Valeria Bernal Salcedo
- **Estado:** Propuesta (implementada en prototipo; pendiente de aprobación del equipo)
- **Contexto:** El proyecto necesita servicios Python para Flutter, una API REST documentada, programación orientada a objetos y una arquitectura que permita integrar posteriormente PostgreSQL.
- **Alternativas consideradas:**
  1. **Flask:** framework flexible y sencillo; requiere configurar por separado más componentes para validación de datos y documentación OpenAPI.
  2. **FastAPI:** permite generar documentación OpenAPI, utilizar type hints y organizar rutas mediante APIRouter; implica conocer sus modelos y mecanismos de dependencias.
- **Decisión tomada:** Utilizar FastAPI para el prototipo y separar el backend en domain, repositories, services, routers y dependencies.py.
- **Justificación con datos del sistema:** El prototipo implementa /health, clases POO, un repositorio de productos en memoria y un servicio de catálogo. En la computadora de desarrollo se han ejecutado 18 pruebas satisfactoriamente, según la verificación local de la responsable. La API aún no utiliza PostgreSQL.
- **Consecuencias / riesgos:** Mantener interfaces independientes del almacenamiento, documentar las respuestas JSON, coordinar el contrato con Flutter y comprobar la integración posterior. La elección requiere revisión del equipo.
- **Issue / PR relacionado:** #2; PR pendiente.


## DEC-013: Contrato REST de consulta para integración Python y Flutter

- **Fecha:** 2026-11-16
- **Responsable(s):** Valeria Bernal Salcedo (propuesta); revisión pendiente con la responsable de Flutter.
- **Estado:** Propuesta
- **Contexto:** Flutter necesita consultar campus, cafeterías, establecimientos y productos mediante un contrato JSON estable. Los productos pueden tener identificadores locales repetidos entre establecimientos y campus.
- **Alternativas consideradas:**
  1. **Exponer directamente los objetos internos de Python:** requiere menos conversiones, pero acopla Flutter a la implementación interna y dificulta cambios posteriores.
  2. **Utilizar schemas Pydantic y endpoints REST versionados:** define respuestas verificables y documentadas mediante OpenAPI, aunque requiere mantener los modelos de respuesta.
- **Decisión tomada:** Utilizar endpoints GET bajo `/api/v1`, schemas explícitos y precios en centavos enteros. Para consultar un producto individual, exigir `id_campus`, `id_establecimiento` e `id_producto`.
- **Justificación con datos del sistema:** El prototipo incluye dos campus, dos cafeterías, dos establecimientos y tres productos sintéticos. Existen productos con `id_producto=1` en diferentes campus. Las pruebas del Issue #3 comprueban filtros, respuestas 200, errores 404/422 y generación de OpenAPI.
- **Consecuencias / riesgos:** El contrato deberá acordarse con Flutter. La futura conexión PostgreSQL debe conservar integridad y evitar diferencias entre campus, establecimientos y productos. La versión actual es de consulta y no incluye autenticación ni escrituras.
- **Issue / PR relacionado:** #3; PR pendiente.

## Información que todavía requiere acuerdo del equipo

- Mapa real de campus a grupos/nodos; versión final de PostgreSQL y política de replicación/quórum.
- Estados del pedido, cambios de disponibilidad, confirmación y cancelación.
- Registro, verificación de correo, tokens y retención de información personal.
- Permisos y moderación en foros; orígenes CORS permitidos en producción.
- Evidencia de ejecución de CI, pruebas de fallos de nodos y controles de infraestructura.


## DEC-014: Modelo relacional inicial de PostgreSQL para cafeterías UAA

- **Fecha:** 2026-11-17
- **Responsable(s):** Vanessa Carolina Torres Rojas
- **Estado:** Implementada y verificada inicialmente por la responsable de Ingeniería de Datos I; ajustes de integridad y normalización pendientes.

- **Contexto:** La segunda entrega de Ingeniería de Datos I requiere un esquema relacional normalizado que permita gestionar campus, cafeterías, establecimientos, usuarios, menús, pedidos y operaciones simuladas. También debe servir como base para la futura fragmentación y replicación.

- **Alternativas consideradas:**
  1. **Modelo reducido sin historial ni separación de operaciones:** más sencillo de implementar, pero dificulta la trazabilidad de pedidos, roles y cargos.
  2. **Modelo relacional de 18 tablas:** separa las entidades y sus relaciones, conserva datos históricos y facilita agregar restricciones, aunque requiere validaciones adicionales.

- **Decisión tomada:** Implementar un esquema inicial de 18 tablas en PostgreSQL 18, utilizando claves primarias, claves foráneas, restricciones CHECK e índices. Mantener el campo `activo` únicamente en `establecimiento`. Utilizar UUID para las principales entidades y registrar `id_campus` en `pedido` como referencia para la futura fragmentación horizontal.

- **Justificación con datos del sistema:** El esquema responde a la estructura campus → cafetería → establecimiento y a los requisitos de usuarios, productos, menús, pedidos y pagos exclusivamente simulados. Se implementaron 18 tablas, ocho índices personalizados, tres campus y tres roles iniciales. La reconstrucción del esquema se comprobó en una base independiente mediante PostgreSQL 18 y pgAdmin. También se ejecutaron cuatro pruebas de integridad y cuatro consultas `EXPLAIN` que evidencian la selección de índices.

- **Consecuencias / riesgos:** El modelo relacional inicial se implementó en PostgreSQL 18 y se documentó su análisis de normalización. Se identificaron posibles redundancias en `pedido.id_campus`, `cargo_pendiente.id_usuario` y `pedido.total`, además de aspectos pendientes sobre ingredientes y alérgenos. Se verificó la reconstrucción del esquema, se ejecutaron pruebas iniciales de integridad y se analizaron cuatro consultas mediante `EXPLAIN`. Las reglas de negocio adicionales, los ajustes derivados de la normalización y la distribución física de los datos permanecen pendientes de implementación y validación.

- **Seguimiento técnico — DAT-07 (18/11/2026):** Se implementó y verificó inicialmente la función `calcular_total_pedido(UUID)` para obtener el importe de un pedido a partir de `detalle_pedido`, sin modificar los registros. Se ejecutaron cinco pruebas controladas en PostgreSQL 18, con resultados satisfactorios. Esta función constituye un primer componente para atender la coherencia de importes, pero no garantiza todavía que `pedido.total` se mantenga actualizado automáticamente. La implementación de ese comportamiento se abordará mediante procedimientos y triggers posteriores. Issue #25; commit `d012af9`; PR aceptado.

- **Seguimiento técnico — DAT-06 (18/11/2026):** Se implementó y verificó el procedimiento almacenado `actualizar_total_pedido(UUID)`, que utiliza la función `calcular_total_pedido(UUID)` desarrollada en DAT-07 para actualizar el campo `pedido.total`. Se ejecutaron cinco pruebas satisfactorias en PostgreSQL 18 mediante pgAdmin, comprobando la actualización correcta, el tratamiento de pedidos sin productos, el rechazo de identificadores inválidos y la conservación de los demás campos y detalles. El procedimiento requiere una invocación explícita mediante `CALL`; la actualización automática con triggers y las pruebas de concurrencia quedan pendientes. Issue #28; commit `68ca020`; PR #31 integrado.

- **Seguimiento técnico — DAT-08 (18/11/2026):** Se implementó y verificó el trigger `trg_actualizar_total_pedido` sobre `detalle_pedido` para ejecutar automáticamente el procedimiento `actualizar_total_pedido(UUID)` después de operaciones INSERT, UPDATE y DELETE. El procedimiento reutiliza la función `calcular_total_pedido(UUID)`. Se ejecutaron nueve pruebas satisfactorias en PostgreSQL 18 mediante pgAdmin, incluyendo la actualización del total al insertar, modificar y eliminar productos, el traslado de detalles entre pedidos y el caso de pedidos sin productos. El trigger está habilitado y las pruebas se realizaron con datos ficticios revertidos mediante ROLLBACK. La validación de concurrencia, el rendimiento ante operaciones masivas y otras reglas de negocio quedan pendientes. Issue #34; commit `4e3f9b0`; PR pendiente.

- **Issue / PR relacionado:** Issue #16; documentación en `docs/ingenieria/`; pruebas en `database/postgresql/pruebas_integridad.sql`; evidencias en `docs/ingenieria/evidencias_ingenieria/issue_16/`; commits `a3aeddf`, `ba8071a`, `5463a33` y `a558cbf`; PR #21 integrado.


## DEC-015: Revisión de arquitectura distribuida PostgreSQL N0–N3 y análisis CAP

- **Fecha:** 2026-11-18
- **Responsable de documentación:** Vanessa Carolina Torres Rojas
- **Estado:** Propuesta de diseño documentada; pendiente de validación por el equipo e implementación física.
- **Issue relacionado:** #38 — DAT-09.

### Contexto

En el documento `Definición_BD`, elaborado por el equipo el 22 de octubre de 2026, se propuso una arquitectura distribuida para el sistema Cafeterías UAA.

La planeación original contempla cuatro nodos lógicos: N0 como nodo central y N1, N2 y N3 como nodos correspondientes a los tres campus.

También considera fragmentación horizontal por campus, fragmentación vertical de `PRODUCTO`, replicación de información compartida, réplicas de solo lectura y servidores hot standby para recuperación.

Posteriormente se implementó un modelo relacional inicial de 18 tablas en PostgreSQL 18. Este modelo y algunas decisiones de negocio actuales presentan diferencias respecto a la planeación original.

Por ello, se requiere revisar la arquitectura para conservar las propuestas útiles, identificar las diferencias y establecer qué decisiones permanecen pendientes.

### Alternativas consideradas

1. **Conservar sin cambios la arquitectura de `Definición_BD`:** mantiene la planeación original, pero no contempla todas las modificaciones posteriores del modelo relacional y de las reglas de negocio.
2. **Utilizar una única base PostgreSQL sin distribución:** simplifica el desarrollo, pero no permite evaluar las necesidades de fragmentación, replicación y tolerancia a fallos previstas para Ingeniería de Datos.
3. **Actualizar conceptualmente la arquitectura N0–N3:** conserva el diseño del equipo y lo contrasta con el esquema PostgreSQL actual, distinguiendo elementos implementados de propuestas pendientes.

### Decisión propuesta

Utilizar la arquitectura lógica N0–N3 de `Definición_BD` como base para el diseño distribuido, con las siguientes consideraciones:

- **N0:** nodo central lógico propuesto para información compartida, réplicas y consultas globales.
- **N1, N2 y N3:** nodos lógicos asociados a los tres campus, responsables de las operaciones locales correspondientes.
- **Fragmentación horizontal:** organizar los datos de negocio mediante `id_campus`, derivado del establecimiento, conforme a DEC-008.
- **Fragmentación vertical de `PRODUCTO`:** conservar la propuesta `PRODUCTO_V1` y `PRODUCTO_V2` como alternativa pendiente de evaluación, sin afirmar que está implementada.
- **Identidad de usuarios:** mantener la propuesta de cuentas globales de DEC-002 y revisar la fragmentación `USUARIO_k` planteada originalmente.
- **Replicación:** considerar primarios, réplicas de solo lectura y hot standby, sujetos a configuración y pruebas posteriores.
- **Transacciones:** priorizar la consistencia de pedidos, disponibilidad, cargos y pagos exclusivamente simulados.
- **Análisis CAP:** ante una partición de red, evitar escrituras críticas si no puede comprobarse la autoridad del primario, conforme a DEC-009.
- **Consultas informativas:** permitir, cuando corresponda, lecturas eventualmente consistentes, sin utilizarlas como confirmación de una transacción.

La asignación física de nodos, las tecnologías de distribución, las políticas definitivas de replicación y los mecanismos de recuperación siguen pendientes.

### Justificación con datos del sistema

La propuesta se fundamenta en:

- El análisis de consultas C1–C8 de `Definición_BD`.
- La organización del sistema en Campus Central, Posta Zootécnica y Campus Sur.
- El esquema relacional inicial de 18 tablas definido en `database/postgresql/crear_bd.sql`.
- La relación de los pedidos con su establecimiento y campus.
- Las decisiones DEC-002, DEC-008, DEC-009 y DEC-014.
- Los componentes DAT-07, DAT-06 y DAT-08 para el cálculo y la actualización del total de pedidos.

La distribución busca mantener próximas las operaciones asociadas a cada establecimiento y facilitar consultas globales mediante mecanismos específicos.

Los objetivos de latencia, disponibilidad y sincronización mencionados en `Definición_BD` continúan siendo metas del diseño, no resultados medidos.

### Diferencias respecto a la planeación original

| Tema | Planeación original | Revisión actual |
|---|---|---|
| Usuarios | Fragmentación `USUARIO_k` por campus de origen | Se propone identidad global; pendiente resolver su distribución física y la diferencia con el campo `id_campus_origen` del esquema actual. |
| Productos | Fragmentación vertical `PRODUCTO_V1` y `PRODUCTO_V2` | Se conserva como propuesta; el esquema actual no contiene fragmentos físicos independientes. |
| Pedidos | Fragmentación por campus | Se mantiene como criterio lógico, considerando las tablas transaccionales adicionales del modelo actual. |
| Replicación | Réplicas en N0 y hot standby local | Continúa como propuesta pendiente de configuración, control de primario y pruebas. |
| Pagos | Procesamiento mediante pasarela y patrón saga | Se ajusta al alcance de pagos exclusivamente simulados, sin operaciones bancarias reales. |
| Operaciones multinodo | Coordinación mediante 2PC | Se mantiene como alternativa por evaluar, no como mecanismo implementado. |

### Consecuencias y riesgos

- Es necesario definir cómo se mantendrá la integridad referencial cuando los datos se separen físicamente.
- La API Python deberá incorporar mecanismos de localización y enrutamiento de datos.
- N0 podría convertirse en un punto único de fallo si no se implementa redundancia adecuada.
- Las réplicas asíncronas pueden entregar información desactualizada.
- La promoción de un hot standby no debe considerarse automática sin mecanismos específicos.
- Se requiere evitar la existencia de dos primarios que acepten escrituras incompatibles.
- Las consultas globales deberán distinguir resultados completos de resultados parciales.
- Deben evaluarse los efectos de la distribución sobre las funciones, procedimientos y triggers existentes.
- Los objetivos de rendimiento, disponibilidad y recuperación requieren pruebas posteriores.

### Seguimiento

La documentación técnica de la propuesta se encuentra en:

`docs/ingenieria/arquitectura_distribuida_postgresql.md`

El diagrama visual se encuentra en:

`docs/ingenieria/diagramas/arquitectura_distribuida_cafeterias_uaa.svg`

La revisión corresponde al Issue #38 — DAT-09.

**Implementación física:** pendiente.

**Pruebas de fragmentación, replicación y fallos:** pendientes.

**Commits y Pull Request:** commit `7e6982a`; PR pendiente.


## DEC-016 — Implementación experimental de fragmentación horizontal PostgreSQL por campus mediante Docker Compose

**Fecha:** 18/11/2026
**Estado:** Aplicada en el entorno experimental de DAT-11; pendiente de integración y validación para el sistema completo.
**Responsable:** Vanessa Carolina Torres Rojas
**Materia:** Ingeniería de Datos I
**Entrega:** Segunda
**Issue relacionado:** #44 — DAT-11
**Decisiones relacionadas:** DEC-002, DEC-008, DEC-009, DEC-014 y DEC-015.

### Contexto

En DAT-09 se documentó una arquitectura distribuida PostgreSQL para Cafeterías UAA, basada en los nodos lógicos N0–N3 y en la distribución de datos por campus.

La planeación original `Definición_BD` proponía fragmentar horizontalmente los pedidos y distribuir sus detalles junto con el pedido correspondiente.

Para DAT-11 era necesario implementar una primera demostración verificable de esa fragmentación, considerando que se dispone de una sola computadora de desarrollo y que todavía no se implementan mecanismos de replicación o coordinación automática entre nodos.

### Alternativas consideradas

| Alternativa | Ventajas | Limitaciones |
|---|---|---|
| Utilizar una sola instancia PostgreSQL con particiones internas | Configuración sencilla y relaciones administradas dentro de un único servidor | No representa instancias independientes como las previstas en N0–N3 |
| Utilizar varias instalaciones PostgreSQL directamente en Windows | Permite procesos de base de datos separados | Mayor complejidad de instalación, configuración y mantenimiento local |
| Utilizar instancias PostgreSQL independientes mediante Docker Compose | Permite reproducir varios nodos en un equipo y controlar sus configuraciones y volúmenes | Los contenedores comparten la misma computadora y no ofrecen alta disponibilidad física |

### Decisión adoptada

Implementar una primera fragmentación horizontal experimental mediante cuatro contenedores PostgreSQL 18 administrados con Docker Compose.

La distribución adoptada es:

- **N0:** nodo central preparado para futuras funciones de coordinación.
- **N1:** fragmento de pedidos correspondiente a Campus Central, `id_campus = 1`.
- **N2:** fragmento de pedidos correspondiente a Posta Zootécnica, `id_campus = 2`.
- **N3:** fragmento de pedidos correspondiente a Campus Sur, `id_campus = 3`.

Los pedidos se almacenan en el nodo correspondiente al campus de su establecimiento.

Los detalles de pedido permanecen en la misma instancia que su pedido, mediante fragmentación horizontal derivada.

Se incorporó la restricción `chk_pedido_campus_fragmento` en cada nodo y una validación PL/pgSQL mediante la función `validar_campus_pedido()` y el trigger `trg_validar_campus_pedido`.

Las tablas de referencia necesarias se crearon en las instancias y se cargaron con datos sintéticos para la demostración.

No se configuró replicación automática de esas referencias.

### Justificación

La alternativa con Docker Compose se seleccionó porque permite:

- Representar la arquitectura N0–N3 en una sola computadora.
- Ejecutar bases PostgreSQL independientes.
- Separar físicamente los datos de prueba en instancias diferentes.
- Controlar la distribución por campus mediante restricciones.
- Conservar relaciones locales entre pedidos y detalles.
- Automatizar verificaciones utilizando SQL y PowerShell.
- Mantener los datos mediante volúmenes Docker.
- Facilitar la reproducción de la práctica por otros integrantes.

La decisión mantiene la coherencia con la propuesta de distribución por campus de DEC-008 y con la arquitectura conceptual revisada en DEC-015.

### Implementación realizada

Se configuraron cuatro servicios PostgreSQL con los puertos locales 5433, 5434, 5435 y 5436.

Se prepararon los scripts:

- `01_catalogo_campus.sql`
- `02_tablas_referencia.sql`
- `03_fragmentos_pedidos.sql`
- `04_datos_referencia_prueba.sql`
- `05_pedidos_prueba.sql`

También se crearon:

- `01_verificar_fragmentos.sql`
- `02_verificar_reconstruccion.ps1`

Se utilizaron exclusivamente registros ficticios para los usuarios, cafeterías, establecimientos, productos, pedidos y detalles empleados en las pruebas.

La reconstrucción global se realizó mediante PowerShell; N0 no ejecuta todavía consultas distribuidas automáticas.

### Verificaciones y resultados

| Verificación | Resultado observado |
|---|---|
| Cuatro instancias PostgreSQL accesibles | Correcto |
| Cuatro contenedores con estado `Healthy` | Correcto |
| Restricción de campus por nodo | N1 = 1, N2 = 2, N3 = 3 |
| Pedidos sintéticos insertados | 3 |
| Importe total reconstruido | $270.00 |
| Pedidos fuera de su fragmento | 0 |
| Detalles huérfanos | 0 |
| Coincidencia entre total de pedido y detalles | Correcta en los tres nodos |
| Completitud del conjunto de prueba | True |
| Disyunción entre fragmentos | True |
| Ubicación correcta por campus | True |
| Rechazo de pedido con campus inconsistente | Correcto, mediante trigger |
| Persistencia después de reiniciar contenedores | Correcta |
| Validación de Docker Compose | Sin errores |

Los resultados corresponden únicamente al entorno experimental y al conjunto de datos sintéticos definido para DAT-11.

### Seguridad y configuración

Los puertos de PostgreSQL se vincularon a `127.0.0.1`.

La configuración `compose.yaml` utiliza variables de entorno en lugar de contraseñas escritas directamente.

El archivo `.env` se conserva localmente y se excluye del control de versiones. Se utiliza `.env.example` como referencia de configuración sin credenciales privadas.

Los volúmenes de PostgreSQL no se incluyen en Git.

### Consecuencias y riesgos

- La aplicación Python todavía no dirige automáticamente cada pedido hacia su nodo correspondiente.
- N0 no realiza consultas distribuidas ni replicación automática.
- Las claves foráneas validan relaciones dentro de cada instancia, pero no entre instancias independientes.
- Los catálogos locales deben mantenerse coherentes; actualmente su carga es manual.
- La fragmentación de pedidos no resuelve por sí sola la ubicación de cargos, pagos simulados, historiales y demás tablas transaccionales.
- Los identificadores de pedidos deben permanecer globalmente únicos para permitir una reconstrucción correcta.
- Las pruebas de completitud utilizan un conjunto sintético conocido y no sustituyen pruebas de operación real.
- Los contenedores dependen del mismo equipo físico.
- Es necesario revisar cómo se integrarán los componentes existentes para calcular y actualizar el total de los pedidos.
- Se requieren pruebas posteriores de carga, concurrencia, fallos y recuperación.

### Seguimiento

La documentación técnica se encuentra en:

`docs/ingenieria/fragmentacion_horizontal_postgresql.md`

Los scripts y la configuración se encuentran en:

`database/postgresql/fragmentacion/`

Las evidencias se encuentran en:

`docs/ingenieria/evidencias_ingenieria/issue_44/`

**Fragmentación inicial de pedidos y detalles:** implementada y verificada con datos sintéticos.

**Replicación, coordinación automática, failover y recuperación distribuida:** pendientes.

**Issue relacionado:** #44 — DAT-11.

**Commit relacionado:** `f70e0fb`.

**Pull Request:** pendiente.

## DEC-017 — Replicación física asíncrona PostgreSQL mediante Docker

**Fecha:** 18/11/2026
**Estado:** Aplicada y verificada en el entorno experimental de DAT-12; pendiente de integración con el sistema completo.
**Responsable:** Vanessa Carolina Torres Rojas
**Materia:** Ingeniería de Datos I
**Entrega:** Segunda
**Issue relacionado:** #51 — DAT-12

### Contexto

La arquitectura distribuida de DAT-09 propone mecanismos de replicación PostgreSQL para apoyar la disponibilidad y las consultas de los distintos campus.

En DAT-11 se implementaron cuatro nodos PostgreSQL mediante Docker Compose, con fragmentación horizontal de pedidos en N1, N2 y N3.

Sin embargo, los datos de esos fragmentos no se replicaban automáticamente.

Era necesario implementar y comprobar un mecanismo de replicación real, sin eliminar los datos existentes ni modificar la distribución de los campus.

### Alternativas consideradas

1. Mantener únicamente la fragmentación horizontal sin réplicas.
2. Configurar replicación física síncrona desde el inicio.
3. Configurar una primera replicación física asíncrona entre un primario y una réplica.
4. Implementar simultáneamente réplicas para todos los nodos de campus.

### Decisión

Se seleccionó la alternativa 3: implementar una primera réplica física asíncrona de PostgreSQL utilizando Docker Compose.

Se establecieron los siguientes componentes:

- **N1:** primario PostgreSQL correspondiente al Campus Central.
- **N1-R:** réplica física secundaria de N1, configurada en modo de solo lectura.
- **N0, N2 y N3:** conservan las funciones establecidas en DAT-11.

La replicación se implementó mediante streaming WAL.

La réplica se inicializó utilizando `pg_basebackup` y un volumen Docker independiente.

Se configuró un usuario dedicado `dat12_replica`, autenticación `scram-sha-256`, autorización en `pg_hba.conf` y un archivo privado `.pgpass`.

No se implementó promoción automática ni failover.

### Justificación

La replicación física asíncrona permitió demostrar la reproducción automática de cambios con una configuración acotada y compatible con PostgreSQL 18.

La implementación conserva los pedidos previamente almacenados, utiliza instancias independientes y distingue la replicación de la fragmentación horizontal.

La modalidad asíncrona evita exigir confirmación de la réplica para cada escritura del primario, aunque puede presentar retrasos y riesgo de pérdida de cambios recientes si falla el primario antes de su reproducción.

### Verificaciones realizadas

- N1 funciona como primario.
- N1-R funciona en modo recuperación.
- El primario reporta `streaming` y `async`.
- La réplica recibe WAL desde `n1:5432`.
- Las inserciones realizadas en N1 aparecen en N1-R.
- Las actualizaciones se reproducen automáticamente.
- N1-R rechaza escrituras directas.
- La réplica se reconecta después de reiniciarse.
- Los cambios posteriores al reinicio siguen reproduciéndose.
- Los fragmentos de N2 y N3 conservan sus datos.
- La prueba automatizada de replicación finalizó correctamente.

### Consecuencias y limitaciones

- La implementación agrega una réplica física de N1, pero no de N2 ni N3.
- N0 no coordina todavía la replicación.
- No se implementó replicación síncrona.
- No se configuró un slot permanente de replicación.
- Una desconexión prolongada puede requerir una nueva copia base si se eliminan los segmentos WAL necesarios.
- No existe failover ni promoción automática.
- Los contenedores se ejecutan en una sola computadora, sin tolerancia a fallos físicos independientes.
- La configuración de `samenet` deberá restringirse para entornos distintos al experimental.
- La sincronización y el tratamiento definitivo de datos compartidos continúan pendientes.

### Seguimiento

**Documento técnico:** `docs/ingenieria/replicacion_postgresql.md`

**Configuración y pruebas:** `database/postgresql/replicacion/`

**Evidencias:** `docs/ingenieria/evidencias_ingenieria/issue_51/`

**Commit relacionado:** `f75561b`

**Pull Request:** pendiente.

**Implementación extendida, failover y pruebas de particiones:** pendientes.

## DEC-018 — Failover manual PostgreSQL mediante promoción controlada de réplica

**Fecha:** 18/11/2026
**Estado:** Aplicada y verificada en el entorno experimental de DAT-16; pendiente de automatización e integración con el sistema completo.
**Responsable:** Vanessa Carolina Torres Rojas
**Materia:** Ingeniería de Datos I
**Entrega:** Segunda
**Issue relacionado:** #54 — DAT-16

### Contexto

En DAT-09 se diseñó la arquitectura distribuida PostgreSQL del sistema Cafeterías UAA, considerando la distribución de datos por campus y mecanismos de replicación para mejorar la disponibilidad.

En DAT-11 se implementó la fragmentación horizontal de pedidos y sus detalles mediante nodos PostgreSQL independientes.

Posteriormente, en DAT-12 se configuró una réplica física asíncrona N1-R del primario N1 mediante streaming WAL. Se comprobó que los cambios realizados en el primario se reproducían correctamente en la réplica.

Sin embargo, DAT-12 no incluía pruebas de pérdida del primario ni promoción de la réplica.

Por ello, DAT-16 requirió implementar y comprobar un procedimiento de recuperación de la capacidad de escritura después de detener N1, evitando modificar los recursos utilizados en las actividades anteriores.

### Alternativas consideradas

1. **Mantener únicamente el primario y la réplica sin failover:** permite consultar datos replicados, pero no recupera la capacidad de escritura cuando falla N1.
2. **Implementar failover automático con herramientas de coordinación:** permitiría detectar fallas y promover réplicas automáticamente, pero requiere mecanismos adicionales de supervisión, elección y prevención de split-brain.
3. **Implementar promoción manual controlada:** permite comprobar la recuperación del servicio de escritura mediante funciones nativas de PostgreSQL, manteniendo un alcance experimental.
4. **Realizar las pruebas directamente sobre DAT-12:** reutilizaría la infraestructura anterior, pero podría alterar los datos y el estado de la réplica previamente verificados.

### Decisión

Se seleccionó la alternativa 3: implementar una prueba de failover manual controlado mediante PostgreSQL 18 y Docker Compose.

Adicionalmente, se decidió crear un laboratorio independiente de DAT-11 y DAT-12 para proteger los datos y las configuraciones existentes.

Se establecieron los siguientes componentes:

- **N1:** primario PostgreSQL inicial.
- **N1-R:** réplica física asíncrona inicial, configurada en modo de solo lectura.
- **Streaming WAL:** mecanismo de replicación entre N1 y N1-R.
- **`pg_promote()`:** función utilizada para promover manualmente N1-R cuando N1 queda fuera de servicio.
- **Volúmenes Docker independientes:** almacenamiento persistente para cada nodo.

Antes de realizar la promoción se estableció como condición mantener detenido el primario anterior para evitar que ambos nodos aceptaran escrituras simultáneamente durante la prueba.

No se implementó elección automática, quorum ni reincorporación del primario anterior.

### Justificación

La promoción manual se seleccionó porque permite demostrar el comportamiento de PostgreSQL ante la pérdida del primario sin incorporar herramientas externas de alta disponibilidad que exceden el alcance experimental.

El laboratorio independiente permitió:

- Conservar los recursos y resultados de DAT-11 y DAT-12.
- Preparar una réplica mediante `pg_basebackup`.
- Verificar el streaming WAL antes de la falla.
- Controlar la detención del primario.
- Comprobar la promoción de N1-R.
- Consultar los datos previamente replicados.
- Verificar nuevas operaciones de escritura.
- Registrar resultados mediante scripts PowerShell y capturas.

Esta decisión permite distinguir entre replicación de datos y recuperación del servicio de escritura.

### Implementación realizada

Se creó el laboratorio:

`database/postgresql/failover_dat16/`

Se configuraron dos servicios PostgreSQL:

- `cafeterias-dat16-n1`
- `cafeterias-dat16-n1r`

Se preparó la replicación física asíncrona mediante streaming WAL, utilizando:

- Usuario dedicado `dat16_replica`.
- Autenticación `scram-sha-256`.
- Configuración de `pg_hba.conf`.
- Copia base mediante `pg_basebackup`.
- Archivo `standby.signal`.
- Archivo privado `.pgpass` con permisos `600`.

Se creó la tabla sintética `prueba_failover_dat16` y se verificó que el registro inicial estuviera disponible en N1-R antes de simular la falla.

Posteriormente se detuvo N1 y se promovió manualmente N1-R mediante:

`SELECT pg_promote(true, 60);`

El primario anterior permaneció detenido después de la promoción.

### Verificaciones y resultados

| Verificación | Resultado observado |
|---|---|
| Primario N1 inicialmente activo | Correcto |
| Réplica N1-R inicialmente en recuperación | Correcto |
| Streaming WAL entre ambos nodos | `streaming` |
| Modalidad de replicación | `async` |
| Registro sintético visible en N1-R | Correcto |
| Réplica inicialmente de solo lectura | Correcto |
| Detención del primario N1 | `Exited (0)` |
| Promoción mediante `pg_promote()` | `t` |
| `pg_is_in_recovery()` después de la promoción | `f` |
| Conservación del registro inicial | Correcto |
| Inserción de un nuevo registro | `INSERT 0 1` |
| Dos registros disponibles en el nuevo primario | Correcto |
| Primario anterior detenido durante la prueba | Correcto |
| Verificación automatizada final | Aprobada |

La verificación automatizada concluyó con el siguiente resultado:

`PRUEBA APROBADA: failover manual DAT-16 verificado.`

Los resultados corresponden exclusivamente al entorno experimental y a los datos sintéticos utilizados.

### Seguridad y configuración

- Se utilizó un laboratorio Docker independiente.
- Los datos empleados fueron sintéticos.
- Se configuró un usuario dedicado de replicación sin privilegios de superusuario.
- Se utilizó autenticación `scram-sha-256`.
- Las contraseñas se mantuvieron fuera de los archivos versionados.
- El archivo `.env` se excluyó de Git.
- El archivo `.pgpass` permaneció en un volumen privado con permisos `600`.
- No se publicaron puertos PostgreSQL adicionales en el equipo anfitrión.
- El primario anterior permaneció detenido después de promover N1-R.

### Consecuencias y riesgos

- La promoción de N1-R requiere intervención manual.
- No existe un mecanismo automático de detección de fallas.
- No se implementó elección de primario mediante quorum.
- La prevención de dos primarios activos depende del procedimiento manual aplicado.
- Si el primario anterior se reinicia sin resincronización, existe riesgo de split-brain.
- La replicación asíncrona no garantiza pérdida de datos cero ante fallas reales.
- La prueba demuestra la conservación de un registro que ya estaba replicado antes de detener N1.
- No se implementó redirección automática de clientes ni integración con la API Python.
- Los contenedores se ejecutan en una sola computadora, sin tolerancia a fallas físicas independientes.
- No se probó la reincorporación del primario anterior.
- La preparación inicial requiere pasos manuales documentados en el README.
- El procedimiento debe ampliarse y endurecerse antes de considerarse para producción.

### Seguimiento

**Documento técnico:** `docs/ingenieria/failover_primario_dat16.md`

**Bitácora de ejecución:** `docs/ingenieria/bitacora_failover_dat16.md`

**Configuración y pruebas:** `database/postgresql/failover_dat16/`

**Evidencias:** `docs/ingenieria/evidencias_ingenieria/issue_54/`

**Issue relacionado:** #54 — DAT-16.

**Pull Request de implementación:** #59, fusionado a `main`.

**Commit de integración:** `6d37560`.

**Failover manual:** implementado y verificado.

**Failover automático, resincronización e integración con la aplicación:** pendientes de trabajos posteriores.

## DEC-019 — Simulación controlada de partición de red PostgreSQL mediante Docker

**Fecha:** 25/11/2026
**Estado:** Aplicada y verificada en el entorno experimental de DAT-17; pendiente de integración con el sistema completo.
**Responsable:** Vanessa Carolina Torres Rojas
**Materia:** Ingeniería de Datos I
**Entrega:** Segunda
**Issue relacionado:** #66 — DAT-17

### Contexto

En DAT-13 se diseñó la arquitectura distribuida PostgreSQL del sistema Cafeterías UAA, considerando mecanismos de fragmentación, replicación y una postura frente al teorema CAP.

En DAT-32 se implementó físicamente la fragmentación horizontal de pedidos por campus mediante Docker Compose.

Posteriormente, en DAT-15 se configuró una réplica física asíncrona N1-R del primario N1 mediante streaming WAL.

En DAT-16 se realizó una prueba controlada de pérdida del nodo primario y promoción manual de la réplica.

Sin embargo, la pérdida de comunicación entre dos nodos activos representa un escenario diferente de la detención completa del primario.

Por ello, DAT-17 requirió comprobar el comportamiento de los nodos PostgreSQL ante una interrupción temporal de la comunicación, considerando la disponibilidad de las operaciones, el retraso de replicación y la conservación de los roles de los nodos.

### Alternativas consideradas

1. **Detener el nodo primario:** permite simular la pérdida del servidor, pero no representa una partición de red entre nodos activos.

2. **Modificar reglas de firewall:** permite controlar el tráfico entre nodos, pero requiere configuraciones adicionales y puede afectar otros servicios del equipo.

3. **Desconectar temporalmente la réplica de una red Docker independiente:** permite interrumpir la comunicación sin detener PostgreSQL ni modificar los recursos de otros laboratorios.

4. **Utilizar herramientas especializadas de simulación de fallos de red:** permite reproducir escenarios más complejos, pero introduce dependencias adicionales que exceden el alcance de esta actividad.

### Decisión

Se seleccionó la alternativa 3: implementar una prueba controlada de partición de red mediante la desconexión temporal de N1-R de una red Docker independiente.

Se decidió utilizar PostgreSQL 18 y Docker Compose, conservando la replicación física asíncrona mediante streaming WAL.

El laboratorio se configuró con los siguientes componentes:

- **N1:** nodo primario PostgreSQL.
- **N1-R:** réplica física secundaria de solo lectura.
- **Streaming WAL:** mecanismo de replicación física asíncrona.
- **Red Docker independiente:** medio de comunicación entre ambos nodos.
- **Volúmenes independientes:** almacenamiento persistente para cada instancia.
- **Scripts SQL y PowerShell:** preparación de datos y verificación reproducible de resultados.

Durante la partición se estableció como condición mantener ambos contenedores activos y conservar sus roles originales.

No se promoverá la réplica como respuesta automática a la pérdida de comunicación.

### Justificación

La desconexión de N1-R de la red Docker permitió reproducir una interrupción de comunicación sin detener ninguno de los dos nodos.

La utilización de un laboratorio independiente permitió conservar los datos, volúmenes y configuraciones de las actividades anteriores.

Esta decisión permitió:

- Comprobar el estado inicial de replicación.
- Interrumpir la comunicación entre ambos nodos.
- Verificar la disponibilidad de operaciones locales.
- Identificar diferencias temporales entre los registros.
- Medir la diferencia entre posiciones WAL.
- Comprobar el rechazo de escrituras en la réplica.
- Verificar la conservación de los roles PostgreSQL.
- Restablecer la conectividad de forma controlada.
- Analizar los resultados en relación con el teorema CAP.

### Implementación realizada

Se creó el laboratorio:

`database/postgresql/particion_red_dat17/`

Se utilizaron los siguientes recursos:

| Recurso | Identificador |
|---|---|
| Proyecto Docker Compose | `cafeterias-uaa-dat17` |
| Nodo primario | `cafeterias-dat17-n1` |
| Nodo réplica | `cafeterias-dat17-n1r` |
| Red Docker | `cafeterias-uaa-dat17_red_dat17` |
| Volumen primario | `cafeterias-uaa-dat17_datos_n1` |
| Volumen réplica | `cafeterias-uaa-dat17_datos_n1r` |
| Base de datos | `dat17_lab` |
| Usuario de replicación | `dat17_replica` |
| Tabla sintética | `prueba_particion_dat17` |

Se configuró la replicación física asíncrona mediante:

- Usuario dedicado de replicación.
- Autenticación `scram-sha-256`.
- Configuración de `pg_hba.conf`.
- Copia base mediante `pg_basebackup`.
- Archivo `standby.signal`.
- Archivo privado `.pgpass` con permisos `600`.

La interrupción de conectividad se realizó mediante:

`docker network disconnect cafeterias-uaa-dat17_red_dat17 cafeterias-dat17-n1r`

Posteriormente, la conectividad se restableció mediante:

`docker network connect --alias n1r cafeterias-uaa-dat17_red_dat17 cafeterias-dat17-n1r`

### Verificaciones y resultados

Las pruebas se realizaron en PostgreSQL 18.7, utilizando datos exclusivamente sintéticos.

| Verificación | Resultado observado |
|---|---|
| Copia base de la réplica | 31 690 kB, 100 % |
| Ambos nodos inicialmente activos | Correcto |
| Streaming WAL inicial | `streaming` |
| Modalidad de replicación | `async` |
| Registros iniciales en ambos nodos | 2 |
| Interrupción de conectividad | Correcta |
| Ambos contenedores activos durante la partición | Correcto |
| Conexiones de replicación durante la partición | 0 |
| Receptores WAL durante la partición | 0 |
| Escritura en el primario | `INSERT 0 1` |
| Registros en N1 durante la partición | 3 |
| Registros en N1-R durante la partición | 2 |
| Escritura directa en N1-R | Rechazada |
| Código de salida de la prueba negativa | 1 |
| N1 conserva su rol de primario | Correcto |
| N1-R conserva su rol de réplica | Correcto |
| Doble primario durante la prueba | No observado |
| Diferencia WAL durante la partición | 776 bytes |
| Verificaciones automatizadas aprobadas | 15 |
| Verificaciones automatizadas fallidas | 0 |
| Código de salida de la verificación | 0 |
| Restablecimiento de conectividad | Correcto |
| Streaming WAL posterior | `streaming` |
| Registros finales en ambos nodos | 3 |
| Diferencia WAL final observada | 0 bytes |

La verificación automatizada concluyó con el siguiente resultado:

`PRUEBA APROBADA: particion de red DAT-17 verificada.`

### Comparación de posiciones WAL

| Etapa | WAL del primario | WAL aplicado en réplica | Diferencia |
|---|---|---|---:|
| Antes de la partición | `0/3036428` | `0/3036428` | 0 bytes |
| Durante la partición | `0/3036870` | `0/3036568` | 776 bytes |
| Después de la partición | `0/3036870` | `0/3036870` | 0 bytes |

La diferencia fue calculada mediante `pg_wal_lsn_diff()`.

Los 776 bytes representan la distancia entre las posiciones WAL consultadas, no el tamaño exacto del registro pendiente ni una pérdida definitiva de información.

### Relación con el teorema CAP

Durante la partición de red se observó que el primario conservó la capacidad de realizar operaciones de lectura y escritura.

La réplica continuó permitiendo consultas locales sobre los datos recibidos previamente, pero no pudo mostrar el registro insertado durante la interrupción.

Esto demuestra que, bajo la configuración de replicación asíncrona utilizada, la disponibilidad de las operaciones locales puede mantenerse a costa de que las lecturas de la réplica no reflejen inmediatamente los cambios del primario.

No obstante, la prueba no permite clasificar automáticamente todo el sistema Cafeterías UAA como AP.

Las operaciones críticas que requieran información actualizada, como pedidos, cargos pendientes, pagos simulados y cambios de disponibilidad, deberán considerar controles adicionales de consistencia y enrutamiento hacia el nodo autorizado.

La tolerancia a particiones se analizó exclusivamente dentro del escenario experimental implementado.

### Seguridad y configuración

- Se utilizó un laboratorio Docker independiente.
- Los datos empleados fueron sintéticos.
- Se configuró un usuario de replicación sin privilegios de superusuario.
- Se utilizó autenticación `scram-sha-256`.
- El archivo `.env` se mantuvo excluido de Git.
- El archivo `.pgpass` permaneció en un volumen privado con permisos `600`.
- No se publicaron puertos PostgreSQL adicionales en el equipo anfitrión.
- No se promovió la réplica durante la partición.
- Se conservaron los roles originales de ambos nodos.
- Se revisaron las evidencias seleccionadas para evitar la publicación de credenciales visibles.

### Consecuencias y riesgos

- La replicación asíncrona puede presentar retrasos durante interrupciones de comunicación.
- Las consultas realizadas en una réplica pueden devolver información desactualizada.
- Una partición prolongada puede provocar que los segmentos WAL necesarios dejen de estar disponibles.
- La recuperación observada no garantiza la resincronización en todos los escenarios posibles.
- No se implementaron mecanismos automáticos de elección de primario ni quorum.
- La ausencia de doble primario se comprobó únicamente durante la prueba controlada.
- No se implementó redirección automática de clientes.
- No se verificó el comportamiento de la API Python durante la partición.
- Ambos contenedores se ejecutaron en una sola computadora.
- La prueba no demuestra alta disponibilidad entre servidores físicos independientes.
- La reincorporación del primario anterior después de un failover continúa pendiente.

### Seguimiento

**Documento técnico:** `docs/ingenieria/particion_red_dat17.md`

**Bitácora de ejecución:** `docs/ingenieria/bitacora_particion_dat17.md`

**Configuración y pruebas:** `database/postgresql/particion_red_dat17/`

**Evidencias:** `docs/ingenieria/evidencias_ingenieria/issue_66/` — 32 capturas.

**Issue relacionado:** #66 — DAT-17.

**Commit de implementación:** `dbbb4a6`.

**Pull Request de implementación:** #68, fusionado a `main`.

**Commit de integración:** `7a4325a`.

**Partición de red PostgreSQL:** implementada y verificada en el laboratorio experimental.

**Resincronización detallada, recuperación posterior a failover e integración con la aplicación:** pendientes de actividades posteriores.


## DEC-020 — Recuperación y resincronización del antiguo primario PostgreSQL

**Fecha:** 25/11/2026
**Estado:** Aplicada y verificada en el entorno experimental de DAT-18; evidencias incorporadas e integración a main completada.
**Evidencias:** `docs/ingenieria/evidencias_ingenieria/issue_69/` — 36 capturas PNG organizadas y numeradas con el prefijo `issue69_`.
**Responsable:** Vanessa Carolina Torres Rojas
**Materia:** Ingeniería de Datos I
**Entrega:** Segunda
**Issue relacionado:** #69 — DAT-18

### Contexto

En DAT-13 se diseñó la arquitectura distribuida PostgreSQL del sistema Cafeterías UAA, considerando fragmentación, replicación y el teorema CAP.

En DAT-32 se implementó la fragmentación horizontal de pedidos por campus mediante Docker Compose.

Posteriormente, en DAT-15 se configuró la replicación física asíncrona mediante streaming WAL.

En DAT-16 se comprobó la pérdida controlada del nodo primario y la promoción manual de una réplica, recuperando la capacidad de escritura.

En DAT-17 se evaluó el comportamiento de PostgreSQL ante una partición temporal de red, manteniendo ambos nodos activos y conservando sus roles.

Sin embargo, permanecía pendiente comprobar la recuperación del antiguo primario después de promover la réplica.

Por ello, DAT-18 establece un procedimiento controlado para reincorporar el antiguo primario como réplica del nuevo primario, evitando que ambos nodos acepten escrituras simultáneamente.

### Alternativas consideradas

1. **Reiniciar el antiguo primario sin modificar su configuración:** presenta riesgo de split-brain y posibles inconsistencias entre los nodos.

2. **Reconstruir completamente el antiguo primario mediante pg_basebackup:** permite obtener una nueva copia base, pero requiere transferir nuevamente los datos del clúster.

3. **Utilizar pg_rewind y reconfigurar el antiguo primario como réplica:** permite evaluar la divergencia entre las líneas de tiempo y recuperar el nodo sin reconstruir necesariamente todo el clúster.

4. **Implementar herramientas externas de alta disponibilidad:** permitiría automatizar parte del proceso, pero requiere mecanismos adicionales de coordinación y supervisión.

### Decisión

Se seleccionó la alternativa 3 como procedimiento principal de recuperación.

Se estableció pg_basebackup como alternativa cuando pg_rewind no pueda realizar la recuperación o no se encuentren disponibles los segmentos WAL necesarios.

Se decidió utilizar un laboratorio independiente de las actividades anteriores, mediante PostgreSQL 18 y Docker Compose.

Antes de realizar la promoción de N1-R, se estableció como condición detener completamente N1.

Antes de reincorporar N1, se establecieron las siguientes condiciones:

- Verificar que el antiguo primario permanezca detenido.
- Comprobar el identificador del clúster.
- Verificar las líneas de tiempo.
- Ejecutar una simulación mediante pg_rewind --dry-run.
- Respaldar los archivos del antiguo primario.
- Ejecutar pg_rewind y comprobar su resultado.
- Configurar N1 como réplica de N1-R.
- Crear standby.signal antes de iniciar N1.
- Verificar que únicamente N1-R permita escrituras.

### Justificación

La recuperación del antiguo primario permite restablecer la replicación después de un failover y recuperar la redundancia de los datos dentro del laboratorio.

El uso de pg_rewind permite evaluar si existe divergencia que requiera modificar los archivos del antiguo primario.

En la prueba realizada, PostgreSQL determinó que no era necesario efectuar un rewind físico, debido al escenario de apagado controlado utilizado.

La recuperación se completó mediante la configuración del antiguo primario como réplica y la reproducción de WAL desde el nuevo primario.

### Implementación realizada

Se creó el laboratorio:

`database/postgresql/resincronizacion_dat18/`

Se utilizaron los siguientes recursos:

| Recurso | Identificador |
|---|---|
| Proyecto Docker Compose | `cafeterias-uaa-dat18` |
| Nodo N1 | `cafeterias-dat18-n1` |
| Nodo N1-R | `cafeterias-dat18-n1r` |
| Red Docker | `cafeterias-uaa-dat18_red_dat18` |
| Volumen N1 | `cafeterias-uaa-dat18_datos_n1` |
| Volumen N1-R | `cafeterias-uaa-dat18_datos_n1r` |
| Base de datos | `dat18_lab` |
| Usuario de replicación | `dat18_replica` |
| Usuario temporal de recuperación | `dat18_rewind` |
| Tabla sintética | `prueba_resincronizacion_dat18` |

Se configuró la replicación física asíncrona mediante streaming WAL, autenticación SCRAM-SHA-256, copia base con pg_basebackup y archivos privados de autenticación.

Se habilitaron los checksums de datos y se verificaron los parámetros necesarios para utilizar pg_rewind.

La promoción manual de N1-R se realizó mediante:

`SELECT pg_promote(true, 60);`

Después de la promoción se confirmó el cambio de timeline 1 a timeline 2.

Se ejecutó pg_rewind primero en modalidad de simulación y posteriormente sin dicha modalidad.

En ambas ejecuciones se obtuvo:

`pg_rewind: no rewind required`

El antiguo primario se configuró posteriormente como réplica de N1-R y se restableció la recepción de streaming WAL en la dirección inversa.

### Verificaciones y resultados

Las pruebas se realizaron en PostgreSQL 18.7 con datos exclusivamente sintéticos.

| Verificación | Resultado observado |
|---|---|
| Ambos nodos inicialmente activos | Correcto |
| Replicación inicial | N1 → N1-R |
| Modalidad | Asíncrona |
| Registros iniciales | 2 |
| Detención ordenada de N1 | Exited (0) |
| Promoción de N1-R | Correcta |
| Cambio de timeline | 1 → 2 |
| Identificador del clúster | `7712328640088903722` |
| Punto de divergencia WAL | `0/3040C00` |
| Simulación de pg_rewind | no rewind required |
| Ejecución de pg_rewind | no rewind required |
| Código de salida de pg_rewind | 0 |
| Reincorporación de N1 | Correcta |
| Replicación inversa | N1-R → N1 |
| Estado final de replicación | streaming |
| Registros finales en ambos nodos | 4 |
| Coincidencia de registros y fechas | Correcta |
| Escritura directa en N1 recuperado | Rechazada |
| Registro no autorizado | Ausente en ambos nodos |
| Permisos especiales revocados | 4 de 4 |
| Usuario de recuperación | NOLOGIN |
| Posición WAL final observada | `0/304FC78` |
| Diferencia WAL final observada | 0 bytes |
| Verificaciones automatizadas aprobadas | 20 |
| Verificaciones automatizadas fallidas | 0 |
| Código de salida final | 0 |

El script de verificación automatizada finalizó con:

`PRUEBA APROBADA: resincronizacion DAT-18 verificada.`

### Seguridad y configuración

- Se utilizó un laboratorio Docker independiente.
- Los registros empleados fueron exclusivamente sintéticos.
- No se publicaron puertos PostgreSQL en el equipo anfitrión.
- Las credenciales se mantuvieron fuera del control de versiones.
- El archivo `.env` se excluyó de Git.
- Los archivos `.pgpass` se conservaron con permisos 600.
- Se utilizaron usuarios independientes para replicación y recuperación.
- El usuario dat18_rewind no recibió privilegios de superusuario.
- Se otorgaron temporalmente cuatro permisos de ejecución necesarios para pg_rewind.
- Después de la recuperación, los cuatro permisos fueron revocados.
- Se deshabilitó el inicio de sesión del usuario dat18_rewind.
- Se verificó la reproducción de los cambios de seguridad en ambos nodos.
- Se mantuvo detenido el antiguo primario hasta completar su configuración como réplica.
- El respaldo local del antiguo primario se protegió mediante permisos restrictivos.

### Consecuencias y limitaciones

- La recuperación requiere intervención manual.
- No se implementó failover automático ni elección de primario mediante quorum.
- La prevención de split-brain depende del procedimiento manual establecido.
- La prueba no incluyó escrituras independientes en el antiguo primario después de la divergencia.
- pg_rewind no modificó físicamente los archivos debido al resultado no rewind required.
- La recuperación efectiva se completó mediante reconfiguración y reproducción de WAL.
- No fue necesario ejecutar pg_basebackup como mecanismo alternativo de recuperación.
- La replicación asíncrona no garantiza pérdida de datos cero en escenarios de falla real.
- Los 0 bytes de diferencia WAL corresponden a una medición puntual.
- El respaldo se conserva dentro del mismo volumen Docker y no sustituye un respaldo externo.
- Ambos nodos dependen de un mismo equipo físico.
- No se implementó redirección automática de clientes.
- No se integró el mecanismo de recuperación con FastAPI ni Flutter.
- El procedimiento requiere validaciones adicionales antes de utilizarse en producción.

### Seguimiento

**Documento técnico:** `docs/ingenieria/resincronizacion_postgresql_dat18.md`

**Bitácora de ejecución:** `docs/ingenieria/bitacora_resincronizacion_dat18.md`

**Configuración y pruebas:** `database/postgresql/resincronizacion_dat18/`

**Evidencias:** `docs/ingenieria/evidencias_ingenieria/issue_69/` — pendientes de organización e incorporación.

**Issue relacionado:** #69 — DAT-18.

**Commit de implementación:** `a196bb1`.

**Commit de corrección de trazabilidad:** `73a517e`.

**Commit de plantilla de variables de entorno:** `f7526af`.

**Commit de actualización de la rama con main:** `f0e2417`.

**Commit de incorporación de evidencias:** `938d534`.

**Pull Request:** #77, fusionado a `main`.

**Commit de integración:** `70630f9`.

**Recuperación y resincronización manual:** implementada y verificada en el entorno experimental.

**Automatización, recuperación ante divergencia con escrituras independientes e integración con la aplicación:** pendientes.

## DEC-021 — Monitoreo configurable de nodos PostgreSQL mediante PowerShell

**Fecha:** 26/11/2026
**Estado:** Aplicada y verificada en el entorno experimental de DAT-19; pendiente de integración con el sistema completo.
**Responsable:** Vanessa Carolina Torres Rojas
**Materia:** Ingeniería de Datos I
**Entrega:** Segunda
**Issue relacionado:** #72 — DAT-19

### Contexto

La rúbrica DAT-19 solicita registrar el estado primario/réplica, los procesos y la conectividad de los nodos de la arquitectura distribuida.

Las implementaciones anteriores de fragmentación, replicación, failover y partición de red utilizaron consultas independientes para comprobar el funcionamiento de PostgreSQL.

Se requiere consolidar estas verificaciones mediante un mecanismo reutilizable que permita conocer las condiciones operativas de los nodos y detectar problemas de conectividad o replicación.

### Alternativas consideradas

1. **Ejecutar consultas manuales:** permite obtener información directamente desde Docker y PostgreSQL, pero requiere repetir comandos y organizar los resultados manualmente.

2. **Implementar un monitor mediante PowerShell y consultas nativas:** permite automatizar las verificaciones, clasificar los nodos y generar reportes reproducibles sin incorporar infraestructura adicional.

3. **Utilizar herramientas especializadas como Prometheus y Grafana:** permite implementar monitoreo continuo, métricas históricas y paneles visuales, pero introduce servicios y configuraciones adicionales que exceden el alcance de DAT-19.

### Decisión

Se seleccionó la alternativa 2: implementar un mecanismo de monitoreo configurable mediante PowerShell, Docker y consultas nativas de PostgreSQL.

Se reutilizaron los siguientes recursos experimentales:

| Nodo | Contenedor | Función |
|---|---|---|
| DAT17-N1 | cafeterias-dat17-n1 | Primario |
| DAT17-N1R | cafeterias-dat17-n1r | Réplica física asíncrona |
| DAT16-N1 | cafeterias-dat16-n1 | Nodo previamente detenido |

Los nodos se definen mediante un archivo JSON de configuración, evitando modificar el código del monitor cuando se requiera consultar otros contenedores.

Se establecieron cuatro estados de diagnóstico:

- SALUDABLE.
- DEGRADADO.
- NO DISPONIBLE.
- NO CONFIGURADO.

Las consultas SQL se ejecutan mediante sesiones de solo lectura.

Se estableció un tiempo de espera experimental de cinco segundos y un umbral configurable de retraso WAL de 1 048 576 bytes.

### Justificación

La solución permite cumplir el requisito DAT-19 utilizando las herramientas disponibles en los laboratorios PostgreSQL existentes.

Se evita crear nuevos contenedores, redes o volúmenes exclusivamente para el monitoreo.

El uso combinado de Docker y PostgreSQL permite distinguir entre:

- Contenedores detenidos.
- Servicios disponibles localmente.
- Problemas de conectividad entre nodos.
- Interrupciones de replicación.
- Diferencias entre los roles esperados y observados.

Durante las pruebas se comprobó que Docker podía reportar ambos contenedores como saludables incluso cuando la comunicación entre primario y réplica estaba interrumpida.

Por ello, el Healthcheck de Docker no se utiliza como único indicador del estado operativo de la arquitectura distribuida.

### Implementación realizada

Se creó el directorio:

`database/postgresql/monitoreo_dat19/`

Con los siguientes archivos:

- `configuracion/nodos.example.json`.
- `scripts/monitorear_nodos.ps1`.
- `pruebas/verificar_monitoreo.ps1`.
- `README.md`.

El monitor utiliza:

- `docker inspect`.
- `docker top`.
- `pg_isready`.
- `pg_is_in_recovery()`.
- `pg_postmaster_start_time()`.
- `pg_stat_activity`.
- `pg_stat_replication`.
- `pg_stat_wal_receiver`.
- `pg_wal_lsn_diff()`.

Los resultados pueden exportarse en formato CSV y JSON, incluyendo fecha y hora de ejecución.

### Verificaciones y resultados

| Escenario | Aprobadas | Fallidas | Código de salida |
|---|---:|---:|---:|
| Normal inicial | 33 | 0 | 0 |
| Interrupción de red | 29 | 0 | 0 |
| Recuperación de conectividad | 33 | 0 | 0 |
| Réplica detenida | 22 | 0 | 0 |
| Recuperación de réplica | 33 | 0 | 0 |
| Verificación final | 33 | 0 | 0 |

También se comprobó manualmente la detección de un contenedor inexistente mediante una configuración temporal.

Durante las pruebas se conservaron los roles originales del primario y la réplica.

Los tres registros originales de la tabla `prueba_particion_dat17` permanecieron iguales en ambos nodos.

La huella de comparación inicial y final fue:

`e543395ab38b9b9dba7602c3bfbe0836`

Al finalizar, ambos nodos DAT-17 se encontraban saludables, con replicación física asíncrona en streaming y retraso total observado desde el primario de cero bytes.

### Seguridad y configuración

- Se utilizaron exclusivamente datos sintéticos.
- Las sesiones SQL del monitor se ejecutaron en modo de solo lectura.
- El archivo JSON de configuración no contiene contraseñas.
- No se promovieron réplicas durante las pruebas.
- No se eliminaron contenedores, redes ni volúmenes.
- Las simulaciones de fallas se limitaron al laboratorio DAT-17.
- Se conservaron los recursos de DAT-16 y DAT-18.
- La separación de cuentas administrativas y de monitoreo mediante mínimos privilegios corresponde a actividades posteriores.

### Consecuencias y riesgos

- El monitoreo representa mediciones puntuales, no vigilancia continua.
- Los resultados dependen de la disponibilidad de Docker y de las cuentas PostgreSQL utilizadas.
- El verificador automatizado está diseñado para los tres nodos experimentales configurados.
- No se implementó monitoreo de todos los fragmentos del sistema definitivo.
- No se implementaron alertas, recuperación automática ni promoción automática.
- La replicación asíncrona no garantiza retraso permanentemente igual a cero.
- Después del reinicio de la réplica se observó una diferencia local WAL de -227 688 bytes. Este resultado se conserva como observación técnica y no debe interpretarse como un retraso real de aplicación.
- La métrica local de WAL pendiente de aplicación requiere refinamiento para manejar diferencias negativas.
- Las pruebas no demuestran alta disponibilidad entre servidores físicos independientes.

### Seguimiento

**Documento técnico:** `docs/ingenieria/monitoreo_salud_nodos_dat19.md`

**Bitácora de ejecución:** `docs/ingenieria/bitacora_monitoreo_dat19.md`

**Implementación y pruebas:** `database/postgresql/monitoreo_dat19/`

**Evidencias:** `docs/ingenieria/evidencias_ingenieria/issue_72/`

**Issue relacionado:** #72 — DAT-19.

**Commit de implementación:** `936b668`.

**Commit de evidencias y trazabilidad:** `67a408c`.

**Pull Request:** #73, fusionado a `main`.

**Commit de integración:** `04d81aa`.

**Monitoreo de estado, procesos y conectividad:** implementado y verificado en el laboratorio experimental.

**Monitoreo del sistema integrado:** pendiente de actividades posteriores.

## DEC-022 — Comprobación de usuarios y sesiones durante cargas controladas

**Fecha:** 27/11/2026
**Estado:** Aplicada y verificada mediante pruebas manuales; documentación y evidencias publicadas mediante el PR #81, pendiente de integración a main.
**Responsable:** Vanessa Carolina Torres Rojas
**Materia:** Ingeniería de Datos I
**Entrega:** Segunda
**Issue relacionado:** #79 — DAT-20

### Contexto

DAT-19 registró roles, conectividad y procesos internos PostgreSQL. DAT-20 requiere comprobar usuarios y sesiones durante cargas. El proyecto dispone de nodos PostgreSQL de DAT-17 y configuración Docker Compose para MongoDB analítico en `backend/mongodb/`.

### Alternativas consideradas

1. Crear laboratorios nuevos para ambos motores: mayor aislamiento, pero duplicación de recursos.
2. Reutilizar la infraestructura existente y generar concurrencia controlada mediante herramientas nativas: menor costo y pruebas reproducibles.
3. Aplicar herramientas de estrés y monitoreo continuo: mayor complejidad y alcance superior al requisito.

### Decisión

Se seleccionó la alternativa 2. Se reutilizaron N1 y N1-R de DAT-17 y se inició la instancia MongoDB mediante el Compose de Python, sin modificar su configuración versionada. Se utilizaron cuatro conexiones PostgreSQL y dos clientes MongoDB, con espera controlada de 90 segundos. Se conservaron los mecanismos de autenticación existentes y se observaron usuarios y estados mediante catálogos y comandos nativos.

### Justificación

La concurrencia acotada permite observar conexiones identificables sin generar datos de negocio ni afectar los recursos de actividades anteriores mediante operaciones destructivas. Se distingue el análisis de conexiones y sesiones de las pruebas de rendimiento y almacenamiento de DAT-21, y de la separación de privilegios de DAT-24.

### Implementación y resultados

- PostgreSQL: `pg_roles`, `pg_stat_activity`, nombres de aplicación DAT20 y exclusión del monitor. Dos sesiones activas por nodo durante carga, cero al finalizar. El intento por loopback fue aceptado por trust; el intento entre contenedores fue rechazado mediante SCRAM, código 2. No se modificó HBA.
- MongoDB: `connectionStatus`, `getUsers`, `serverStatus().connections` y `$currentOp`. Conexiones globales 6/16/6; seis conexiones del usuario de aplicación durante la carga y ninguna observada en el filtro final. Los dos clientes finalizaron correctamente. Autenticación inválida rechazada, código 1.
- Se verificaron ocho casos manuales; el script independiente de consulta MongoDB terminó con código 0. Su script de carga se consolidó a partir de comandos manuales exitosos, sin ejecución independiente.

### Consecuencias y limitaciones

Se evitó duplicar laboratorios y crear cuentas permanentes adicionales. Los indicadores son puntuales, las cargas representan concurrencia y no estrés; no se inventariaron sesiones lógicas MongoDB. Las cuentas administrativas y trust local son limitaciones del laboratorio. No se realizó una comparación independiente de integridad de registros ni se pretende demostrar seguridad de producción.

### Trazabilidad

**Rama:** `feature/dat20-usuarios-sesiones-carga`.

**Implementación:** `database/postgresql/sesiones_dat20/` y `database/mongodb/sesiones_dat20/`.

**Documentación:** `docs/ingenieria/usuarios_sesiones_dat20.md` y `docs/ingenieria/bitacora_usuarios_sesiones_dat20.md`.

**Evidencias:** `docs/ingenieria/evidencias_ingenieria/issue_79/` — 18 capturas PNG.

**Commit de implementación y documentación:** `dbe1225`.

**Pull Request:** #81 — pendiente de integración a `main`.

## DEC-023 — Política de copia, ubicación y conservación de respaldos

**Fecha:** 27/11/2026
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)
**Materia:** Ingeniería de Datos I
**Rúbrica:** DAT-22
**Issue:** #82
**Estado:** Definida, validada documentalmente y publicada mediante el PR #83.

### Contexto

El proyecto Cafeterías UAA utiliza PostgreSQL como motor relacional y MongoDB como motor complementario para información analítica.

La arquitectura contempla fragmentación horizontal por campus, replicación física asíncrona PostgreSQL y almacenamiento persistente mediante volúmenes Docker.

Sin embargo, la replicación y la persistencia no sustituyen los respaldos independientes, debido a que las modificaciones y eliminaciones accidentales pueden propagarse entre los nodos.

### Alternativas consideradas

1. Respaldos completos.
2. Respaldos incrementales.
3. Respaldos diferenciales.
4. Respaldos lógicos.
5. Respaldos físicos.

### Decisión

Se seleccionan respaldos lógicos completos para PostgreSQL y MongoDB.

| Característica | Política seleccionada |
|---|---|
| PostgreSQL | pg_dump en formato personalizado y pg_dumpall --globals-only |
| MongoDB | mongodump mediante archivos comprimidos |
| Frecuencia | Diaria y antes de cambios importantes |
| Ubicación principal | Directorio dedicado fuera del repositorio Git y de los volúmenes originales |
| Ubicación secundaria | Almacenamiento externo protegido |
| Estrategia | 3-2-1 como objetivo |
| Conservación diaria | 7 días |
| Conservación semanal | 4 semanas |
| Conservación mensual | 3 meses |
| Integridad | SHA-256 y verificación del resultado de generación |
| Seguridad | Cifrado y acceso restringido |
| RPO objetivo | 24 horas |
| RTO objetivo | 2 horas |

### Justificación

Los respaldos lógicos completos representan una alternativa adecuada para el alcance universitario y el volumen actual de información.

Esta estrategia permite reducir la complejidad de administración y recuperación frente a mecanismos incrementales o físicos.

La conservación por categorías permite disponer de copias recientes e históricas sin almacenar indefinidamente todos los respaldos diarios.

La separación de las copias respecto de los datos originales reduce el riesgo de pérdida simultánea.

### Consideraciones de arquitectura

- Se considerarán los fragmentos correspondientes a los tres campus y los datos de referencia del nodo central.
- Se seleccionará una fuente de respaldo válida por conjunto de datos.
- No será necesario respaldar redundantemente todas las réplicas.
- Se deberán coordinar las escrituras cuando sea necesario para obtener copias consistentes.
- Se protegerán los roles, metadatos y configuraciones requeridas para la recuperación.
- La replicación y los respaldos se consideran mecanismos complementarios.

### Consecuencias

- Se deberá disponer de almacenamiento independiente para las copias.
- Se deberán proteger los respaldos contra accesos no autorizados.
- Se deberá establecer un procedimiento de eliminación de copias vencidas.
- Se deberán verificar la integridad y disponibilidad de los respaldos.
- Se deberán realizar pruebas posteriores de restauración.
- La política podrá ajustarse conforme aumente el volumen de información.

### Validación

Se realizaron tres validaciones documentales:

- V01: cobertura de PostgreSQL, MongoDB y arquitectura distribuida.
- V02: consistencia de frecuencia, ubicación, conservación y objetivos de recuperación.
- V03: seguridad, protección de credenciales e integridad.

Las tres validaciones cumplen documentalmente con el alcance definido.

### Limitaciones

La decisión corresponde al diseño de la política de respaldos.

No se ejecutaron respaldos, restauraciones ni procesos automatizados durante DAT-22.

La estrategia 3-2-1 y los valores RPO y RTO constituyen objetivos que deberán comprobarse durante la implementación posterior.

### Trazabilidad

- Issue: #82 — DAT-22.
- Rama: `docs/dat22-politica-respaldos`.
- Documento técnico: `docs/ingenieria/politica_respaldos_dat22.md`.
- Bitácora IA: `docs/bitacora_ia.md`.

**Commit de documentación:** `bce0a74`.

**Pull Request:** #83.

## DEC-024 — Consolidación del esquema relacional PostgreSQL y reglas de integridad

**Fecha:** 27/11/2026

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)

**Materia:** Ingeniería de Datos I

**Issue:** #80

**Estado:** Implementada y validada localmente; pendiente de revisión e integración mediante el PR #90.

### Contexto

El esquema relacional inicial de PostgreSQL, desarrollado en el Issue #16, estaba compuesto por 18 tablas y ocho índices personalizados.

Durante el desarrollo de Python y Flutter se identificaron necesidades adicionales relacionadas con los foros, comentarios de productos en pedidos, reglas de negocio y coherencia de los datos.

También se identificaron validaciones pendientes que no podían garantizarse exclusivamente mediante claves primarias, claves foráneas y restricciones CHECK.

### Alternativas consideradas

1. Conservar el esquema inicial y realizar las validaciones exclusivamente desde la API.
2. Reconstruir completamente la base de datos, eliminando los objetos existentes.
3. Consolidar el esquema relacional mediante restricciones, funciones y triggers, proporcionando scripts independientes para instalaciones nuevas y migraciones.

### Decisión

Se seleccionó la alternativa 3.

Se actualizó el esquema relacional de PostgreSQL conservando las entidades principales, sus identificadores y relaciones, e incorporando los cambios necesarios para las funcionalidades del proyecto.

### Cambios implementados

- Sustitución de la tabla faq por foro, pregunta y respuesta.
- Consolidación de 20 tablas relacionales.
- Incorporación de comentario opcional de tipo TEXT en detalle_pedido.
- Límite de tres administradores por establecimiento.
- Validación de coherencia entre el campus del pedido y el establecimiento.
- Validación de pertenencia de los productos al menú correspondiente.
- Validación de coherencia entre el usuario del cargo pendiente y el propietario del pedido.
- Protección del usuario, campus y establecimiento originales del pedido.
- Protección de cambios de ubicación de cafeterías y establecimientos.
- Creación automática de un foro por establecimiento.
- Conservación de un único foro general.
- Validación del ámbito de las preguntas y protección de los foros.
- Incorporación de cinco índices personalizados para preguntas y respuestas.
- Conservación de los mecanismos de cálculo automático del total correspondientes a DAT-06, DAT-07 y DAT-08.

### Justificación

La incorporación de controles de integridad directamente en PostgreSQL permite rechazar determinadas operaciones inconsistentes, independientemente del cliente que origine la operación.

Se conserva id_campus en pedido por su utilidad como referencia para la distribución lógica por campus, controlando su coherencia con el establecimiento.

Se conserva id_usuario en cargo_pendiente para facilitar la identificación del usuario asociado al adeudo, verificando su correspondencia con el pedido.

La columna comentario permite almacenar instrucciones opcionales asociadas a cada línea del pedido.

La separación de los foros en tres entidades permite representar preguntas y respuestas de usuarios registrados sin utilizar la estructura anterior de preguntas frecuentes.

### Estrategia de instalación

Se definieron dos mecanismos:

- crear_bd.sql: instalación del esquema en una base de datos nueva y vacía.
- actualizar_esquema.sql: migración controlada del esquema anterior, conservando los registros existentes.

Los objetos correspondientes a DAT-07, DAT-06 y DAT-08 se mantienen en archivos independientes y se instalan respetando sus dependencias.

### Validación y resultados

Las pruebas se realizaron en PostgreSQL 18 mediante pgAdmin.

| Elemento | Resultado |
|---|---:|
| Tablas relacionales | 20 |
| Índices personalizados | 13 |
| Funciones | 13 |
| Procedimientos | 1 |
| Triggers | 13 |
| Campus iniciales | 3 |
| Roles iniciales | 3 |
| Foro general inicial | 1 |
| Pruebas en la base migrada | 10/10 |
| Pruebas en la base reconstruida | 10/10 |

Se comprobaron las dos modalidades de instalación mediante las bases cafeterias_uaa_dev y cafeterias_uaa_prueba_issue80.

Las pruebas utilizaron datos ficticios y fueron revertidas mediante ROLLBACK.

Se verificó adicionalmente que los 13 índices personalizados aparecen como válidos y disponibles en los catálogos de PostgreSQL.

### Consecuencias y limitaciones

- La API deberá respetar las restricciones implementadas y manejar las excepciones correspondientes.
- Los pagos continúan siendo exclusivamente simulados.
- La autorización de usuarios, administradores y respuestas de foros deberá aplicarse desde la API y mediante los permisos correspondientes.
- Se conserva id_campus_origen como atributo opcional de usuario por compatibilidad con el esquema existente. Su discrepancia con DEC-002 queda pendiente de revisión.
- Los controles sobre cambios de ubicación deberán revisarse con el equipo.
- No se declara un cumplimiento absoluto de tercera forma normal.
- No se automatiza todavía la generación de cargos pendientes ni todas las transiciones de estados de pedidos.
- Las pruebas funcionales locales no sustituyen las pruebas de concurrencia.
- Queda pendiente evaluar los planes de ejecución de los cinco índices nuevos mediante EXPLAIN ANALYZE.
- La integración efectiva con Python, Flutter y los nodos distribuidos deberá comprobarse posteriormente.

### Trazabilidad

**Issue:** #80.

**Rama:** feature/postgresql-foros.

**Implementación:**

- database/postgresql/crear_bd.sql
- database/postgresql/actualizar_esquema.sql
- database/postgresql/pruebas_esquema_actualizado.sql

**Documentación:**

- docs/ingenieria/modelo_relacional.md
- docs/ingenieria/normalizacion.md
- docs/ingenieria/integridad_postgresql.md
- docs/ingenieria/indices_postgresql.md
- docs/ingenieria/reconstruccion_postgresql.md
- docs/ingenieria/compatibilidad_esquema_postgresql.md
- docs/ingenieria/diagramas/modelo_relacional_cafeterias_uaa.svg

**Evidencias:** docs/ingenieria/evidencias_ingenieria/issue_80/ — nueve capturas PNG publicadas.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit de implementación y documentación:** c9b2c57.

**Pull Request:** #90 — pendiente de integración a main.

## DEC-025 — Restauración independiente y verificación funcional de respaldos

**Fecha:** 27/11/2026

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)

**Materia:** Ingeniería de Datos I

**Rúbrica:** DAT-23

**Issue:** #92

**Estado:** Implementada y validada localmente; PR #96 pendiente de integración.

### Contexto

En DAT-22, Issue #82 y DEC-023, se definió una política de respaldos lógicos completos para PostgreSQL y MongoDB.

DAT-23 requiere recuperar información desde un respaldo y verificar su integridad funcional mediante pruebas reproducibles.

### Alternativas consideradas

1. Eliminar las bases originales y restaurarlas desde un respaldo.
2. Restaurar los respaldos en bases independientes utilizando la infraestructura existente.
3. Crear infraestructura adicional dedicada exclusivamente a recuperación.

### Decisión

Se seleccionó la alternativa 2.

Se reutilizó PostgreSQL 18 local y el contenedor MongoDB existente del componente analítico de Python.

Los respaldos se restauraron en bases independientes, evitando eliminar o sobrescribir los datos originales.

### Implementación

PostgreSQL:

- Origen: cafeterias_uaa_dev.
- Destino: cafeterias_uaa_recovery_dat23.
- Respaldo en formato Custom mediante pgAdmin.
- Restauración mediante pg_restore desde pgAdmin.
- Comparación de objetos, registros y huellas de contenido.
- Reutilización de las pruebas funcionales del Issue #80.

MongoDB:

- Origen: cafeterias_uaa_prueba_dat23.
- Destino: cafeterias_uaa_recovery_dat23.
- Generación de 100 documentos sintéticos.
- Respaldo comprimido mediante mongodump.
- Restauración mediante mongorestore y reasignación de namespace.
- Comparación de documentos, índices, huellas y agregaciones.

Los archivos de respaldo se conservaron fuera del repositorio Git.

### Justificación

La restauración independiente permite verificar la recuperación sin interrumpir las bases utilizadas por las aplicaciones ni provocar pérdidas de información.

Se reutilizaron recursos y pruebas anteriores para reducir la duplicación de infraestructura y actividades.

### Resultados PostgreSQL

| Elemento | Resultado |
|---|---:|
| Tablas | 20 |
| Restricciones | 162 |
| Índices personalizados | 13 |
| Funciones | 13 |
| Procedimientos | 1 |
| Triggers | 13 |
| Registros recuperados | 7 |
| Pruebas funcionales | 10/10 |

Se calculó la huella SHA-256 del archivo de respaldo.

Las huellas MD5 visibles coincidieron entre ambas bases, aunque no se corroboraron los 32 caracteres completos.

### Resultados MongoDB

| Elemento | Resultado |
|---|---:|
| Documentos restaurados | 100 |
| Documentos fallidos | 0 |
| Índices recuperados | 3 |
| Tiempo de restauración | 1 segundo |
| Código de salida | 0 |

Se verificó la coincidencia de las huellas MD5 de los datos y SHA-256 del respaldo entre Windows y Docker.

Las agregaciones por campus conservaron los mismos resultados, con 100 eventos y un importe acumulado de 4250.

### Consecuencias y limitaciones

- Se conservan las bases originales y las configuraciones de las aplicaciones.
- No se implementaron respaldos programados.
- No se simularon pérdidas destructivas de información.
- No se verificó la recuperación integral de roles globales ni de todos los nodos distribuidos.
- No se acredita el cumplimiento integral de los objetivos RPO y RTO en producción.
- El tiempo exacto de restauración PostgreSQL no quedó registrado.
- Los scripts consolidados reproducen comandos utilizados manualmente, pero no fueron ejecutados de manera independiente.

### Trazabilidad

**Issue:** #92 — DAT-23.

**Antecedente:** Issue #82 — DAT-22, DEC-023.

**Rama:** feature/dat23-pruebas-restauracion.

**Implementación:**

- database/postgresql/respaldos_dat23/
- database/mongodb/respaldos_dat23/

**Documentación:** docs/ingenieria/acta_restauracion_dat23.md.

**Evidencias:** docs/ingenieria/evidencias_ingenieria/issue_92/ — 18 capturas PNG.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit de implementación:** 3f0449f.

**Pull Request:** #96.

## DEC-026 — Separación de cuentas y aplicación del mínimo privilegio

**Fecha:** 27/11/2026

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)

**Materia:** Ingeniería de Datos I

**Rúbrica:** DAT-24

**Issue:** #97

**Estado:** Implementada y validada localmente; PR #98 pendiente de integración.

### Contexto

El proyecto requiere separar las cuentas administrativas, las cuentas utilizadas por la API y las cuentas destinadas a lectura y analítica.

El componente Python ya disponía de una definición de cuentas y scripts de permisos para PostgreSQL, además de una cuenta de servicio MongoDB.

Durante el inventario inicial de PostgreSQL local se identificó únicamente la cuenta administrativa postgres entre los roles no predefinidos.

En MongoDB se identificaron una cuenta administrativa y una cuenta de servicio con acceso de lectura y escritura.

### Alternativas consideradas

1. Utilizar una cuenta administrativa para todas las operaciones.
2. Utilizar una única cuenta de servicio con permisos generales.
3. Separar las cuentas por responsabilidad y otorgar únicamente los privilegios necesarios.

### Decisión

Se seleccionó la alternativa 3.

Se conservaron los nombres y responsabilidades definidos por Python, reutilizando los scripts existentes y complementando los permisos de lectura y analítica.

Se mantuvo la distinción entre los roles funcionales de la aplicación y los roles propios de los motores de base de datos.

### Implementación PostgreSQL

| Cuenta | Responsabilidad |
|---|---|
| postgres | Administración del motor |
| cafeterias_api | Lectura del catálogo |
| cafeterias_auth | Autenticación y consulta de perfiles |
| cafeterias_pedidos | Registro y consulta de pedidos |
| cafeterias_writer | Administración del catálogo y cambios de estado |
| cafeterias_analitica | Consulta de vistas analíticas |

Las cinco cuentas nuevas se crearon sin los atributos SUPERUSER, CREATEDB, CREATEROLE, REPLICATION y BYPASSRLS.

Se aplicaron permisos específicos mediante GRANT y REVOKE, incluyendo restricciones por tabla y columna.

Se reutilizaron los siguientes scripts existentes:

- database/postgresql/seguridad/permisos_perfil_usuario.sql
- database/postgresql/seguridad/permisos_pedidos.sql
- database/postgresql/seguridad/permisos_estados_pedido.sql

Se crearon las vistas:

- analitica.resumen_pedidos_campus
- analitica.resumen_catalogo

Estas vistas permiten consultar estadísticas sin conceder acceso directo a los datos personales de los usuarios.

Se revocaron privilegios públicos sobre tablas, secuencias y ejecución de rutinas existentes en el esquema public, además del permiso CREATE sobre dicho esquema.

### Implementación MongoDB

Se reutilizó el contenedor cafeterias-analitica-mongodb-1.

| Cuenta | Rol | Alcance |
|---|---|---|
| mongo_root_local | root | Administración global |
| cafeterias_analitica | readWrite | cafeterias_uaa_analitica |
| cafeterias_mongo_lector | read | cafeterias_uaa_analitica |

Se conservaron las cuentas existentes y se creó únicamente una cuenta lectora.

La contraseña de la nueva cuenta se estableció mediante passwordPrompt(), evitando incorporarla al código fuente.

### Justificación

La separación de responsabilidades reduce la exposición de información sensible y limita las operaciones disponibles para cada componente.

La reutilización de cuentas y scripts existentes evita duplicar configuraciones y facilita la futura integración con Python y Flutter.

El acceso analítico mediante vistas y cuentas de solo lectura reduce el riesgo de modificaciones accidentales y accesos innecesarios.

### Resultados PostgreSQL

| Comprobación | Resultado |
|---|---:|
| Cuentas restringidas creadas | 5 |
| Comprobaciones API | 11/11 |
| Comprobaciones analíticas | 8/8 |
| Comprobaciones de rutinas | 3/3 |
| Total de comprobaciones | 22/22 |

Se verificaron operaciones autorizadas mediante SET ROLE y se comprobaron rechazos de operaciones no autorizadas mediante el código SQLSTATE 42501.

Las pruebas de modificación utilizaron condiciones que evitaron afectar registros existentes.

### Resultados MongoDB

- Autenticación de la cuenta lectora satisfactoria.
- Consulta de colecciones autorizada.
- Lectura autorizada sobre una colección vacía.
- Escritura denegada.
- Acceso a otra base de datos denegado.
- Conservación de cuentas y privilegios existentes.

### Consecuencias y limitaciones

- Las cuentas API no necesitan privilegios administrativos del motor.
- El acceso analítico se mantiene separado de las operaciones de escritura.
- Los roles del motor no sustituyen las comprobaciones de autorización de la API.
- No se comprobó la autenticación independiente de las cinco cuentas PostgreSQL.
- No se verificó la integración completa con FastAPI.
- No se probaron inserciones reales de pedidos con todos los triggers bajo los nuevos permisos.
- No se realizó una auditoría exhaustiva de privilegios heredados ni de objetos futuros.
- No se comprobaron los permisos en todos los nodos distribuidos.
- Los scripts consolidados no fueron ejecutados independientemente.
- No se acredita revisión independiente de otra integrante.
- El cifrado y enmascaramiento se abordarán en las actividades correspondientes.

### Trazabilidad

**Issue:** #97 — DAT-24.

**Rama:** feature/dat24-roles-privilegios.

**Implementación:**

- database/postgresql/seguridad/roles_privilegios_dat24.sql
- database/postgresql/seguridad/pruebas_privilegios_dat24.sql
- database/mongodb/seguridad/roles_privilegios_dat24.js

**Documentación:** docs/ingenieria/roles_privilegios_dat24.md.

**Evidencias:** docs/ingenieria/evidencias_ingenieria/issue_97/ — 35 capturas PNG.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit de implementación MongoDB:** ccf4277.

**Pull Request:** #98.

## DEC-027 — Cifrado TLS de conexiones y replicación PostgreSQL

**Fecha:** 27/11/2026

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)

**Materia:** Ingeniería de Datos I

**Rúbrica:** DAT-25

**Issue:** #99

**Estado:** Implementada y validada localmente; PR #102 pendiente de integración.

### Contexto

El proyecto requiere proteger los datos relacionales durante su transmisión entre servicios y nodos de bases de datos.

En DAT-17 se implementó un laboratorio PostgreSQL con replicación física asíncrona entre un primario y una réplica.

La autenticación mediante SCRAM-SHA-256 permitía verificar las credenciales, pero no garantizaba el cifrado completo del tráfico.

Durante el diagnóstico inicial se confirmó que SSL estaba deshabilitado y que la conexión de replicación no estaba cifrada.

### Alternativas consideradas

1. Mantener únicamente la autenticación SCRAM-SHA-256.
2. Proteger las conexiones mediante túneles externos.
3. Implementar TLS nativo de PostgreSQL con verificación de identidad y restricciones de conexiones sin cifrado.

### Decisión

Se seleccionó la alternativa 3.

Se reutilizó la infraestructura existente de DAT-17, evitando reconstruir los nodos, eliminar volúmenes o modificar la base principal de desarrollo.

Se habilitó TLS en el nodo primario y se configuraron las conexiones de cliente y replicación mediante sslmode=verify-full.

### Infraestructura utilizada

| Elemento | Identificación |
|---|---|
| Motor | PostgreSQL 18.7 |
| Primario | cafeterias-dat17-n1 |
| Réplica | cafeterias-dat17-n1r |
| Base de datos | dat17_lab |
| Red | cafeterias-uaa-dat17_red_dat17 |
| Replicación | Física asíncrona |
| Cliente adicional | Python 3.12 y Psycopg 3.3.9 |

### Implementación

Se respaldaron los archivos de configuración originales de ambos nodos.

Se generó un certificado autofirmado exclusivo para el laboratorio con las siguientes características:

| Característica | Valor |
|---|---|
| Algoritmo de llave | RSA |
| Longitud de llave | 3072 bits |
| Firma | SHA-256 |
| Identidad | CN=n1 |
| Nombre alternativo | DNS:n1 |
| Vigencia | 365 días |
| Permisos de llave privada | 600 |
| Permisos de certificado | 644 |
| Versión mínima TLS | TLS 1.2 |

Se habilitó SSL en el primario mediante ALTER SYSTEM.

Se distribuyó únicamente el certificado público a la réplica y al cliente temporal Python.

La conexión de replicación se configuró mediante primary_conninfo, incorporando los parámetros sslmode=verify-full y sslrootcert, conservando los parámetros de conexión existentes.

Se agregaron reglas hostnossl de rechazo al inicio de pg_hba.conf para impedir conexiones TCP sin TLS al primario.

Se conservaron los mecanismos de autenticación existentes.

### Justificación

TLS permite proteger la confidencialidad e integridad de la información transmitida entre los servicios y los nodos PostgreSQL.

El modo verify-full permite verificar tanto la confianza en el certificado como la identidad del servidor.

La reutilización del laboratorio DAT-17 permite comprobar el cifrado de replicación sin duplicar infraestructura.

### Resultados

| Comprobación | Resultado |
|---|---|
| SSL inicial | Desactivado |
| SSL final en primario | Activado |
| Protocolo negociado | TLSv1.3 |
| Algoritmo | TLS_AES_256_GCM_SHA384 |
| Longitud de clave simétrica | 256 bits |
| Verificación de identidad | verify-full |
| Conexión TCP sin TLS | Denegada |
| Estado de replicación | streaming |
| Tipo de replicación | async |
| Replicación cifrada | Satisfactoria |
| Propagación de datos | Satisfactoria |
| Conexión Python/Psycopg | Satisfactoria |

### Pruebas esenciales

| ID | Prueba | Resultado |
|---|---|---|
| P01 | Diagnóstico inicial | Satisfactoria |
| P02 | Certificados y configuración TLS | Satisfactoria |
| P03 | Conexión cifrada de cliente | Satisfactoria |
| P04 | Rechazo de conexiones sin TLS | Satisfactoria |
| P05 | Replicación cifrada | Satisfactoria |
| P06 | Integridad funcional de la replicación | Satisfactoria |

Se creó la tabla prueba_tls_dat25 y se insertó un registro de prueba en el primario.

Se comprobó la aparición del mismo registro en la réplica, manteniendo los roles originales de ambos nodos.

La conexión adicional mediante Python/Psycopg devolvió:

(True, 'TLSv1.3', 'TLS_AES_256_GCM_SHA384', 256)

### Seguridad y conservación

- No se publicaron certificados, llaves privadas ni credenciales.
- No se modificaron las contraseñas existentes.
- No se eliminaron contenedores ni volúmenes.
- No se reconstruyó la réplica.
- No se modificó la base cafeterias_uaa_dev.
- Se conservaron respaldos privados de las configuraciones originales.

### Consecuencias y limitaciones

- Se exige TLS en las conexiones TCP entrantes al primario del laboratorio.
- La réplica se conecta al primario mediante TLS.
- No se habilitó SSL para conexiones entrantes a la réplica.
- Se conservaron las reglas de autenticación locales existentes.
- No se comprobó el cifrado en todos los nodos distribuidos del proyecto.
- No se verificó la integración completa con FastAPI.
- No se realizaron pruebas negativas específicas de identidad del certificado ni de replicación sin TLS por separado.
- No se comprobó la rotación, revocación ni persistencia de la configuración después de reinicios.
- Se utilizó un certificado autofirmado de laboratorio.
- Los scripts consolidados no fueron ejecutados independientemente.
- No incluye TLS para MongoDB ni cifrado en reposo.
- No se acredita una configuración integral de producción.

### Trazabilidad

**Issue:** #99 — DAT-25.

**Antecedente:** Issue #66 — DAT-17.

**Rama:** feature/dat25-cifrado-transito.

**Implementación:**

- database/postgresql/cifrado_transito_dat25/README.md
- database/postgresql/cifrado_transito_dat25/configurar_primario.sql
- database/postgresql/cifrado_transito_dat25/configurar_replica.sql
- database/postgresql/cifrado_transito_dat25/verificar_tls.sql
- database/postgresql/cifrado_transito_dat25/prueba_cliente_tls.py

**Documentación:** docs/ingenieria/cifrado_transito_dat25.md.

**Evidencias:** docs/ingenieria/evidencias_ingenieria/issue_99/ — 33 capturas PNG.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit de referencia:** db1e3da.

**Pull Request:** #102.

## DEC-028 — Cifrado de datos en reposo mediante LUKS2

**Fecha:** 27/11/2026

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)

**Materia:** Ingeniería de Datos I

**Rúbrica:** DAT-26

**Issue:** #103

**Estado:** Implementada y validada localmente; PR #104 pendiente de integración.

### Contexto

El proyecto requiere establecer y probar mecanismos de cifrado de datos o volúmenes para proteger la información almacenada.

DAT-25 permitió demostrar el cifrado de conexiones PostgreSQL mediante TLS. Sin embargo, este mecanismo no protege por sí mismo los archivos almacenados en disco.

La infraestructura local utiliza PostgreSQL y MongoDB mediante Docker Desktop sobre Windows 11 Home Single Language y Ubuntu en WSL 2.

Durante el diagnóstico no fue posible determinar el estado de BitLocker debido a la falta de permisos administrativos.

### Alternativas consideradas

1. Cifrado de almacenamiento mediante BitLocker.
2. Cifrado de campos específicos mediante mecanismos de los motores de bases de datos.
3. Cifrado de almacenamiento mediante LUKS2 y dm-crypt en Ubuntu.

### Decisión

Se seleccionó la alternativa 3.

Se implementó un disco virtual independiente de 2 GiB mediante LUKS2, utilizando cryptsetup y el módulo dm-crypt de Linux.

Sobre el almacenamiento cifrado se creó un sistema de archivos EXT4, utilizado mediante bind mounts por contenedores exclusivos de PostgreSQL y MongoDB.

La implementación se realizó en un laboratorio independiente para evitar modificaciones sobre los datos y volúmenes existentes del proyecto.

### Justificación

LUKS2 permite proteger los archivos almacenados mediante cifrado a nivel de dispositivo, independientemente del motor de base de datos.

La utilización de un almacenamiento compartido cifrado permite comprobar el mismo mecanismo de protección para PostgreSQL y MongoDB sin depender de funcionalidades exclusivas de ediciones comerciales.

El disco virtual independiente facilita las pruebas de bloqueo, desbloqueo y recuperación sin modificar los discos físicos del equipo.

### Infraestructura utilizada

| Componente | Identificación |
|---|---|
| Sistema operativo | Windows 11 Home Single Language |
| Distribución Linux | Ubuntu 24.04.2 LTS |
| WSL | 2 |
| Kernel | 6.6.87.1-microsoft-standard-WSL2 |
| Docker | 28.1.1 |
| Cryptsetup | 2.7.0 |
| PostgreSQL | 18.7 |
| MongoDB | 8.0.38 |
| Disco virtual | dat26_disco.img |
| Capacidad | 2 GiB |
| Sistema de archivos | EXT4 |
| Dispositivo cifrado | /dev/mapper/dat26_cifrado |
| Montaje inicial | /mnt/dat26_cifrado |
| Montaje de recuperación | /mnt/dat26_recuperado |

### Configuración del cifrado

| Característica | Valor |
|---|---|
| Formato | LUKS2 |
| Algoritmo | AES-XTS |
| Modo | aes-xts-plain64 |
| Tamaño total de clave XTS | 512 bits |
| Derivación de contraseña | Argon2id |
| Tamaño de sector | 4096 bytes |

El tamaño de clave XTS corresponde a dos claves AES de 256 bits.

Se estableció una contraseña exclusiva para el almacenamiento cifrado, independiente de las credenciales de los motores de bases de datos.

### Implementación

Se verificó la disponibilidad del módulo dm-crypt en WSL 2.

Se instaló cryptsetup mediante paquetes descargados desde Windows debido a problemas de conectividad de Ubuntu.

Se creó el archivo dat26_disco.img fuera del repositorio Git.

Se configuró LUKS2, se desbloqueó el dispositivo y se creó un sistema de archivos EXT4.

Se verificó que Docker pudiera acceder directamente al almacenamiento cifrado.

Se crearon los siguientes contenedores:

- cafeterias-dat26-postgresql.
- cafeterias-dat26-mongodb.

Se configuraron sin acceso a redes externas y sin publicar puertos.

Los directorios de almacenamiento utilizados fueron:

| Motor | Directorio |
|---|---|
| PostgreSQL | /var/lib/postgresql |
| MongoDB | /data/db |
| MongoDB configuración | /data/configdb |

Se comprobó mediante df -hT que los directorios utilizaban el dispositivo cifrado y el sistema de archivos EXT4.

### Pruebas esenciales

| ID | Prueba | Resultado |
|---|---|---|
| P01 | Diagnóstico de infraestructura | Satisfactoria |
| P02 | Configuración LUKS2 | Satisfactoria |
| P03 | Almacenamiento de datos | Satisfactoria |
| P04 | Protección en reposo | Satisfactoria |
| P05 | Recuperación autorizada | Satisfactoria tras corregir los montajes |
| P06 | Verificación de integridad | Satisfactoria |

Resultado general: 6/6 pruebas esenciales satisfactorias.

### Datos de prueba

Se generaron tres registros ficticios en PostgreSQL y tres documentos ficticios en MongoDB.

Se calcularon hashes iniciales para comparar la información antes y después del bloqueo.

Se detuvieron ambos motores, se desmontó el almacenamiento y se cerró el dispositivo LUKS.

Se comprobó que el dispositivo permaneciera inactivo y que una contraseña incorrecta fuera rechazada.

Posteriormente se desbloqueó el almacenamiento utilizando la contraseña correcta.

### Incidentes y resolución

#### Incidente 1 — Conectividad de Ubuntu

Ubuntu presentó problemas de conexión con los repositorios de paquetes.

Se comprobó que Windows podía acceder al repositorio.

Los paquetes necesarios para cryptsetup se descargaron desde Windows y se instalaron localmente en Ubuntu.

No se modificaron las configuraciones de DNS, firewall o red.

#### Incidente 2 — Montajes persistentes de Docker Desktop

Después de detener los contenedores y desmontar la ruta principal, el dispositivo cifrado permaneció ocupado.

Mediante findmnt y dmsetup se identificaron cuatro montajes internos de Docker Desktop correspondientes exclusivamente a DAT-26.

Se liberaron estos montajes sin reiniciar Docker Desktop ni WSL.

Se comprobó que el contador de apertura llegara a cero y que el dispositivo LUKS quedara inactivo.

#### Incidente 3 — Recuperación incorrecta de montajes

Después de desbloquear nuevamente el almacenamiento, los contenedores originales utilizaron almacenamiento temporal TMPFS en lugar del dispositivo cifrado.

PostgreSQL inicializó una base vacía y no encontró la tabla original.

Se detuvieron los contenedores y se comprobó que los archivos originales permanecían dentro del almacenamiento cifrado.

Se creó una ruta alternativa mediante bind mount:

/mnt/dat26_recuperado

Se crearon dos contenedores de recuperación:

- cafeterias-dat26-postgresql-rec.
- cafeterias-dat26-mongodb-rec.

Se verificó que ambos utilizaran nuevamente el dispositivo cifrado LUKS2 y el sistema de archivos EXT4.

Los datos originales se recuperaron sin volver a insertar registros.

### Resultados de integridad

| Comprobación | Inicial | Final | Resultado |
|---|---|---|---|
| Registros PostgreSQL | 3 | 3 | Coincidente |
| Documentos MongoDB | 3 | 3 | Coincidente |
| SHA-256 PostgreSQL | Calculado | Calculado | Coincidente |
| Hash de colección MongoDB | Calculado | Calculado | Coincidente |
| MD5 de dbHash | Calculado | Calculado | Coincidente |
| UUID de colección MongoDB | Original | Recuperado | Coincidente |

SHA-256 PostgreSQL inicial y final:

3a712cfb55790db7dd4f5f8ad032c588698bf31f2d3f78220de6ae904c6982ae

Hash de colección MongoDB inicial y final:

f029c801c40cd1b58e0708d5b8e5081d

MD5 de dbHash inicial y final:

2b73a4c898f21d9684eeaf5688d5d406

UUID original y recuperado de la colección MongoDB:

83ef9967-12d6-4cb4-a0b2-2bc9070b5124

Los hashes permitieron comprobar la coincidencia de los datos de prueba recuperados.

No constituyen por sí mismos un mecanismo de cifrado ni una verificación de integridad criptográfica de todo el volumen.

### Seguridad y conservación

- No se publicaron contraseñas ni claves de cifrado.
- No se publicó el archivo del disco virtual.
- Se utilizaron exclusivamente datos ficticios.
- No se formatearon discos físicos.
- No se modificaron los volúmenes anteriores del proyecto.
- No se publicaron puertos de los contenedores DAT-26.
- No se reinició Docker Desktop ni WSL durante la resolución de los incidentes.
- Se conservaron los datos originales sin reinserción.
- Se ocultaron los valores salt y digest de la evidencia del encabezado LUKS.

### Consecuencias y limitaciones

- El cifrado protege el almacenamiento del laboratorio mientras se encuentra bloqueado.
- Los datos pueden ser consultados por procesos autorizados mientras el almacenamiento está desbloqueado.
- AES-XTS no proporciona autenticación criptográfica de todo el volumen.
- No se migraron ni cifraron los volúmenes anteriores de PostgreSQL o MongoDB.
- No se verificó el estado de BitLocker.
- No se comprobó el cifrado de swap, respaldos externos ni metadatos de Docker.
- No se verificó la persistencia después de un reinicio completo.
- No se realizaron ciclos adicionales de bloqueo y recuperación.
- Las credenciales iniciales permanecen en los metadatos locales de Docker.
- No se conservaron capturas de la descarga, verificación de hashes de paquetes ni carga del módulo dm-crypt.
- Los scripts consolidados no se ejecutaron independientemente.
- Al finalizar las pruebas, el almacenamiento permaneció desbloqueado y los contenedores de recuperación activos.
- No se acredita una revisión independiente de otra integrante.
- No se acredita una configuración integral de producción.

### Trazabilidad

**Issue:** #103 — DAT-26.

**Antecedente:** Issue #99 — DAT-25.

**Rama:** feature/dat26-cifrado-reposo.

**Implementación:**

- database/seguridad/cifrado_reposo_dat26/README.md
- database/seguridad/cifrado_reposo_dat26/datos_postgresql.sql
- database/seguridad/cifrado_reposo_dat26/verificar_postgresql.sql
- database/seguridad/cifrado_reposo_dat26/datos_mongodb.js
- database/seguridad/cifrado_reposo_dat26/verificar_mongodb.js

**Documentación:** docs/ingenieria/cifrado_reposo_dat26.md.

**Evidencias:** docs/ingenieria/evidencias_ingenieria/issue_103/ — 46 capturas PNG.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit de implementación:** 552be40.

**Pull Request:** #104.

## DEC-029 — Enmascaramiento de datos personales mediante vistas protegidas

**Fecha:** 29/11/2026

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)

**Materia:** Ingeniería de Datos I

**Rúbrica:** DAT-27

**Issue:** #106

**Estado:** Implementada y validada localmente; PR #109 pendiente de integración.

### Contexto

El proyecto requiere proteger los datos personales utilizados en consultas, pruebas y procesos analíticos.

DAT-24 permitió establecer una separación de cuentas y privilegios en PostgreSQL y MongoDB.

DAT-25 y DAT-26 permitieron demostrar mecanismos de cifrado en tránsito y en reposo, respectivamente.

Sin embargo, estos mecanismos no impiden por sí mismos que un usuario autorizado consulte información personal innecesaria.

Se revisó el modelo relacional vigente para identificar los campos que requieren protección y se evaluó la implementación de mecanismos de enmascaramiento sin modificar los datos originales.

### Identificación de información sensible

| Campo | Clasificación | Tratamiento |
|---|---|---|
| id_usuario | Identificador | Excluir de la vista |
| nombre | Dato personal | Enmascarar |
| correo | Dato personal | Enmascarar |
| password_hash | Información de autenticación | Excluir de la vista |
| campus | Información analítica | Conservar |
| Matrícula | No presente en el modelo revisado | No aplica |

No se agregó una columna de matrícula porque no forma parte del modelo relacional vigente revisado.

### Alternativas consideradas

1. Modificar directamente los datos personales originales.
2. Generar identificadores seudónimos.
3. Implementar vistas enmascaradas con restricciones de acceso y datos sintéticos.

### Decisión

Se seleccionó la alternativa 3.

Se implementaron vistas protegidas en PostgreSQL y MongoDB que muestran únicamente la primera letra de los nombres y correos, seguida de asteriscos.

Se excluyeron los identificadores originales y los campos de autenticación.

Se conservó el campus para permitir consultas estadísticas.

Se utilizaron estructuras independientes de laboratorio para evitar modificaciones sobre los usuarios originales del proyecto.

### Justificación

Las vistas protegidas permiten separar los datos originales de la información disponible para consultas analíticas.

El enmascaramiento reduce la exposición directa de información personal sin modificar los registros almacenados.

La aplicación del principio de mínimo privilegio impide que las cuentas restringidas consulten directamente los datos originales.

El uso de información sintética permite realizar pruebas reproducibles sin exponer información personal real.

### Infraestructura utilizada

| Componente | Identificación |
|---|---|
| PostgreSQL | 18 |
| Base PostgreSQL | cafeterias_uaa_dev |
| Esquema de pruebas | dat27_lab |
| Rol PostgreSQL | cafeterias_analitica |
| MongoDB | 8.0.38 |
| Contenedor MongoDB | cafeterias-analitica-mongodb-1 |
| Base MongoDB | cafeterias_dat27_lab |
| Rol MongoDB | lector_protegido_dat27 |
| Usuario MongoDB | cafeterias_dat27_lector |

### Datos sintéticos

Se generaron tres registros PostgreSQL y tres documentos MongoDB.

Se utilizaron nombres ficticios y correos pertenecientes al dominio reservado example.com.

Los valores HASH_FICTICIO utilizados en PostgreSQL son marcadores de prueba, no hashes válidos de autenticación.

### Ejemplo de enmascaramiento

| Campo | Original sintético | Información protegida |
|---|---|---|
| Nombre | Ana Prueba | A***** |
| Correo | ana.prueba@example.com | a*****@***** |
| Campus | Central | Central |
| Identificador | UUID o _id | Excluido |
| Hash de autenticación | HASH_FICTICIO_01 | Excluido |

La información original permaneció almacenada sin modificaciones.

### Implementación PostgreSQL

Se creó el esquema independiente dat27_lab.

Se implementaron los siguientes objetos:

- dat27_lab.usuarios_sinteticos.
- dat27_lab.usuarios_protegidos.

Se reutilizó el rol cafeterias_analitica implementado en DAT-24.

Se revocaron los privilegios sobre las estructuras de prueba y se concedieron exclusivamente los permisos necesarios para acceder al esquema y consultar la vista protegida.

### Matriz de privilegios PostgreSQL

| Privilegio | Resultado |
|---|---|
| USAGE sobre dat27_lab | Autorizado |
| SELECT sobre usuarios_protegidos | Autorizado |
| SELECT sobre usuarios_sinteticos | Denegado |
| UPDATE sobre usuarios_sinteticos | Denegado |
| SELECT sobre password_hash | Denegado |

Las pruebas se realizaron mediante SET ROLE y RESET ROLE.

### Implementación MongoDB

Se comprobó que la base cafeterias_uaa_analitica no contenía colecciones durante el diagnóstico.

Se creó una base independiente denominada cafeterias_dat27_lab.

Se implementaron los siguientes objetos:

- usuarios_sinteticos.
- usuarios_protegidos.

La vista protegida se creó mediante un pipeline de agregación.

Se creó el rol lector_protegido_dat27 con la acción find exclusivamente sobre la vista protegida.

Se creó la cuenta cafeterias_dat27_lector, utilizando una contraseña introducida de forma interactiva.

No se modificaron las cuentas existentes ni sus credenciales.

### Matriz de privilegios MongoDB

| Operación | Resultado |
|---|---|
| Autenticación del lector | Satisfactoria |
| Agregación sobre la vista protegida | Autorizada |
| Lectura de documentos originales | Denegada |
| Modificación de documentos originales | Denegada |

### Pruebas esenciales

| ID | Prueba | Resultado |
|---|---|---|
| P01 | Identificación de datos personales | Satisfactoria |
| P02 | Generación de datos sintéticos | Satisfactoria |
| P03 | Enmascaramiento PostgreSQL | Satisfactoria |
| P04 | Restricciones PostgreSQL | Satisfactoria |
| P05 | Protección MongoDB | Satisfactoria |
| P06 | Integridad y utilidad analítica | Satisfactoria |

Resultado general: 6/6 grupos de pruebas satisfactorios.

### Pruebas negativas

| Motor | Operación | Resultado |
|---|---|---|
| PostgreSQL | Lectura de tabla original | SQLSTATE 42501 |
| PostgreSQL | Lectura de correo original | SQLSTATE 42501 |
| PostgreSQL | Lectura de password_hash | SQLSTATE 42501 |
| PostgreSQL | Modificación de datos originales | SQLSTATE 42501 |
| MongoDB | Lectura de documentos originales | Unauthorized |
| MongoDB | Modificación de documentos originales | Unauthorized |

Se rechazaron seis operaciones no autorizadas.

Las pruebas de escritura utilizaron condiciones que evitaban modificar registros existentes accidentalmente.

### Utilidad analítica

Se realizaron consultas de agrupación por campus utilizando exclusivamente las vistas protegidas.

| Campus | Total de usuarios sintéticos por motor |
|---|---:|
| Central | 1 |
| Posta Zootecnica | 1 |
| Sur | 1 |

Se comprobó que la información protegida conserva utilidad para consultas estadísticas sin requerir nombres ni correos completos.

### Integridad de los datos

| Comprobación | Inicial | Final | Resultado |
|---|---|---|---|
| Registros PostgreSQL | 3 | 3 | Coincidente |
| SHA-256 PostgreSQL | Calculado | Calculado | Coincidente |
| Documentos MongoDB | 3 | 3 | Coincidente |
| Hash de colección MongoDB | Calculado | Calculado | Coincidente |
| MD5 de dbHash | Calculado | Calculado | Coincidente |
| UUID de colección MongoDB | Original | Original | Coincidente |
| Registros public.usuario | 0 | 0 | Sin cambios |

Hash inicial y final de la colección MongoDB:

4499e4aaf753030dbdd8b96c322fdcba

MD5 inicial y final de dbHash:

917d4b56ec56d4ed2057074e4ac955e9

UUID de la colección MongoDB:

42a03f5c-38dd-4ade-9317-c7dc565290d4

Los hashes permiten comprobar la coincidencia de los datos de prueba originales.

No constituyen un mecanismo de cifrado ni garantizan anonimización.

### Incidente de autenticación MongoDB

Durante el diagnóstico se presentaron dos intentos fallidos de autenticación administrativa.

El acceso se recuperó utilizando las variables de entorno existentes del contenedor.

No se modificaron contraseñas ni se reconstruyó el contenedor.

### Seguridad y conservación

- Se utilizaron exclusivamente datos sintéticos.
- No se publicaron contraseñas ni secretos.
- No se utilizaron hashes reales de autenticación como datos de prueba.
- No se modificaron los usuarios originales.
- No se realizaron escrituras sobre public.usuario.
- No se modificaron las credenciales existentes.
- Se conservaron los permisos de servicio fuera de las estructuras de prueba.
- Se restringió el acceso directo a los datos sintéticos originales.
- Se excluyeron los identificadores y campos de autenticación de las vistas.
- Se conservaron los datos originales en ambos motores.

### Consecuencias y limitaciones

- El enmascaramiento se implementó sobre estructuras sintéticas de laboratorio.
- No se aplicó directamente sobre todas las tablas, colecciones o nodos del proyecto.
- Se implementó enmascaramiento, no seudonimización.
- Las iniciales y el campus pueden permitir inferencias sobre la identidad.
- No se garantiza anonimización irreversible.
- PostgreSQL utilizó SET ROLE, por lo que no se verificó autenticación independiente.
- MongoDB sí verificó autenticación real del lector restringido.
- No se comprobó la integración completa con FastAPI.
- No se verificó el acceso de todos los roles de aplicación.
- No se realizó una auditoría exhaustiva de exposición indirecta de metadatos.
- No se conservó una captura específica de find sobre la vista MongoDB con el lector restringido, aunque su agregación autorizada sí está documentada.
- Las capturas del diagnóstico PostgreSQL no muestran individualmente todas las consultas de columnas y atributos de roles.
- La ausencia de colecciones analíticas originales se registró mediante salida de terminal.
- Los scripts consolidados no se ejecutaron independientemente.
- No se acredita una revisión independiente de otra integrante.
- El mecanismo no sustituye el cifrado en tránsito, el cifrado en reposo ni la autorización de la API.

### Trazabilidad

**Issue:** #106 — DAT-27.

**Antecedentes:**

- Issue #97 — DAT-24.
- Issue #99 — DAT-25.
- Issue #103 — DAT-26.

**Rama:** feature/dat27-enmascaramiento-datos.

**Implementación:**

- database/postgresql/seguridad/enmascaramiento_dat27.sql
- database/postgresql/seguridad/pruebas_enmascaramiento_dat27.sql
- database/mongodb/seguridad/enmascaramiento_dat27.js
- database/mongodb/seguridad/pruebas_enmascaramiento_dat27.js

**Documentación:** docs/ingenieria/enmascaramiento_dat27.md.

**Evidencias:** docs/ingenieria/evidencias_ingenieria/issue_106/ — 36 capturas PNG.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit de implementación:** 11d09ca.

**Pull Request:** #109.

## DEC-030 — Carga, distribución y replicación de datos sintéticos de volumen significativo

**Fecha:** 29/11/2026

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)

**Materia:** Ingeniería de Datos I

**Rúbrica:** DAT-30

**Issue:** #110

**Estado:** Implementada y validada localmente; PR #111 pendiente de integración.

### Contexto

El proyecto requiere comprobar el comportamiento de la infraestructura de bases de datos distribuida mediante la carga de un volumen significativo de información sintética.

Las implementaciones anteriores permitieron comprobar la fragmentación horizontal, replicación física, pérdida de nodos, particiones de red y resincronización PostgreSQL mediante conjuntos pequeños de datos.

La actividad PY-36, correspondiente al Issue #6 y PR #13, proporcionó un generador reproducible de eventos sintéticos desarrollado en Python.

Se identificó la posibilidad de reutilizar dicho generador y la infraestructura Docker existente para realizar pruebas de carga con 100 000 eventos.

### Alternativas consideradas

1. Desarrollar un nuevo generador de datos sintéticos.
2. Generar registros directamente mediante instrucciones SQL.
3. Reutilizar el generador Python y adaptar el dataset a los tres campus.
4. Crear infraestructura de bases de datos completamente nueva.
5. Reutilizar los laboratorios existentes de fragmentación, replicación y analítica.

### Decisión

Se seleccionó la reutilización del generador Python correspondiente a PY-36, adaptando su distribución a los tres campus del proyecto sin modificar el código versionado de Python.

Se reutilizaron las instancias PostgreSQL del laboratorio de fragmentación, el primario y réplica del laboratorio DAT-17 y la instancia MongoDB utilizada para analítica.

Se crearon estructuras independientes de prueba para evitar interferencias con los datos de actividades anteriores.

Se seleccionó COPY para la carga masiva PostgreSQL y mongoimport con tipos explícitos para la carga documental MongoDB.

### Justificación

La reutilización del generador Python permite mantener la trazabilidad entre las actividades de programación e ingeniería de datos.

El uso de una semilla reproducible permite regenerar el conjunto de eventos.

La adaptación a tres campus permite comprobar la distribución conforme a la arquitectura del proyecto.

La reutilización de infraestructura existente evita crear contenedores y volúmenes innecesarios.

La separación de estructuras de prueba permite conservar los datos originales.

Los mecanismos de importación masiva permiten procesar grandes cantidades de registros sin ejecutar individualmente 100 000 instrucciones INSERT.

### Infraestructura utilizada

| Componente | Identificación |
|---|---|
| Python | 3.13.15 |
| PostgreSQL | 18 |
| MongoDB | 8.0.38 |
| Semilla | 2026 |
| Generador Python | backend/scripts/generar_datos_sinteticos.py |
| Esquema PostgreSQL | dat30_lab |
| Base MongoDB | cafeterias_dat30_lab |
| Colección MongoDB | eventos_sinteticos |
| Topología MongoDB | Standalone |

### Nodos utilizados

| Laboratorio | Nodo | Contenedor |
|---|---|---|
| Fragmentación | N0 | cafeterias-dat11-n0 |
| Fragmentación | N1 | cafeterias-dat11-n1 |
| Fragmentación | N2 | cafeterias-dat11-n2 |
| Fragmentación | N3 | cafeterias-dat11-n3 |
| Replicación | N1 | cafeterias-dat17-n1 |
| Replicación | N1-R | cafeterias-dat17-n1r |
| Analítica documental | MongoDB | cafeterias-analitica-mongodb-1 |

Los laboratorios de fragmentación y replicación son independientes.

### Generación de datos sintéticos

Se reutilizó el generador original de Python para producir 100 000 eventos sintéticos con semilla 2026.

El generador original contempla dos campus de demostración.

Se conservó el archivo original y se implementó una adaptación determinista para distribuir los eventos entre los tres campus universitarios.

No se modificó el generador versionado de Python.

| Métrica | Resultado |
|---|---:|
| Eventos originales | 100000 |
| Eventos adaptados | 100000 |
| Campus originales de demostración | 2 |
| Campus del dataset adaptado | 3 |
| Identificadores únicos | 100000 |
| Duplicados | 0 |
| Tiempo de generación original | 0.755 s |
| Tiempo de generación y adaptación | 1.085 s |
| Tamaño CSV original | 6150735 bytes |
| Tamaño CSV adaptado | 6150735 bytes |

SHA-256 del CSV original:

F13EEBAF42B40A407FF087DC98623BA1907ECDD8213CF6794D845A308167F940

El SHA-256 del archivo adaptado se encuentra documentado en las evidencias 07 y 09.

### Estructura de los eventos

| Campo | Descripción |
|---|---|
| id_evento | Identificador único del evento |
| fecha_hora_utc | Fecha y hora del evento |
| id_campus | Identificador sintético del campus |
| id_establecimiento | Identificador sintético del establecimiento |
| id_producto | Identificador sintético del producto |
| tipo_evento | Tipo de consulta |
| duracion_ms | Duración de la consulta |
| resultado | Resultado de la consulta |

Los eventos corresponden a consultas sintéticas y no representan pedidos reales.

Los identificadores de establecimientos y productos no corresponden necesariamente a las claves del catálogo de producción.

### Distribución por campus

| Identificador | Campus de laboratorio | Eventos |
|---|---|---:|
| 1 | Campus Central | 33334 |
| 2 | Posta Zootécnica | 33333 |
| 3 | Campus Sur | 33333 |
| Total | | 100000 |

### Implementación PostgreSQL

Se creó el esquema independiente dat30_lab.

Se implementó la tabla eventos_sinteticos con ocho campos y una clave primaria sobre id_evento.

Se establecieron restricciones para:

- Identificadores de campus válidos.
- Tipos de eventos permitidos.
- Duraciones entre 20 y 3000 milisegundos.
- Resultados ok y error.
- Identificadores únicos.
- Correspondencia entre campus y fragmento.

Se utilizó COPY para importar los archivos CSV.

### Fragmentación horizontal

Se reutilizaron cuatro instancias PostgreSQL independientes.

N0 contiene una copia completa de referencia.

N1, N2 y N3 contienen exclusivamente los eventos del campus correspondiente.

| Nodo | Campus 1 | Campus 2 | Campus 3 | Total |
|---|---:|---:|---:|---:|
| N0 | 33334 | 33333 | 33333 | 100000 |
| N1 | 33334 | 0 | 0 | 33334 |
| N2 | 0 | 33333 | 0 | 33333 |
| N3 | 0 | 0 | 33333 | 33333 |

La suma de los tres fragmentos corresponde a 100 000 eventos.

La copia completa de N0 no representa otros 100 000 eventos independientes.

Se verificó la coincidencia de los hashes MD5 del contenido de cada fragmento con los registros correspondientes de N0.

### Prueba negativa de fragmentación

Se intentó insertar en N1 un evento perteneciente al campus 2.

La operación fue rechazada por la restricción chk_campus_fragmento.

Se comprobó que la estructura impide almacenar registros de campus incorrectos dentro del fragmento evaluado.

### Replicación PostgreSQL

Se reutilizó el laboratorio DAT-17, compuesto por un primario N1 y una réplica física N1-R.

La replicación utiliza streaming WAL asíncrono.

Se verificó el estado inicial de ambos nodos.

La estructura de prueba se creó exclusivamente en el primario.

Se comprobó su reproducción automática en la réplica antes de cargar los datos.

El archivo CSV se transfirió únicamente al primario y se importó mediante COPY.

No se realizó una carga independiente de los datos en la réplica.

### Resultados de replicación

| Comprobación | Primario N1 | Réplica N1-R |
|---|---|---|
| Estado | Healthy | Healthy |
| Recovery | false | true |
| Solo lectura | off | on |
| Registros | 100000 | 100000 |
| Identificadores únicos | 100000 | 100000 |
| Duplicados | 0 | 0 |
| SHA-256 del contenido | Coincidente | Coincidente |

| Métrica WAL | Resultado |
|---|---|
| Estado | streaming |
| Modalidad | async |
| WAL inicial observado | 0/3065008 |
| WAL final observado | 0/3D44A38 |
| Diferencia final observada | 0 bytes |

La coincidencia de conteos y hashes demuestra la reproducción del conjunto de prueba en ambos nodos.

Los cero bytes de diferencia WAL corresponden a una medición puntual y no garantizan ausencia permanente de retraso.

### Implementación MongoDB

Se reutilizó la instancia MongoDB destinada a analítica.

Mediante db.hello() se identificó una topología standalone.

Se creó una base de datos independiente denominada cafeterias_dat30_lab.

Se implementó la colección eventos_sinteticos.

### Índices MongoDB

| Índice | Campo | Característica |
|---|---|---|
| _id_ | _id | Identificador documental |
| id_evento_1 | id_evento | Único |
| id_campus_1 | id_campus | Consultas por campus |

La carga se realizó mediante mongoimport con tipos de datos explícitos.

Se creó un archivo CSV auxiliar sin encabezado para mantener compatibilidad con la herramienta instalada.

El archivo original permaneció sin modificaciones.

### Tipos de datos MongoDB

| Campo | Tipo BSON |
|---|---|
| id_evento | long |
| fecha_hora_utc | date |
| id_campus | int |
| id_establecimiento | int |
| id_producto | int |
| tipo_evento | string |
| duracion_ms | int |
| resultado | string |

Los 100 000 documentos presentaron los tipos esperados.

### Resultados MongoDB

| Comprobación | Resultado |
|---|---:|
| Documentos importados | 100000 |
| Importaciones fallidas | 0 |
| Identificador mínimo | 1 |
| Identificador máximo | 100000 |
| Identificadores duplicados | 0 |
| Documentos inválidos | 0 |
| Documentos no conformes | 0 |
| Índices válidos | 3/3 |
| Registros corruptos | 0 |
| Advertencias | 0 |
| Errores | 0 |

La validación completa de la colección mediante validate devolvió valid: true.

Cada índice presentó 100 000 entradas.

### Métricas de rendimiento

| Laboratorio / nodo | Registros | Tiempo (s) | Registros/s |
|---|---:|---:|---:|
| PostgreSQL DAT-11 N0 | 100000 | 0.403 | 247930.65 |
| PostgreSQL DAT-11 N1 | 33334 | 0.290 | 114798.00 |
| PostgreSQL DAT-11 N2 | 33333 | 0.261 | 127636.89 |
| PostgreSQL DAT-11 N3 | 33333 | 0.322 | 103557.26 |
| PostgreSQL DAT-17 N1 | 100000 | 0.421 | 237482.08 |
| PostgreSQL DAT-17 N1-R | 100000 | No medido | No medido |
| MongoDB | 100000 | 1.629 | 61387.35 |

Las cargas PostgreSQL se midieron mediante Stopwatch de PowerShell, incluyendo la invocación Docker.

La importación MongoDB se midió utilizando date dentro del contenedor.

El rendimiento MongoDB fue calculado a partir del tiempo observado de importación.

### Métricas de almacenamiento PostgreSQL

| Laboratorio / nodo | Tabla | Índices | Total |
|---|---|---|---|
| DAT-11 N0 | 8896 kB | 2208 kB | 11 MB |
| DAT-11 N1 | 2856 kB | 744 kB | 3632 kB |
| DAT-11 N2 | 2856 kB | 744 kB | 3632 kB |
| DAT-11 N3 | 2856 kB | 744 kB | 3632 kB |
| DAT-17 N1 | 8896 kB | 2208 kB | 11 MB |
| DAT-17 N1-R | 8560 kB | 2208 kB | 11 MB |

Los tamaños corresponden a los valores observados mediante pg_size_pretty.

### Métricas de almacenamiento MongoDB

| Métrica | Resultado |
|---|---:|
| Tamaño lógico | 19197332 bytes |
| Almacenamiento de documentos | 4136960 bytes |
| Almacenamiento de índices | 2678784 bytes |
| Almacenamiento total | 6815744 bytes |
| Tamaño promedio por documento | 191 bytes |
| Número de índices | 3 |

### Pruebas esenciales

| ID | Prueba | Resultado |
|---|---|---|
| P01 | Diagnóstico y generación | Satisfactoria |
| P02 | Validación del dataset | Satisfactoria |
| P03 | Carga PostgreSQL | Satisfactoria |
| P04 | Distribución PostgreSQL | Satisfactoria |
| P05 | Replicación PostgreSQL | Satisfactoria |
| P06 | Carga y validación MongoDB | Satisfactoria |
| P07 | Integridad dentro del alcance probado | Satisfactoria |
| P08 | Métricas y logs | Satisfactoria |

Resultado general: 8/8 grupos de pruebas esenciales satisfactorios dentro del alcance documentado.

### Incidencias y soluciones

| Incidencia | Solución |
|---|---|
| Comando docker start duplicado | Verificación de los cuatro contenedores activos |
| Ejecución de db.hello desde sh | Acceso mediante mongosh |
| Comando time no disponible | Cronometraje mediante date |
| Alteración de comillas por PowerShell | Ejecución directa dentro del contenedor |
| Opción skipRows no admitida | Creación de CSV auxiliar sin encabezado |

Los intentos fallidos de importación no se incluyeron en las métricas de carga satisfactoria.

Las capturas de las incidencias se reorganizaron conforme al orden real de ejecución.

### Seguridad y conservación

- Se utilizaron exclusivamente datos sintéticos.
- No se utilizaron datos personales reales.
- No se generaron pedidos reales.
- No se modificó el generador versionado de Python.
- No se eliminaron contenedores, redes ni volúmenes existentes.
- Se utilizaron estructuras independientes de laboratorio.
- Se conservaron los archivos CSV originales.
- No se publicaron contraseñas ni secretos.
- No se versionaron los archivos CSV masivos.
- Se utilizaron restricciones e índices para evitar duplicados.
- No se modificaron innecesariamente las configuraciones existentes de replicación.

### Consecuencias y limitaciones

- Los laboratorios PostgreSQL de fragmentación y replicación son independientes.
- No se acredita una arquitectura integrada con una réplica por campus.
- MongoDB funciona como instancia standalone.
- No se acredita replicación ni fragmentación física MongoDB.
- No se midió el tiempo exacto de convergencia de la réplica PostgreSQL.
- Los cero bytes de diferencia WAL corresponden a una medición puntual.
- Las métricas dependen del hardware y configuración local.
- Las métricas no constituyen un benchmark comparativo controlado.
- No se realizó una comparación exhaustiva del contenido MongoDB contra el CSV.
- No se acredita integración automática con FastAPI.
- Los identificadores de establecimientos y productos son sintéticos.
- No se acredita capacidad de producción.
- Se reutilizó el trabajo PY-36, sin acreditar una coordinación personal adicional con su responsable.
- Los scripts consolidados no se ejecutaron independientemente.
- No se encontró una captura específica de db.hello(), aunque se conservó su salida de terminal.
- El resumen de métricas no sustituye los archivos de log originales.
- No se acredita una revisión independiente de otra integrante.

### Trazabilidad

**Issue:** #110 — DAT-30.

**Antecedentes:**

- Issue #6 — PY-36.
- PR #13 — Generador Python.
- Issue #44 — DAT-32, fragmentación horizontal PostgreSQL.
- Issue #51 — DAT-15, replicación PostgreSQL.
- Issue #66 — DAT-17, partición de red PostgreSQL.
- Issue #69 — DAT-18, resincronización PostgreSQL.
- Issue #106 — DAT-27, protección de datos personales.
- PR #70 — Analítica MongoDB mediante Python.

**Rama:** feature/dat30-carga-datos-sinteticos.

**Implementación PostgreSQL:**

- database/postgresql/carga_dat30/README.md
- database/postgresql/carga_dat30/generar_dat30.py
- database/postgresql/carga_dat30/separar_fragmentos.py
- database/postgresql/carga_dat30/preparar_carga.sql
- database/postgresql/carga_dat30/cargar_sinteticos.sql
- database/postgresql/carga_dat30/verificar_carga.sql
- database/postgresql/carga_dat30/verificar_replicacion.sql

**Implementación MongoDB:**

- database/mongodb/carga_dat30/README.md
- database/mongodb/carga_dat30/preparar_carga.js
- database/mongodb/carga_dat30/cargar_sinteticos.sh
- database/mongodb/carga_dat30/verificar_carga.js

**Documentación:** docs/ingenieria/carga_datos_sinteticos_dat30.md.

**Evidencias:** docs/ingenieria/evidencias_ingenieria/issue_110/ — 50 capturas PNG.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit de implementación:** 2a76f3f.

**Pull Request:** #111.

## DEC-031: Registro estructurado y minimización de datos en las bitácoras de seguridad de FastAPI

- **Fecha:** 2026-11-29.
- **Responsable de implementación:** Valeria Bernal Salcedo.
- **Estado:** Implementada y verificada localmente; pendiente de revisión conjunta.
- **Actividad de la rúbrica:** SEG-17.
- **Issue:** #108.

### Contexto

La API Cafeterías UAA cuenta con mecanismos de autenticación mediante Argon2 y JWT, autorización por roles y establecimientos, operaciones administrativas, pedidos y foros.

Se requiere registrar accesos y operaciones críticas para facilitar la trazabilidad de seguridad, evitando que las bitácoras se conviertan en una fuente adicional de exposición de información sensible.

### Alternativas consideradas

1. **Registrar solicitudes y respuestas completas:** proporciona mayor detalle para diagnóstico, pero puede exponer credenciales, tokens y datos personales.
2. **Almacenar eventos directamente en PostgreSQL:** facilita consultas persistentes, pero aumenta el acoplamiento con la base de datos y requiere mecanismos independientes de disponibilidad y protección.
3. **Utilizar un logger independiente con registros JSON estructurados:** permite centralizar las reglas de auditoría, minimizar los datos registrados y facilitar su posterior recolección desde la infraestructura.

### Decisión tomada

Utilizar el módulo estándar `logging` de Python mediante el logger `cafeterias_api.seguridad`, con eventos estructurados en JSON, fechas UTC y campos controlados.

Los eventos exitosos se registran con nivel INFO y los fallidos o denegados con WARNING.

La identidad del usuario se incluye mediante UUID únicamente cuando corresponde y existe autenticación verificada.

Se excluyen contraseñas, tokens, correos electrónicos, cuerpos de solicitudes, contenido de foros, comentarios de pedidos y detalles internos de excepciones.

Se adopta la salida de consola como mecanismo inicial de emisión, con conservación local demostrativa en formato JSON Lines dentro del directorio `backend/generated/logs/`, excluido de Git.

### Justificación con resultados del sistema

- 34 pruebas específicas de auditoría aprobadas.
- 344 pruebas totales del backend aprobadas.
- Cobertura del 100 % de los dos módulos nuevos de auditoría.
- Cobertura general del backend del 94.06 %.
- Diez eventos sintéticos generados, almacenados y recuperados correctamente.
- Exclusión del archivo generado comprobada mediante `git check-ignore`.
- Bandit sin hallazgos de severidad media o alta; cuatro hallazgos bajos preexistentes, ajenos a los módulos nuevos.
- pip-audit sin vulnerabilidades conocidas en los paquetes auditables.

### Consecuencias y limitaciones

- La auditoría queda desacoplada de PostgreSQL y MongoDB.
- Se reduce el riesgo de exposición accidental de información sensible en los eventos evaluados.
- Los registros pueden procesarse posteriormente mediante herramientas de recolección y análisis.
- Los UUID deben considerarse identificadores de acceso restringido.
- No se garantiza almacenamiento persistente continuo de las bitácoras.
- Quedan pendientes la rotación, permisos de almacenamiento, recolección centralizada, conservación definitiva y protección contra alteraciones.
- La protección de los registros técnicos de Uvicorn deberá revisarse durante el despliegue.
- La implementación de bitácoras de red y conexiones entre nodos corresponde a SEG-18.

### Trazabilidad

- **Issue:** #108 — SEG-17.
- **Rama:** `feature/seg17-bitacoras-api-tercera-entrega`.
- **Implementación principal:** `backend/src/cafeterias_api/security/auditoria.py`.
- **Manejadores:** `backend/src/cafeterias_api/security/manejadores_auditoria.py`.
- **Pruebas:** `backend/tests/test_auditoria_seguridad.py`.
- **Demostración:** `backend/scripts/demostrar_auditoria_seg17.py`.
- **Documentación:** `docs/seguridad/seg17_bitacoras_api.md`.
- **Commit de implementación:** `27bcb67`.
- **Pull Request:** #112.

## DEC-032 — Directorio centralizado de fragmentos y consultas dirigidas PostgreSQL

**Fecha:** 29/11/2026.

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr).

**Materia:** Ingeniería de Datos I.

**Rúbrica:** DAT-32.

**Issue:** #113.

**Estado:** Implementada y validada localmente; PR #114 pendiente de integración.

### Contexto

La arquitectura distribuida del proyecto Cafeterías UAA contempla un nodo central N0 y tres nodos asociados a los campus universitarios.

La implementación original de fragmentación horizontal PostgreSQL se realizó mediante el Issue #44 y el PR #49, originalmente bajo la nomenclatura DAT-11 y posteriormente identificada como DAT-32.

Esta implementación permitió distribuir pedidos y detalles de pedido entre instancias independientes, comprobar las restricciones de fragmentación y reconstruir el conjunto lógico de datos.

Sin embargo, el directorio de fragmentos planteado en la arquitectura distribuida no se encontraba materializado en la implementación original revisada.

El script de reconstrucción utilizaba directamente los nombres de los contenedores y las bases de datos correspondientes.

Se identificó la necesidad de complementar DAT-32 mediante un directorio que permita localizar los fragmentos y dirigir consultas según sus metadatos.

### Alternativas consideradas

1. Mantener el mapeo de nodos definido directamente en los scripts.
2. Almacenar la ubicación de los fragmentos en un archivo de configuración externo.
3. Materializar un directorio de fragmentos en PostgreSQL N0.
4. Implementar un coordinador distribuido completo.
5. Implementar directamente el enrutamiento desde FastAPI.

### Decisión

Se seleccionó la materialización de un directorio centralizado de fragmentos en PostgreSQL N0.

El directorio almacenará los metadatos correspondientes a los fragmentos horizontales de pedidos y los fragmentos derivados de detalles de pedido.

Se implementó un cliente PowerShell que consulta el directorio y utiliza los metadatos recuperados para dirigir las consultas a la instancia PostgreSQL correspondiente.

Se conservaron las estructuras, restricciones, contenedores, volúmenes y datos sintéticos de la implementación anterior.

Se decidió desarrollar esta ampliación mediante un Issue complementario independiente, conservando cerrado el Issue #44.

### Justificación

El directorio permite separar la información de ubicación de los fragmentos de las consultas operativas.

La centralización de metadatos en N0 corresponde a la función de coordinación planteada en la arquitectura distribuida.

La reutilización del laboratorio existente evita duplicar infraestructura y repetir pruebas previamente satisfactorias.

PowerShell permite demostrar el enrutamiento mediante metadatos sin modificar todavía la API Python.

La separación de los Issues conserva la trazabilidad de la implementación original y de su ampliación.

### Infraestructura utilizada

| Nodo | Campus / función | Contenedor | Base de datos | Puerto local |
|---|---|---|---|---:|
| N0 | Nodo central | cafeterias-dat11-n0 | cafeterias_n0 | 5433 |
| N1 | Campus Central | cafeterias-dat11-n1 | cafeterias_n1 | 5434 |
| N2 | Posta Zootécnica | cafeterias-dat11-n2 | cafeterias_n2 | 5435 |
| N3 | Campus Sur | cafeterias-dat11-n3 | cafeterias_n3 | 5436 |

Los cuatro nodos se encontraron saludables durante el diagnóstico inicial.

No fue necesario crear nuevos contenedores ni volúmenes.

### Diagnóstico inicial

El nodo central N0 conservaba siete tablas de referencia y el catálogo de los tres campus.

Los nodos N1, N2 y N3 conservaban los pedidos y detalles sintéticos correspondientes al Issue #44.

| Indicador | Resultado inicial |
|---|---:|
| Nodos saludables | 4 |
| Campus registrados | 3 |
| Pedidos existentes | 3 |
| Detalles existentes | 3 |
| Importe total | $270.00 |

### Estructura del directorio

Se creó la tabla public.directorio_fragmentos exclusivamente en la base de datos cafeterias_n0.

| Campo | Propósito |
|---|---|
| nombre_fragmento | Identificador lógico del fragmento |
| tabla_logica | Tabla correspondiente al fragmento |
| tipo_fragmentacion | Horizontal u horizontal derivada |
| id_campus | Campus asociado |
| nodo | Identificador del nodo |
| contenedor | Nombre del contenedor PostgreSQL |
| base_datos | Base de datos correspondiente |
| esquema | Esquema de almacenamiento |
| puerto_local | Puerto local informativo |
| criterio_fragmentacion | Descripción del criterio de distribución |

### Restricciones del directorio

Se implementaron las siguientes restricciones:

- Clave primaria sobre nombre_fragmento.
- Clave foránea de id_campus hacia public.campus.
- Restricción UNIQUE sobre tabla_logica e id_campus.
- Validación de las tablas lógicas permitidas.
- Validación de los tipos de fragmentación.
- Validación de los nodos permitidos.
- Validación del intervalo de puertos.
- Validación de coherencia entre tabla lógica y tipo de fragmentación.

El directorio no almacena contraseñas ni credenciales privadas.

### Fragmentos registrados

| Fragmento | Tabla lógica | Tipo | Campus | Nodo |
|---|---|---|---:|---|
| PEDIDO_1 | pedido | Horizontal | 1 | N1 |
| PEDIDO_2 | pedido | Horizontal | 2 | N2 |
| PEDIDO_3 | pedido | Horizontal | 3 | N3 |
| DETALLE_PEDIDO_1 | detalle_pedido | Horizontal derivada | 1 | N1 |
| DETALLE_PEDIDO_2 | detalle_pedido | Horizontal derivada | 2 | N2 |
| DETALLE_PEDIDO_3 | detalle_pedido | Horizontal derivada | 3 | N3 |

Los nombres anteriores representan fragmentos lógicos.

Las tablas físicas existentes conservan sus nombres pedido y detalle_pedido dentro de cada instancia.

Se registraron seis fragmentos, dos por campus y tres por tabla lógica.

### Criterios de fragmentación

Los pedidos se distribuyen mediante el campo id_campus.

Los detalles de pedido se distribuyen conforme al campus de su pedido asociado.

Los pedidos y sus detalles correspondientes permanecen almacenados en la misma instancia PostgreSQL.

### Mecanismo de consultas dirigidas

Se implementó el script 04_consultas_dirigidas.ps1.

El script recibe un identificador entero de campus y realiza las siguientes operaciones:

1. Consulta el directorio almacenado en N0.
2. Recupera los metadatos de los fragmentos correspondientes.
3. Comprueba la existencia de los dos fragmentos esperados.
4. Valida el formato de los metadatos.
5. Comprueba que ambos fragmentos apuntan al mismo nodo, contenedor y base de datos.
6. Utiliza el contenedor y la base de datos recuperados.
7. Ejecuta las consultas operativas en transacciones de solo lectura.
8. Muestra el origen y los resultados de los datos consultados.

El nodo destino no se proporciona manualmente como parámetro.

PowerShell actúa como cliente encargado del enrutamiento.

N0 almacena los metadatos, pero no ejecuta directamente consultas SQL remotas.

El puerto local se conserva como metadato informativo, ya que docker exec permite ejecutar psql dentro del contenedor correspondiente.

### Consultas dirigidas de pedidos

Las consultas recuperan los pedidos correspondientes al campus solicitado.

Se utiliza id_campus como criterio de selección.

### Consultas dirigidas de detalles

Las consultas recuperan los detalles mediante una operación JOIN entre detalle_pedido y pedido.

La selección se realiza mediante el campus del pedido asociado.

Se calcula el subtotal de cada detalle utilizando cantidad y precio_unitario.

### Resultados de consultas dirigidas

| Campus solicitado | Nodo localizado | Pedidos | Detalles | Importe |
|---|---|---:|---:|---:|
| Campus Central | N1 | 1 | 1 | $90.00 |
| Posta Zootécnica | N2 | 1 | 1 | $90.00 |
| Campus Sur | N3 | 1 | 1 | $90.00 |
| Total | Tres nodos | 3 | 3 | $270.00 |

Las consultas recuperaron correctamente los datos sintéticos correspondientes a cada campus.

### Prueba negativa

Se solicitó el campus 99, inexistente en el directorio.

Resultados:

- No se encontraron fragmentos registrados.
- Se mostró un mensaje de error controlado.
- No se realizaron consultas a los nodos de campus.
- El script devolvió el código de salida 2.

El código de salida 2 representa un rechazo intencional de una solicitud sin fragmentos asociados.

### Integridad y conservación

Se comprobaron nuevamente los datos de los tres fragmentos después de ejecutar las consultas dirigidas.

| Indicador | N1 | N2 | N3 |
|---|---:|---:|---:|
| Pedidos | 1 | 1 | 1 |
| Detalles | 1 | 1 | 1 |
| Importe de pedidos | $90.00 | $90.00 | $90.00 |
| Importe de detalles | $90.00 | $90.00 | $90.00 |
| Pedidos fuera del fragmento | 0 | 0 | 0 |
| Detalles huérfanos | 0 | 0 | 0 |

Se conservaron los identificadores conocidos de los tres pedidos sintéticos.

La conservación se comprobó mediante identificadores, conteos, importes e integridad referencial.

No se realizó una comparación exhaustiva mediante hashes.

### Reconstrucción lógica

Se reutilizó el script 02_verificar_reconstruccion.ps1 correspondiente al Issue #44.

| Comprobación | Resultado |
|---|---|
| Completitud | True |
| Disyunción | True |
| Ubicación correcta | True |
| Pedidos reconstruidos | 3 |
| Importe total | $270.00 |
| Resultado general | PRUEBA APROBADA |

No fue necesario sustituir ni duplicar el mecanismo de reconstrucción existente.

### Ubicación del directorio

| Nodo | Existe directorio |
|---|---|
| N0 | Sí |
| N1 | No |
| N2 | No |
| N3 | No |

Se comprobó que el directorio se encuentra materializado exclusivamente en N0.

### Pruebas esenciales

| ID | Prueba | Resultado |
|---|---|---|
| P01 | Diagnóstico de infraestructura | Satisfactoria |
| P02 | Creación del directorio | Satisfactoria |
| P03 | Registro de seis fragmentos | Satisfactoria |
| P04 | Consultas dirigidas de pedidos | Satisfactoria |
| P05 | Consultas dirigidas de detalles | Satisfactoria |
| P06 | Campus inexistente | Satisfactoria |
| P07 | Integridad y conservación | Satisfactoria |

Resultado general: siete de siete grupos de pruebas esenciales satisfactorios dentro del alcance documentado.

### Seguridad y conservación

- Se utilizaron exclusivamente datos sintéticos.
- Se conservaron los contenedores, redes y volúmenes existentes.
- No se modificaron las estructuras originales de fragmentación.
- No se eliminaron pedidos ni detalles existentes.
- No se almacenaron contraseñas en el directorio.
- Se validó el parámetro de campus como entero.
- Se aplicaron validaciones básicas a los metadatos recuperados.
- Las consultas operativas se ejecutaron en transacciones de solo lectura.
- No se modificaron las configuraciones de replicación.
- Se conservaron las implementaciones y evidencias anteriores.

### Consecuencias

La arquitectura experimental dispone de un directorio centralizado que identifica la ubicación de los seis fragmentos operativos.

Las consultas pueden dirigirse utilizando los metadatos almacenados en N0, sin proporcionar manualmente el nodo destino.

La implementación permite complementar el cumplimiento experimental de DAT-32.

El directorio centralizado introduce una dependencia de N0 para resolver la ubicación de los fragmentos mediante este mecanismo.

La información de ubicación debe mantenerse actualizada conforme evolucione la infraestructura.

### Limitaciones

- Los nodos PostgreSQL se ejecutan mediante Docker en una sola computadora.
- El directorio corresponde al entorno experimental.
- No se implementó descubrimiento automático de nodos.
- No se implementó actualización automática de metadatos.
- No se implementó tolerancia a fallos del directorio.
- No se implementó un coordinador distribuido completo.
- No se implementó integración automática con FastAPI.
- No se implementó fragmentación de nuevas entidades.
- No se realizó una comparación exhaustiva de integridad mediante hashes.
- La carga inicial de los seis fragmentos no es idempotente.
- No se dispone de una captura independiente del listado completo del directorio; las consultas dirigidas muestran las seis entradas.
- El script 03_verificar_directorio.sql consolida consultas realizadas manualmente y no se ejecutó independientemente como archivo.
- La captura inicial de rama no muestra el resultado de git status.
- Las validaciones de metadatos no constituyen un mecanismo de autenticación ni garantizan protección contra su alteración.
- Se utilizaron cuentas locales existentes del laboratorio.
- No se acredita alta disponibilidad entre servidores físicos independientes.
- No se acredita un despliegue en producción.
- No se acredita una revisión independiente de otra integrante.

### Organización de evidencias

Se incorporaron 17 capturas PNG correspondientes al Issue #113.

Se conservaron las 13 capturas originales del Issue #44.

El conjunto de ambas implementaciones contiene 30 evidencias PNG relacionadas con DAT-32.

No se incorporaron archivos de índices de evidencias adicionales.

### Trazabilidad

**Issue:** #113 — DAT-32.

**Antecedentes:**

- Issue #38 — Arquitectura distribuida PostgreSQL.
- Issue #44 — Implementación original de fragmentación horizontal.
- PR #49 — Integración de la fragmentación horizontal.
- DEC-016 — Decisión de fragmentación horizontal.
- Issue #110 — DAT-30, carga de datos sintéticos.
- PR #111 — Carga, distribución y replicación de datos sintéticos.

**Rama:** feature/dat32-directorio-fragmentos.

**Implementación PostgreSQL:**

- database/postgresql/fragmentacion/sql/06_directorio_fragmentos.sql
- database/postgresql/fragmentacion/sql/07_registrar_fragmentos.sql

**Pruebas:**

- database/postgresql/fragmentacion/pruebas/03_verificar_directorio.sql
- database/postgresql/fragmentacion/pruebas/04_consultas_dirigidas.ps1

**Script reutilizado:**

- database/postgresql/fragmentacion/pruebas/02_verificar_reconstruccion.ps1

**Documentación:** docs/ingenieria/directorio_fragmentos_dat32.md.

**Evidencias:** docs/ingenieria/evidencias_ingenieria/issue_113/ — 17 capturas PNG.

**Evidencias anteriores:** docs/ingenieria/evidencias_ingenieria/issue_44/ — 13 capturas PNG.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit de implementación:** b4181c3.

**Commit adicional de limpieza documental DAT-30:** 35ce89d.

**Pull Request:** #114.

## DEC-033 — Consolidación de promoción de nuevo primario y resincronización PostgreSQL

**Fecha:** 30/11/2026.

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr).

**Materia:** Ingeniería de Datos I.

**Rúbrica:** DAT-33.

**Entrega:** Segunda.

**Issue:** #115.

**Estado:** Consolidada y validada localmente; PR #117 pendiente de integración.

### Contexto

El proyecto Cafeterías UAA cuenta con implementaciones experimentales de replicación física asíncrona PostgreSQL, pérdida del primario, promoción manual de una réplica y recuperación del antiguo primario.

Mediante DAT-16, correspondiente al Issue #54 y PR #59, se comprobó la pérdida controlada del primario N1 y la promoción manual de N1-R.

Mediante DAT-18, correspondiente al Issue #69 y PR #77 y #78, se implementó un procedimiento de recuperación y resincronización posterior al failover.

Estas implementaciones se encuentran respaldadas por las decisiones DEC-018 y DEC-020.

Se identificó que los requisitos técnicos de DAT-33 se encuentran cubiertos por ambas implementaciones, pero era necesario consolidar sus resultados y evidencias específicamente para esta rúbrica.

### Alternativas consideradas

1. Implementar nuevamente un laboratorio completo de failover y resincronización.
2. Reutilizar exclusivamente los resultados históricos de DAT-16 y DAT-18.
3. Consolidar los resultados históricos y ejecutar verificaciones complementarias sobre el laboratorio existente.
4. Implementar mecanismos de failover automático adicionales.

### Decisión

Se seleccionó la consolidación de los resultados históricos de DAT-16 y DAT-18, complementada con una verificación del estado actual del laboratorio DAT-18.

Se conservaron las implementaciones, configuraciones, scripts, documentos técnicos y evidencias anteriores.

No se consideró necesario repetir la promoción del secundario ni la reincorporación del antiguo primario desde cero.

Se decidió reutilizar el script automatizado de verificación de resincronización para comprobar nuevamente los roles, la replicación, la consistencia de los datos y las configuraciones de seguridad.

La consolidación se documentó mediante un Issue independiente correspondiente a DAT-33.

### Justificación

La reutilización de las implementaciones existentes evita duplicar infraestructura, código, configuraciones y evidencias.

DAT-16 demuestra la pérdida controlada del primario y la promoción del secundario.

DAT-18 demuestra la reincorporación del antiguo primario como réplica y el restablecimiento de la replicación física.

La verificación complementaria permite comprobar que el estado posterior al failover permanece disponible después de la detención y arranque de los contenedores.

La separación entre resultados históricos y verificaciones actuales conserva la trazabilidad y evita atribuir nuevas ejecuciones a pruebas que no se repitieron.

### Antecedentes DAT-16

**Issue:** #54.

**Pull Request:** #59.

**Decisión:** DEC-018.

Se comprobó:

- Replicación física asíncrona inicial.
- Detención controlada del primario N1.
- Promoción manual de N1-R mediante pg_promote().
- Confirmación del nuevo rol primario.
- Conservación del registro previamente replicado.
- Nueva escritura posterior al failover.
- Ausencia observada de dos primarios activos simultáneamente.
- Ejecución satisfactoria del verificador automatizado.

La implementación cuenta con 20 capturas PNG.

DAT-16 no contempló la reincorporación del antiguo primario.

### Antecedentes DAT-18

**Issue:** #69.

**Pull Requests:** #77 y #78.

**Decisión:** DEC-020.

Se comprobó:

- Replicación inicial N1 hacia N1-R.
- Conservación de dos registros sintéticos iniciales.
- Detención del primario original.
- Promoción manual de N1-R.
- Cambio de timeline 1 a 2.
- Inserción de un tercer registro después del failover.
- Evaluación de pg_rewind y pg_basebackup.
- Reincorporación de N1 como réplica.
- Restablecimiento de streaming WAL en dirección inversa.
- Inserción y reproducción de un cuarto registro.
- Rechazo de escrituras directas en la réplica recuperada.
- Ausencia del registro ID 5.
- Revocación de cuatro permisos temporales.
- Deshabilitación del inicio de sesión del usuario de recuperación.
- Veinte verificaciones automatizadas satisfactorias.

Durante DAT-18, pg_rewind devolvió no rewind required con código de salida 0.

No fue necesario efectuar un rebobinado físico de los archivos.

La recuperación efectiva se realizó mediante reconfiguración del antiguo primario como réplica y reproducción de WAL.

No fue necesario utilizar pg_basebackup como mecanismo alternativo de recuperación.

La implementación cuenta con 36 capturas PNG.

### Infraestructura reutilizada

| Recurso | Identificación |
|---|---|
| Motor | PostgreSQL 18 |
| Proyecto Docker Compose | cafeterias-uaa-dat18 |
| Nuevo primario | cafeterias-dat18-n1r |
| Réplica recuperada | cafeterias-dat18-n1 |
| Base de datos | dat18_lab |
| Tabla sintética | prueba_resincronizacion_dat18 |
| Volumen N1 | cafeterias-uaa-dat18_datos_n1 |
| Volumen N1-R | cafeterias-uaa-dat18_datos_n1r |
| Red | cafeterias-uaa-dat18_red_dat18 |
| Modalidad | Replicación física asíncrona |

Se reutilizaron los recursos persistentes existentes.

No se crearon nuevos laboratorios ni se eliminaron los volúmenes originales.

### Diagnóstico inicial

El 30/11/2026 se comprobó que ambos contenedores se encontraban detenidos.

Docker reportó el estado Exited (255) y una antigüedad aproximada de tres días desde su detención.

Se verificaron:

- Existencia de los contenedores originales.
- Conservación de los dos volúmenes.
- Conservación de la red Docker.
- Asociación correcta de los volúmenes.
- Montaje de los volúmenes en /var/lib/postgresql.

No se determinó la causa exacta del código de salida 255.

### Arranque controlado

Se inició primero el contenedor cafeterias-dat18-n1r.

Después de alcanzar el estado healthy, se verificó que pg_is_in_recovery() devolviera false.

Antes de iniciar N1, se inspeccionó su volumen mediante un contenedor temporal sin red y con montaje de solo lectura.

Se confirmó la existencia del archivo:

`/datos/18/docker/standby.signal`

Posteriormente se inició el contenedor cafeterias-dat18-n1.

Este procedimiento permitió verificar la configuración conservada antes de iniciar el antiguo primario.

No se ejecutó una nueva promoción ni se modificaron las configuraciones de replicación.

### Verificación de roles actuales

| Indicador | N1-R | N1 |
|---|---|---|
| Estado final | Healthy | Healthy |
| pg_is_in_recovery() | false | true |
| transaction_read_only | off | on |
| Rol | Primario | Réplica |

Se comprobó que los nodos conservaron la inversión de roles realizada durante DAT-18.

N1-R permaneció como primario y N1 como réplica física de solo lectura.

### Verificación de replicación actual

Se utilizaron las vistas pg_stat_replication y pg_stat_wal_receiver.

| Indicador | Resultado |
|---|---|
| Dirección | N1-R hacia N1 |
| Estado | streaming |
| Modalidad | async |
| application_name | n1 |
| sender_host | n1r |
| sender_port | 5432 |
| received_tli | 2 |
| sent_lsn | 0/3051D38 |
| write_lsn | 0/3051D38 |
| flush_lsn | 0/3051D38 |
| replay_lsn | 0/3051D38 |
| Diferencia WAL observada | 0 bytes |

La replicación física asíncrona permaneció funcional después del arranque de los contenedores.

Las posiciones WAL observadas coincidieron en la medición realizada.

### Conservación de registros

Se consultó la tabla public.prueba_resincronizacion_dat18 en ambos nodos.

| ID | Descripción |
|---|---|
| 1 | Registro inicial A |
| 2 | Registro inicial B |
| 3 | Registro creado despues del failover |
| 4 | Registro creado despues de la recuperacion |

Los cuatro registros permanecieron disponibles.

Se comprobó la coincidencia de identificadores, descripciones y fechas de creación.

No se insertaron nuevos registros durante DAT-33.

### Verificación automatizada

Se reutilizó el script:

`database/postgresql/resincronizacion_dat18/pruebas/03_verificar_resincronizacion.ps1`

El script realiza verificaciones de solo lectura.

| Grupo de verificaciones | Cantidad aprobada |
|---|---:|
| Salud de los nodos | 2 |
| Roles y modos de transacción | 4 |
| Identificador del clúster y timeline | 2 |
| Emisión y recepción WAL | 2 |
| Registros esperados y coincidencia de fechas | 3 |
| Ausencia del registro ID 5 | 2 |
| Atributos de usuarios | 2 |
| Permisos temporales revocados | 2 |
| Alcance del WAL de referencia | 1 |
| Total | 20 |

### Resultado automatizado

- Verificaciones aprobadas: 20.
- Verificaciones fallidas: 0.
- Código de salida: 0.

PRUEBA APROBADA: resincronizacion DAT-18 verificada.

Se confirmó nuevamente que el usuario temporal de recuperación conserva las restricciones aplicadas durante DAT-18.

### Resumen de pruebas esenciales DAT-33

| ID | Prueba | Modalidad | Resultado |
|---|---|---|---|
| P01 | Diagnóstico y arranque controlado | Actual | Satisfactorio |
| P02 | Pérdida y promoción del primario | Histórica | Satisfactorio |
| P03 | Recuperación del antiguo primario | Histórica | Satisfactorio |
| P04 | Resincronización | Histórica | Satisfactorio |
| P05 | Verificación actual de roles | Actual | Satisfactorio |
| P06 | Consistencia y streaming WAL | Actual | Satisfactorio |
| P07 | Verificación automatizada | Actual | Satisfactorio |

Se cubrieron siete grupos de pruebas esenciales.

Tres grupos se respaldan mediante las implementaciones anteriores y cuatro mediante las verificaciones complementarias realizadas el 30/11/2026.

### Seguridad y conservación

- Se reutilizó exclusivamente infraestructura experimental.
- Se utilizaron datos sintéticos existentes.
- Se conservaron los contenedores, redes y volúmenes originales.
- No se reinicializaron las bases de datos.
- Se verificó el rol de N1-R antes de iniciar N1.
- Se comprobó standby.signal mediante acceso de solo lectura.
- No se realizó una nueva promoción de nodos.
- No se modificaron las configuraciones de replicación.
- No se insertaron registros adicionales.
- Se verificó la conservación de los permisos revocados.
- Se comprobó la ausencia del registro ID 5.
- Se conservaron las implementaciones y evidencias anteriores.
- Las consultas complementarias y el verificador fueron de solo lectura.

El arranque de PostgreSQL puede producir actividad interna de recuperación y WAL, aunque las consultas de verificación no modifiquen los registros sintéticos.

### Consecuencias

Se dispone de una documentación consolidada que relaciona la promoción manual del secundario, la recuperación del antiguo primario y la resincronización con la rúbrica DAT-33.

Se verificó que el laboratorio DAT-18 conserva su configuración posterior al failover después de su detención y arranque.

La reutilización de scripts y evidencias permite demostrar el cumplimiento experimental sin duplicar implementaciones.

Las decisiones DEC-018 y DEC-020 permanecen vigentes.

DEC-033 complementa su trazabilidad y no sustituye las decisiones arquitectónicas anteriores.

### Limitaciones

- Los laboratorios se ejecutan mediante Docker en una sola computadora.
- DAT-16 y DAT-18 utilizan laboratorios independientes.
- El failover original fue manual y controlado.
- Durante DAT-33 no se ejecutó un nuevo failover.
- No se realizó una nueva resincronización desde cero.
- No se ejecutaron nuevas escrituras de prueba.
- No se repitió el intento de escritura rechazada en la réplica.
- Se reutilizaron los resultados históricos de dichas operaciones.
- No se determinó la causa exacta del código de salida 255.
- No se volvió a consultar la versión menor de PostgreSQL.
- No se implementó elección automática de primario.
- No se implementaron mecanismos de quorum.
- No se implementó redirección automática de clientes.
- No se acredita integración automática con FastAPI.
- No se garantiza un RPO de cero.
- No se midió el RTO.
- Los cero bytes de diferencia WAL corresponden a una medición puntual.
- pg_rewind determinó que no era necesario efectuar un rebobinado físico.
- No se acredita recuperación de escrituras divergentes realizadas en dos primarios.
- No se acredita alta disponibilidad entre servidores físicos independientes.
- No se acredita un despliegue en producción.
- No se acredita una revisión independiente de otra integrante.
- La primera captura corresponde al estado inicial del repositorio en main y no demuestra la creación de la rama DAT-33.

### Organización de evidencias

| Implementación | Evidencias |
|---|---:|
| Issue #54 — DAT-16 | 20 |
| Issue #69 — DAT-18 | 36 |
| Issue #115 — DAT-33 | 11 |
| Total de evidencias relacionadas | 67 |

Las evidencias anteriores permanecen en sus ubicaciones originales.

Se incorporaron únicamente las 11 capturas correspondientes a las verificaciones complementarias.

No se duplicaron evidencias ni se incorporaron archivos de índices adicionales.

### Trazabilidad

**Issue:** #115 — DAT-33.

**Antecedentes:**

- Issue #51 — DAT-15: Replicación física PostgreSQL.
- Issue #54 — DAT-16: Pérdida del primario y failover manual.
- Issue #66 — DAT-17: Partición de red.
- Issue #69 — DAT-18: Recuperación y resincronización.
- PR #59 — Implementación DAT-16.
- PR #77 — Implementación DAT-18.
- PR #78 — Trazabilidad final DAT-18.
- DEC-018 — Failover manual PostgreSQL.
- DEC-020 — Recuperación y resincronización.

**Rama:** `docs/dat33-promocion-resincronizacion`.

**Implementaciones reutilizadas:**

- database/postgresql/failover_dat16/
- database/postgresql/resincronizacion_dat18/

**Verificador reutilizado:**

- database/postgresql/resincronizacion_dat18/pruebas/03_verificar_resincronizacion.ps1

**Documentación histórica:**

- docs/ingenieria/failover_primario_dat16.md
- docs/ingenieria/bitacora_failover_dat16.md
- docs/ingenieria/resincronizacion_postgresql_dat18.md
- docs/ingenieria/bitacora_resincronizacion_dat18.md

**Documentación consolidada:** docs/ingenieria/promocion_resincronizacion_dat33.md.

**Evidencias históricas:**

- docs/ingenieria/evidencias_ingenieria/issue_54/ — 20 capturas PNG.
- docs/ingenieria/evidencias_ingenieria/issue_69/ — 36 capturas PNG.

**Evidencias complementarias:** docs/ingenieria/evidencias_ingenieria/issue_115/ — 11 capturas PNG.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit documental:** 049c8f2.

**Pull Request:** #117.

## DEC-034 — Modelo documental MongoDB para eventos analíticos semiestructurados

**Fecha:** 30/11/2026.

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr).

**Materia:** Ingeniería de Datos I.

**Rúbrica:** DAT-28.

**Entrega:** Tercera.

**Issue:** #118.

**Estado:** Implementada y validada localmente; PR #120 pendiente de integración.

### Contexto

El proyecto Cafeterías UAA utiliza PostgreSQL como motor principal para almacenar información operacional y relacional.

MongoDB se utiliza como componente complementario para almacenar eventos analíticos semiestructurados y facilitar su procesamiento posterior.

Mediante el Issue #67 y PR #70, el componente Python implementó un repositorio MongoDB, un contrato documental validado mediante Pydantic, procesamiento con pandas y generación de gráficas mediante Matplotlib.

Mediante DAT-30, correspondiente al Issue #110 y PR #111, se comprobó la carga de 100 000 documentos sintéticos en MongoDB.

La decisión DEC-030 documentó la carga, distribución y replicación de datos sintéticos.

DAT-28 requiere definir colecciones y ejemplos sintéticos para la analítica vinculada a cafeterías y productos.

Se identificó la necesidad de conservar la compatibilidad estructural con Python y representar referencias acordes con los identificadores utilizados por PostgreSQL.

### Alternativas consideradas

1. Utilizar exclusivamente la colección documental existente de Python.
2. Modificar directamente el contrato documental de Python para incorporar cafeterías, UUID y campos adicionales.
3. Crear una nueva instancia MongoDB independiente.
4. Reutilizar la infraestructura existente y crear una base experimental con dos modelos documentales complementarios.
5. Duplicar completamente el esquema relacional PostgreSQL en MongoDB.

### Decisión

Se seleccionó la reutilización de la infraestructura MongoDB existente mediante una base experimental independiente denominada cafeterias_dat28_lab.

Se implementaron dos colecciones:

- eventos_consulta.
- eventos_interaccion.

La colección eventos_consulta conserva los ocho campos obligatorios del contrato documental implementado por Python.

La colección eventos_interaccion representa un modelo experimental complementario que incorpora referencias a cafeterías, establecimientos y productos mediante UUID representados como cadenas, campos opcionales y documentos anidados.

Se decidió implementar validadores directamente en MongoDB mediante JSON Schema, además de índices únicos y compuestos.

Se conservaron sin modificaciones las implementaciones existentes de Python y PostgreSQL.

### Justificación

La separación de responsabilidades entre PostgreSQL y MongoDB evita duplicar innecesariamente la información operacional del sistema.

PostgreSQL conserva las entidades relacionales, restricciones transaccionales y relaciones entre registros.

MongoDB permite representar eventos analíticos con estructuras documentales flexibles.

La conservación del modelo documental existente de Python evita introducir cambios incompatibles con el esquema Pydantic y el repositorio PyMongo.

La creación de un modelo complementario permite demostrar el almacenamiento de información semiestructurada sin modificar el contrato existente.

La utilización de una base experimental independiente reduce el riesgo de interferir con otras actividades del proyecto.

### Infraestructura reutilizada

| Recurso | Identificación |
|---|---|
| Motor | MongoDB 8.0.38 |
| Imagen Docker | mongo:8.0.38-noble |
| Contenedor | cafeterias-analitica-mongodb-1 |
| Volumen persistente | cafeterias-analitica_mongo_datos_analiticos |
| Puerto local | 27018 |
| Herramienta de administración | mongosh |
| Base experimental | cafeterias_dat28_lab |
| Primera colección | eventos_consulta |
| Segunda colección | eventos_interaccion |

No se creó una nueva instancia MongoDB.

Se reutilizaron el contenedor y volumen persistente existentes.

### Diagnóstico de infraestructura

El contenedor analítico se encontró inicialmente detenido con estado Exited (255).

No se determinó la causa exacta de la terminación.

Se comprobó la conservación del volumen persistente montado en /data/db.

Se verificó la existencia del archivo .env local y su exclusión mediante Git.

Posteriormente se inició el contenedor existente.

Se comprobó:

- Conexión satisfactoria mediante mongosh.
- Respuesta satisfactoria al comando ping.
- Versión MongoDB 8.0.38.
- Conservación de las bases experimentales anteriores.
- Existencia de los usuarios de aplicación y lectura.
- Conteo inicial de 100 000 documentos DAT-30.

### Separación de bases de datos

| Base de datos | Propósito |
|---|---|
| cafeterias_uaa_analitica | Analítica implementada por Python |
| cafeterias_dat28_lab | Modelo documental experimental DAT-28 |
| cafeterias_dat30_lab | Pruebas de carga de volumen significativo |
| cafeterias_dat27_lab | Pruebas de protección de datos personales |
| cafeterias_uaa_prueba_dat23 | Pruebas originales de respaldo |
| cafeterias_uaa_recovery_dat23 | Pruebas de restauración |

La implementación DAT-28 no utiliza las colecciones anteriores como destino de escritura.

### Compatibilidad con el modelo PostgreSQL

Se revisó el archivo database/postgresql/crear_bd.sql.

| Entidad | Identificador PostgreSQL | Representación experimental MongoDB |
|---|---|---|
| Campus | SMALLINT | int |
| Cafetería | UUID | String con formato UUID |
| Establecimiento | UUID | String con formato UUID |
| Producto | UUID | String con formato UUID |

Los identificadores UUID empleados durante DAT-28 son ficticios.

La comprobación de su formato no implica la existencia de registros correspondientes en PostgreSQL.

No se implementaron claves foráneas entre los motores.

### Compatibilidad con Python

Se revisaron los siguientes archivos existentes:

- backend/mongodb/compose.yaml
- backend/mongodb/init/01-crear-usuario.js
- backend/src/cafeterias_api/schemas/eventos.py
- backend/src/cafeterias_api/repositories/mongodb.py
- backend/src/cafeterias_api/etl/generador_sintetico.py
- backend/src/cafeterias_api/etl/analitica_mongodb.py
- docs/python/analitica_mongodb.md

El contrato documental existente utiliza ocho campos obligatorios y restringe propiedades adicionales mediante Pydantic.

Los identificadores de establecimientos y productos utilizados por el generador sintético Python son enteros.

Se decidió conservar dicho contrato en eventos_consulta.

Las extensiones documentales se incorporaron exclusivamente en eventos_interaccion.

La compatibilidad acreditada es estructural.

No se ejecutó una nueva prueba de integración mediante PyMongo sobre la base experimental DAT-28.

### Modelo documental

| Campo | eventos_consulta | eventos_interaccion |
|---|---|---|
| _id | ObjectId | ObjectId |
| id_evento | int/long positivo | String con patrón DAT28-[0-9]+ |
| fecha_hora_utc | date | date |
| id_campus | int/long positivo | int, valores 1, 2 o 3 |
| id_cafeteria | No admitido | UUID como string obligatorio |
| id_establecimiento | int/long positivo | UUID como string obligatorio |
| id_producto | int/long positivo obligatorio | UUID como string opcional |
| tipo_evento | enum | enum |
| duracion_ms | int/long no negativo | int/long no negativo |
| resultado | ok/error | ok/error |
| sintetico | No admitido | true obligatorio |
| contexto | No admitido | Objeto opcional |

La colección eventos_consulta contiene ocho campos de negocio obligatorios.

La colección eventos_interaccion contiene nueve campos de negocio obligatorios.

El identificador _id es generado por MongoDB.

### Tipos de eventos

Se conservaron los tres tipos establecidos en el contrato de Python:

- consulta_menu.
- consulta_producto.
- consulta_disponibilidad.

No se incorporaron nuevos tipos de eventos incompatibles con dicho contrato.

### Documentos semiestructurados

La colección eventos_interaccion admite el campo opcional contexto.

Cuando este se encuentra presente, requiere el campo plataforma.

Los valores permitidos son:

- movil.
- web.
- escritorio.

Dentro de contexto se admite el objeto opcional filtros.

| Campo | Tipo BSON | Restricción |
|---|---|---|
| disponible | bool | Valor booleano |
| precio_maximo | int/long/double/decimal | Mayor o igual a cero |

La presencia de campos opcionales permite representar diferentes contextos de interacción sin exigir una estructura idéntica para todos los documentos.

Los validadores restringen propiedades adicionales no autorizadas.

### Validación documental

Se implementaron validadores mediante JSON Schema directamente en MongoDB.

| Indicador | eventos_consulta | eventos_interaccion |
|---|---|---|
| Validador | JSON Schema | JSON Schema |
| validationLevel | strict | strict |
| validationAction | error | error |
| Restricción de campos adicionales | Sí | Sí |
| Campos obligatorios | 8 | 9 |
| Campos de negocio opcionales | No | Sí |

Se establecieron restricciones relacionadas con:

- Campos obligatorios.
- Tipos BSON.
- Identificadores positivos.
- Duraciones no negativas.
- Tipos de eventos permitidos.
- Resultados permitidos.
- Formato UUID.
- Identificación de datos sintéticos.
- Estructuras documentales anidadas.

Los identificadores únicos se controlaron mediante índices únicos.

### Índices

| Índice | Claves | eventos_consulta | eventos_interaccion |
|---|---|---|---|
| _id_ | _id | Sí | Sí |
| id_evento_unico | id_evento | Único | Único |
| campus_tipo_evento | id_campus, tipo_evento | Sí | Sí |
| cafeteria_establecimiento_producto | id_cafeteria, id_establecimiento, id_producto | No | Sí |

Se obtuvieron siete índices en total.

Dos corresponden a los índices automáticos _id_.

Los índices adicionales se definieron para garantizar identificadores únicos y facilitar consultas por las dimensiones analíticas consideradas.

No se ejecutaron pruebas explain ni mediciones comparativas de rendimiento.

### Ejemplos sintéticos

Se almacenaron doce documentos de prueba.

| Colección | Documentos |
|---|---:|
| eventos_consulta | 6 |
| eventos_interaccion | 6 |
| Total | 12 |

La colección eventos_interaccion incluye documentos con y sin referencias a productos y documentos con y sin contexto.

Se representaron los tres campus del sistema mediante identificadores sintéticos de laboratorio.

| Campus | Identificador de laboratorio | Eventos |
|---|---:|---:|
| Campus Central | 1 | 2 |
| Posta Zootécnica | 2 | 2 |
| Campus Sur | 3 | 2 |

Los valores no representan estadísticas reales de las cafeterías universitarias.

### Consultas analíticas

Se ejecutaron agregaciones mediante MongoDB para obtener:

- Total de documentos.
- Eventos por campus.
- Eventos por cafetería.
- Eventos por establecimiento.
- Eventos por producto.
- Eventos por tipo.
- Cantidad de resultados exitosos.
- Duración promedio.
- Tipos BSON almacenados.

### Resultados por campus

| Colección | Campus | Total | Éxitos | Duración promedio ms |
|---|---:|---:|---:|---:|
| eventos_consulta | 1 | 3 | 3 | 300 |
| eventos_consulta | 2 | 3 | 2 | 400 |
| eventos_interaccion | 1 | 2 | 2 | 150 |
| eventos_interaccion | 2 | 2 | 2 | 350 |
| eventos_interaccion | 3 | 2 | 1 | 550 |

### Resultados por tipo de evento

Los siguientes resultados se observaron en ambas colecciones.

| Tipo de evento | Total | Éxitos | Duración promedio ms |
|---|---:|---:|---:|
| consulta_menu | 2 | 2 | 250 |
| consulta_producto | 2 | 2 | 350 |
| consulta_disponibilidad | 2 | 1 | 450 |

Las duraciones corresponden a valores sintéticos almacenados en los documentos.

No representan mediciones del rendimiento del motor MongoDB.

### Resultados de flexibilidad documental

La colección eventos_interaccion contiene:

- Tres campus representados.
- Tres cafeterías.
- Tres establecimientos.
- Dos eventos por cafetería.
- Cuatro documentos con referencia a producto.
- Dos documentos sin referencia a producto.
- Cuatro documentos con contexto.
- Dos documentos sin contexto.

La presencia y ausencia de campos opcionales se comprobó mediante consultas y verificaciones de integridad.

### Pruebas negativas

Se comprobaron los siguientes rechazos:

| Verificación | eventos_consulta | eventos_interaccion |
|---|---|---|
| Campo obligatorio ausente | Rechazado | Rechazado |
| Tipo BSON incorrecto | Rechazado | Rechazado |
| Tipo de evento no permitido | Rechazado | Rechazado |
| Campo adicional no autorizado | Rechazado | Rechazado |
| Identificador duplicado | Rechazado | Rechazado |
| Formato UUID incorrecto | No aplica | Rechazado |

Las pruebas de validación esperaban el código de error 121.

Las pruebas de duplicidad esperaban el código de error 11000.

Las pruebas negativas utilizaron identificadores ObjectId independientes.

El verificador contempla retirar exclusivamente el documento inválido de prueba si una inserción que debía rechazarse fuera aceptada.

No se realizaron eliminaciones de documentos válidos.

### Verificación de integridad

Se ejecutó el comando validate con la opción full sobre ambas colecciones.

Se confirmó:

- Seis documentos válidos por colección.
- Validación completa satisfactoria.
- Ausencia de documentos inválidos.
- Rechazo de estructuras incompatibles.
- Rechazo de identificadores duplicados.
- Conservación de los documentos válidos.
- Presencia y ausencia de campos opcionales.
- Representación de los tres campus en eventos_interaccion.

La conservación de los documentos válidos se comprobó mediante la comparación de sus representaciones EJSON antes y después de las pruebas negativas.

### Conservación de DAT-30

Se verificó el conteo de documentos de:

cafeterias_dat30_lab.eventos_sinteticos

| Momento | Documentos |
|---|---:|
| Antes de DAT-28 | 100000 |
| Después de DAT-28 | 100000 |

Se comprobó la conservación de la cantidad de documentos.

No se calculó un hash completo del contenido de DAT-30.

### Resultado automatizado

| Grupo de verificaciones | Aprobadas |
|---|---:|
| eventos_consulta | 8 |
| eventos_interaccion | 11 |
| Conservación del conteo DAT-30 | 1 |
| Total | 20 |

- Verificaciones aprobadas: 20.
- Verificaciones fallidas: 0.
- Código de salida: 0.

### Resumen de pruebas esenciales

| ID | Prueba | Resultado |
|---|---|---|
| P01 | Diagnóstico MongoDB | Satisfactorio |
| P02 | Compatibilidad documental | Satisfactorio dentro del alcance estructural |
| P03 | Creación de colecciones | Satisfactorio |
| P04 | Validación documental | Satisfactorio |
| P05 | Ejemplos sintéticos | Satisfactorio |
| P06 | Consultas analíticas | Satisfactorio |
| P07 | Pruebas negativas e integridad | Satisfactorio |

Se cubrieron siete grupos de pruebas dentro del alcance experimental documentado.

### Incidencias de autenticación

Durante el diagnóstico se obtuvieron errores de autenticación al introducir manualmente la contraseña administrativa.

Se logró establecer la conexión utilizando las variables de entorno existentes del contenedor.

No se publicaron sus valores.

No se modificaron usuarios, contraseñas ni privilegios.

No se reinicializó la instancia MongoDB.

### Incidencias de ejecución

Durante los primeros intentos de ejecución de los scripts JavaScript se obtuvieron los errores:

- TypeError: assert.commandWorked is not a function.
- TypeError: assert.eq is not a function.

Los errores correspondieron a funciones de comprobación incompatibles con el entorno mongosh utilizado.

Se sustituyeron mediante comparaciones y errores explícitos en la versión definitiva de los scripts.

Se verificó la ausencia de referencias a assert en los archivos finales.

Los cuatro scripts definitivos terminaron con código de salida 0.

Las capturas 17 y 18 corresponden al error assert.commandWorked en distintos intentos.

El error assert.eq se documentó mediante la salida de consola compartida durante el desarrollo.

No se eliminaron las bases anteriores para solucionar las incidencias.

### Seguridad y conservación

- Se utilizó infraestructura local de laboratorio.
- Los documentos contienen exclusivamente información sintética.
- Se mantuvo el archivo .env excluido de Git.
- No se publicaron contraseñas explícitas.
- Se conservaron los usuarios y roles existentes.
- No se modificó el backend Python.
- No se modificó el esquema PostgreSQL.
- Se reutilizó el volumen persistente existente.
- No se eliminaron bases de datos anteriores.
- Las escrituras de DAT-28 se limitaron a la base experimental.
- Las pruebas negativas utilizaron documentos independientes.
- Se comprobó la conservación de los documentos válidos.
- Se comprobó el conteo de los documentos DAT-30.

Las pruebas de creación y validación se ejecutaron utilizando la cuenta administrativa del laboratorio.

No se concedieron nuevos privilegios sobre DAT-28 a las cuentas existentes de aplicación y lectura.

### Consecuencias

El proyecto dispone de un modelo documental experimental que conserva la estructura del contrato de Python y permite representar eventos semiestructurados relacionados con cafeterías y productos.

La definición de campos opcionales y documentos anidados demuestra una capacidad complementaria respecto al modelo relacional.

Los validadores documentales permiten rechazar estructuras incompatibles directamente en MongoDB.

Los índices únicos permiten controlar la duplicidad de identificadores.

Las consultas de agregación permiten obtener indicadores analíticos a partir de los documentos almacenados.

La separación experimental evita interferir con las colecciones utilizadas por otras actividades.

Una futura integración con datos reales deberá coordinar el contrato documental, la representación de identificadores y los permisos de acceso con el componente Python.

### Limitaciones

- Las pruebas corresponden a infraestructura local.
- Los datos utilizados son sintéticos.
- Los UUID representan identificadores ficticios.
- No se comprobó la existencia de los UUID en PostgreSQL.
- No existen claves foráneas nativas entre ambos motores.
- No se exige una referencia a producto condicionada al tipo de evento.
- La validación de fechas BSON no comprueba la zona horaria original de entrada.
- No se acredita integración efectiva mediante PyMongo con el nuevo laboratorio.
- No se acredita captura automática de eventos reales desde Flutter o FastAPI.
- No se realizó una segunda ejecución de importación para verificar idempotencia.
- No se ejecutó una prueba negativa específica sobre los filtros anidados.
- No se calculó un hash completo de DAT-30.
- No se volvió a consultar al final la base analítica original de Python.
- No se realizaron mediciones de rendimiento.
- No se comprobó mediante explain la utilización de índices.
- No se acredita replicación MongoDB.
- No se acredita un despliegue en producción.
- No se acredita una revisión independiente de otra integrante.
- No se determinó la causa exacta del estado Exited (255).

### Organización de evidencias

Se incorporaron 32 capturas PNG correspondientes al Issue #118.

| Grupo | Evidencias |
|---|---|
| Diagnóstico inicial | 01–13 |
| Preparación e incidencias | 14–19 |
| Colecciones, validadores e índices | 20–24 |
| Ejemplos sintéticos | 25–27 |
| Consultas analíticas y tipos BSON | 28–31 |
| Verificación automatizada final | 32 |

Se conservaron las capturas originales mediante nombres descriptivos.

No se incorporaron archivos de índices de evidencias adicionales.

### Trazabilidad

**Issue:** #118 — DAT-28.

**Antecedentes:**

- Issue #38 — Arquitectura distribuida.
- Issue #67 — Integración MongoDB y analítica Python.
- PR #70 — Implementación analítica Python.
- Issue #79 — DAT-20.
- Issue #82 — DAT-22.
- Issue #92 — DAT-23.
- Issue #97 — DAT-24.
- Issue #106 — DAT-27.
- Issue #110 — DAT-30.
- PR #111 — Implementación DAT-30.
- DEC-030 — Carga, distribución y replicación de datos sintéticos.

**Rama:** feature/dat28-modelo-analitico-mongodb.

**Implementación:**

- database/mongodb/analitica_dat28/01_crear_colecciones.js
- database/mongodb/analitica_dat28/02_insertar_ejemplos.js
- database/mongodb/analitica_dat28/03_consultas_analiticas.js
- database/mongodb/analitica_dat28/04_verificar_integridad.js
- database/mongodb/analitica_dat28/README.md

**Documentación técnica:** docs/ingenieria/modelo_documental_mongodb_dat28.md.

**Evidencias:** docs/ingenieria/evidencias_ingenieria/issue_118/ — 32 capturas PNG.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit de implementación:** 05b94e4.

**Pull Request:** #120.

## DEC-035: Administración centralizada y acotada de responsables de establecimientos

- **Fecha:** 2026-11-30
- **Responsable(s):** Valeria Bernal Salcedo (propuesta Python); revisión de Ingeniería de Datos y Flutter pendiente.
- **Estado:** Propuesta, hasta aprobación del equipo.
- **Contexto:** El registro público de usuarios del Issue #116 crea exclusivamente `USUARIO_GENERAL`. Los negocios necesitan responsables asignables por establecimiento; las tablas `usuario_rol`, `usuario_establecimiento` e `historial_roles` y el trigger de máximo tres ya existen.
- **Alternativas consideradas:**
  1. Permitir que un usuario se registre como administrador: inseguro por elevación de privilegios desde el cliente.
  2. Administrar roles editando tablas con la cuenta SQL general: amplía permisos y dificulta auditoría.
  3. Preparar un `ADMIN_GENERAL` fuera de Flutter y usar endpoints autenticados conectados a funciones restringidas: opción elegida para el laboratorio.
- **Decisión propuesta:** La primera cuenta `ADMIN_GENERAL` se prepara con un script de inicialización local, contraseña Argon2id y roles 1 y 3; no se permite crear rol 3 desde el registro público. Las operaciones de consulta, asignación y revocación se exponen solo para `ADMIN_GENERAL` con JWT y verificación actual del rol en PostgreSQL. La API utiliza `DATABASE_URL_RESPONSABLES` con una cuenta de permisos mínimos y funciones `SECURITY DEFINER` propiedad de un rol sin `LOGIN`. Cada usuario puede administrar varios establecimientos, con máximo tres responsables por establecimiento. La revocación elimina solamente el vínculo indicado y retira rol 2 únicamente al quedar sin asociaciones.
- **Justificación con datos del sistema:** Se reutilizan `usuario`, `usuario_rol`, `usuario_establecimiento`, `historial_roles` y `trg_validar_limite_administradores`. El Issue #124 reportó 422 pruebas automatizadas aprobadas en local y pruebas de Swagger realizadas por la responsable.
- **Consecuencias y riesgos:** El actor llega a SQL como UUID extraído del JWT por FastAPI; la cuenta SQL técnica no valida criptográficamente `p_actor` y su secreto requiere protección estricta. `historial_roles` refleja cambios del rol 2, no todas las asociaciones particulares por establecimiento. Faltan controles operativos de producción (HTTPS, rotación y recuperación de secretos, límites de frecuencia) y prueba end-to-end Flutter. La revisión independiente de SQL y concurrencia queda coordinada con Ingeniería de Datos.
- **Archivos relacionados:** `database/postgresql/seguridad/permisos_responsables.sql`, `backend/scripts/crear_admin_general_inicial.py`, `backend/src/cafeterias_api/repositories/responsables.py`, `backend/src/cafeterias_api/services/responsables.py`, `backend/src/cafeterias_api/routers/responsables.py` y `docs/python/administracion_responsables.md`.
- **Trazabilidad:** Issue #124; PR pendiente.


## DEC-036 — Alimentación analítica MongoDB independiente de las transacciones PostgreSQL

**Fecha:** 01/12/2026.

**Periodo de ejecución:** 30/11/2026–01/12/2026.

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr).

**Materia:** Ingeniería de Datos I.

**Rúbrica:** DAT-29.

**Categoría:** Analítica.

**Entrega:** Tercera (2026-11-27).

**Issue:** #125.

**Estado:** Implementada y validada localmente; PR #127 pendiente de integración.

### Contexto

El proyecto Cafeterías UAA utiliza PostgreSQL como motor principal para almacenar información operacional y relacional.

MongoDB se utiliza como componente complementario destinado al almacenamiento de eventos analíticos semiestructurados.

Mediante el Issue #67 y PR #70, el componente Python implementó un proceso de alimentación analítica mediante archivos CSV, pandas, Pydantic y PyMongo, acompañado de consultas analíticas y generación de gráficas mediante Matplotlib.

Mediante DAT-28, correspondiente al Issue #118, PR #120 y DEC-034, se implementaron dos colecciones documentales experimentales, validadores JSON Schema, índices y ejemplos sintéticos.

Mediante DAT-30, correspondiente al Issue #110 y PR #111, se comprobó la carga de 100 000 documentos sintéticos.

DAT-29 requiere definir cómo llegan registros a MongoDB para análisis sin alterar las transacciones operacionales.

Se identificó la necesidad de comprobar el proceso de alimentación analítica existente y su independencia respecto a PostgreSQL, evitando duplicar implementaciones y modificar innecesariamente el backend Python.

### Alternativas consideradas

1. Incorporar escrituras MongoDB directamente dentro de las transacciones operacionales PostgreSQL.
2. Desarrollar un nuevo ETL independiente sin reutilizar el componente Python.
3. Implementar un proceso de captura automática mediante colas de eventos.
4. Reutilizar el ETL existente y ejecutar la alimentación analítica como un proceso independiente en una base experimental.
5. Utilizar directamente las colecciones de las actividades DAT-28 y DAT-30 como destino de las pruebas.

### Decisión

Se seleccionó la reutilización del ETL existente de Python mediante un proceso de alimentación analítica independiente de las transacciones PostgreSQL.

Se creó una base de datos experimental denominada cafeterias_dat29_lab.

Se utilizó la colección eventos_consulta como destino de los registros analíticos.

Se creó una cuenta denominada dat29_etl, con el rol readWrite limitado a dicha base experimental.

Se utilizaron veinte eventos sintéticos deterministas y se prepararon scripts complementarios para comprobar:

- Alimentación analítica.
- Validación de archivos.
- Idempotencia.
- Independencia transaccional.
- Indisponibilidad de MongoDB.
- Recuperación e integridad.

No se modificaron los componentes existentes del backend Python.

No se modificó el esquema relacional PostgreSQL.

### Justificación

La reutilización del ETL existente evita duplicar componentes y conserva la compatibilidad con el contrato documental implementado por Python.

La ejecución independiente permite separar la alimentación analítica de las operaciones transaccionales del sistema.

Una falla durante la importación MongoDB no debe modificar directamente los registros operacionales almacenados en PostgreSQL.

La utilización de una base experimental independiente reduce el riesgo de interferir con los documentos y colecciones de actividades anteriores.

La utilización de identificadores únicos y operaciones upsert permite repetir importaciones con contenido idéntico sin generar documentos duplicados.

La implementación experimental permite verificar el proceso solicitado por DAT-29 sin introducir una dependencia obligatoria de MongoDB en las transacciones operacionales.

### Separación de responsabilidades

#### PostgreSQL

Permanece como fuente principal de información operacional.

- Campus.
- Cafeterías.
- Establecimientos.
- Productos.
- Menús.
- Ingredientes.
- Usuarios.
- Roles.
- Pedidos.
- Pagos simulados.
- Foros.

#### MongoDB

Funciona como componente complementario para almacenar registros analíticos.

- Eventos de consulta.
- Identificadores de referencia.
- Fechas de eventos.
- Tipos de eventos.
- Duraciones.
- Resultados de consultas.

La alimentación analítica experimental no realiza escrituras sobre las tablas operacionales PostgreSQL.

### Infraestructura utilizada

| Recurso | Identificación |
|---|---|
| MongoDB | 8.0.38 |
| Imagen Docker | mongo:8.0.38-noble |
| Contenedor MongoDB | cafeterias-analitica-mongodb-1 |
| Proyecto Docker Compose | cafeterias-analitica |
| Servicio | mongodb |
| Puerto local | 127.0.0.1:27018 |
| Volumen persistente | cafeterias-analitica_mongo_datos_analiticos |
| Destino del montaje | /data/db |
| Base experimental | cafeterias_dat29_lab |
| Colección | eventos_consulta |
| Cuenta analítica | dat29_etl |
| PostgreSQL | 18.7 |
| Nodo PostgreSQL | cafeterias-dat18-n1r |
| Base PostgreSQL | dat18_lab |
| Usuario PostgreSQL | dat18 |
| Tabla de referencia | prueba_resincronizacion_dat18 |
| Python | 3.13.15 |
| Entorno virtual | .venv |

Se reutilizó la infraestructura existente de las actividades anteriores.

### Entorno Python

Se identificó un entorno virtual localizado en la raíz del repositorio.

Inicialmente se obtuvo un error ModuleNotFoundError al intentar importar PyMongo utilizando el intérprete global.

La activación del entorno virtual resolvió el problema.

No fue necesario instalar dependencias adicionales.

### Dependencias verificadas

| Biblioteca | Versión |
|---|---|
| PyMongo | 4.20.2 |
| pandas | 2.3.3 |
| Pydantic | 2.14.4 |
| Matplotlib | 3.11.2 |
| Psycopg | 3.3.9 |

Se verificó la importación del paquete cafeterias_api desde backend/src/cafeterias_api/.

### Componentes reutilizados

- backend/mongodb/compose.yaml
- backend/src/cafeterias_api/etl/analitica_mongodb.py
- backend/src/cafeterias_api/etl/generador_sintetico.py
- backend/src/cafeterias_api/repositories/mongodb.py
- backend/src/cafeterias_api/schemas/eventos.py
- docs/python/analitica_mongodb.md

Los scripts DAT-29 importan directamente las funciones y clases existentes.

No se desarrolló un segundo ETL completo.

### Separación de bases de datos

| Base | Propósito |
|---|---|
| cafeterias_uaa_analitica | Analítica implementada por Python |
| cafeterias_dat28_lab | Modelo documental semiestructurado |
| cafeterias_dat29_lab | Alimentación analítica e independencia transaccional |
| cafeterias_dat30_lab | Carga de volumen significativo |
| dat18_lab | Laboratorio PostgreSQL de resincronización |

Las escrituras analíticas de DAT-29 se limitaron a cafeterias_dat29_lab.

### Cuenta analítica

Se creó el usuario dat29_etl con el siguiente alcance:

| Usuario | Rol | Base |
|---|---|---|
| dat29_etl | readWrite | cafeterias_dat29_lab |

Se identificaron los mecanismos de autenticación SCRAM-SHA-1 y SCRAM-SHA-256.

La contraseña se introdujo mediante un prompt.

No se almacenó la contraseña en los scripts ni en el repositorio.

No se modificaron las cuentas de actividades anteriores.

El rol asignado se limita a la base experimental.

No se realizó una prueba específica de acceso denegado a otras bases con esta cuenta.

### Proceso de alimentación analítica

El origen experimental corresponde a un archivo CSV temporal generado mediante veinte registros sintéticos deterministas.

Se estableció el siguiente proceso:

1. Generar los registros sintéticos.
2. Construir el archivo CSV.
3. Validar los encabezados.
4. Verificar campos obligatorios.
5. Verificar tipos de datos.
6. Validar fechas UTC.
7. Validar tipos de eventos y resultados permitidos.
8. Detectar identificadores duplicados en el archivo.
9. Transformar los registros en documentos.
10. Procesar los documentos por lotes.
11. Validar los documentos mediante Pydantic.
12. Almacenar los documentos mediante PyMongo.
13. Ejecutar consultas analíticas.
14. Comprobar la integridad de los resultados.

Se utilizaron lotes de cinco documentos.

La validación completa del archivo se realiza antes de iniciar la escritura de los lotes.

### Contrato documental

Se reutilizó el contrato de ocho campos implementado por Python.

| Campo | Representación |
|---|---|
| id_evento | Entero positivo |
| fecha_hora_utc | Fecha BSON |
| id_campus | Entero positivo |
| id_establecimiento | Entero positivo |
| id_producto | Entero positivo |
| tipo_evento | Tipo permitido |
| duracion_ms | Entero no negativo |
| resultado | ok/error |

Los identificadores son exclusivamente sintéticos.

No se utilizó la extensión UUID implementada experimentalmente en DAT-28.

No se comprobó integridad referencial entre PostgreSQL y MongoDB.

### Índices e idempotencia

Se reutilizaron los índices definidos por el repositorio MongoDB de Python.

| Índice | Claves | Propósito |
|---|---|---|
| id_evento_unico | id_evento | Control de identificadores duplicados |
| campus_tipo_evento | id_campus, tipo_evento | Facilitar agrupaciones y consultas |

El repositorio utiliza operaciones UpdateOne con upsert=True.

La operación permite insertar documentos cuando el identificador no existe y actualizar documentos existentes cuando corresponde.

La importación repetida del mismo contenido no genera documentos duplicados.

Un identificador existente con contenido diferente puede provocar la actualización del documento.

No se garantiza inmutabilidad absoluta de los eventos ni entrega exactamente una vez.

### P01 — Diagnóstico de infraestructura

Se comprobó:

- Existencia del contenedor MongoDB.
- Existencia del volumen persistente original.
- Disponibilidad de PostgreSQL.
- Identificación del nodo N1-R como primario.
- Disponibilidad de la réplica N1.
- Replicación física asíncrona en estado streaming.
- Conservación de cuatro registros DAT-18.
- Disponibilidad del entorno virtual Python.
- Disponibilidad de las bibliotecas necesarias.
- Comunicación con MongoDB mediante PyMongo.
- Autenticación de la cuenta analítica DAT-29.

#### Conteos iniciales

| Colección | Documentos |
|---|---:|
| DAT-28 eventos_consulta | 6 |
| DAT-28 eventos_interaccion | 6 |
| DAT-29 eventos_consulta | 0 |
| DAT-30 eventos_sinteticos | 100000 |

Resultado P01: satisfactorio.

### P02 — Alimentación analítica

Se ejecutó el script:

database/mongodb/alimentacion_dat29/01_alimentacion.py

Se generaron veinte eventos sintéticos con identificadores del 1 al 20.

Se utilizaron archivos CSV temporales.

La primera importación devolvió:

(20, 20, 0)

| Indicador | Resultado |
|---|---:|
| Eventos procesados | 20 |
| Documentos nuevos | 20 |
| Documentos existentes | 0 |
| Documentos almacenados | 20 |

Se comprobó la coincidencia de los identificadores esperados.

Resultado P02: satisfactorio.

### P03 — Validación de registros

Se prepararon tres archivos inválidos mediante la modificación de la última fila del conjunto original.

| Archivo de prueba | Incidencia | Resultado |
|---|---|---|
| tipo_invalido | Tipo de evento desconocido | Rechazado |
| duplicado | Identificador repetido dentro del CSV | Rechazado |
| campo_vacio | Campo obligatorio id_producto vacío | Rechazado |

Los tres archivos fueron rechazados por la validación previa del ETL.

Después de cada rechazo se compararon los documentos almacenados con su referencia inicial.

Se comprobó que los campos de negocio permanecieron sin cambios.

Resultado P03: satisfactorio.

### P04 — Idempotencia

Se repitió la importación del mismo archivo sintético.

El resultado fue:

(20, 0, 20)

| Indicador | Resultado |
|---|---:|
| Eventos procesados | 20 |
| Documentos nuevos | 0 |
| Documentos existentes | 20 |
| Total final | 20 |
| Duplicados generados | 0 |

Se comprobó la conservación del contenido de los documentos, excluyendo el identificador interno _id en esta prueba.

El script 01 terminó con código de salida 0.

Resultado P04: satisfactorio.

### Resultados analíticos

#### Eventos por tipo

| Tipo de evento | Total | Duración promedio sintética ms |
|---|---:|---:|
| consulta_menu | 7 | 100 |
| consulta_producto | 7 | 110 |
| consulta_disponibilidad | 6 | 105 |
| Total | 20 | |

#### Resultados por campus de laboratorio

| Campus | Eventos | Éxitos | Errores sintéticos |
|---|---:|---:|---:|
| 1 | 7 | 6 | 1 |
| 2 | 7 | 5 | 2 |
| 3 | 6 | 5 | 1 |
| Total | 20 | 16 | 4 |

Los cuatro eventos con resultado error forman parte de los datos sintéticos.

No representan errores de ejecución del ETL.

Las duraciones almacenadas son valores sintéticos y no mediciones de rendimiento del motor.

### P05 — Independencia transaccional

Se ejecutó:

database/mongodb/alimentacion_dat29/02_independencia_recuperacion.py

Inicialmente se compararon los veinte documentos MongoDB con los registros CSV reconstruidos.

Se verificó el estado primario del nodo PostgreSQL N1-R.

Se obtuvo una referencia completa de los cuatro registros existentes en prueba_resincronizacion_dat18.

Se realizó una nueva importación analítica.

Resultado:

(20, 0, 20)

Se verificó:

- Conservación de los documentos MongoDB.
- Conservación de los identificadores PostgreSQL.
- Conservación de las descripciones PostgreSQL.
- Conservación de las fechas de creación PostgreSQL.
- Ausencia de modificaciones sobre los cuatro registros de referencia.

Resultado P05: satisfactorio.

### P06 — Indisponibilidad del componente analítico

Se detuvo temporalmente el contenedor MongoDB en un entorno local controlado.

Se verificó que el contenedor permaneciera detenido.

Se intentó ejecutar nuevamente el proceso de importación analítica.

La importación presentó el error esperado:

ServerSelectionTimeoutError.

Mientras MongoDB permanecía detenido, se ejecutó una transacción independiente sobre PostgreSQL.

La transacción comprendió:

- BEGIN.
- Creación de una tabla temporal.
- INSERT.
- COMMIT.
- Consulta del registro insertado.

La tabla temporal utilizó ON COMMIT PRESERVE ROWS.

Se confirmó la existencia del registro temporal después del COMMIT.

La tabla temporal desapareció al finalizar la sesión.

Se comprobó que los cuatro registros históricos DAT-18 permanecieron sin cambios.

Resultado P06: satisfactorio.

### Incidencia durante la recuperación MongoDB

El script 02 intentó restaurar el contenedor MongoDB mediante docker start dentro de un bloque finally.

Sin embargo, la conexión posterior no pudo establecerse.

Se obtuvieron:

- ServerSelectionTimeoutError.
- WinError 10061.
- Contenedor MongoDB en estado exited.

Inicialmente se consideró la posibilidad de un tiempo insuficiente de espera para el arranque.

Se propuso una versión alternativa del script con un periodo de espera mayor.

Dicha versión no fue ejecutada.

La revisión posterior de los logs permitió identificar un problema distinto.

El motor MongoDB reportó:

Failed to unlink socket file.

Archivo afectado:

/tmp/mongodb-27017.sock

Error:

Operation not permitted.

Fatal assertion:

40486.

La causa inmediata del fallo de arranque fue la imposibilidad de eliminar el socket temporal.

No se determinó el propietario del archivo ni la causa raíz del problema de permisos.

El aumento del tiempo de espera no solucionaba esta incidencia.

### Decisión de recuperación

Se decidió recuperar MongoDB mediante la recreación exclusiva de su contenedor, conservando el volumen persistente existente.

Antes de ejecutar la recreación se comprobó:

- Existencia del volumen original.
- Montaje del volumen en /data/db.
- Existencia del archivo .env.
- Configuración original de Docker Compose.
- Identificación del proyecto cafeterias-analitica.
- Identificación del servicio mongodb.
- Disponibilidad de la imagen MongoDB local.

Se utilizó el siguiente comando desde backend/mongodb:

docker compose up -d --force-recreate --no-deps --pull never mongodb

La operación recreó el contenedor utilizando la configuración existente.

Se conservó el volumen:

cafeterias-analitica_mongo_datos_analiticos.

No se ejecutaron operaciones de eliminación de volúmenes.

No se eliminaron las bases anteriores.

No se modificó el archivo compose.yaml.

Posteriormente se verificaron:

- Estado running del contenedor.
- Conservación del montaje /data/db.
- Respuesta satisfactoria al comando ping.
- Disponibilidad de las colecciones.
- Conservación de los conteos.
- Reconexión mediante PyMongo.

### P07 — Recuperación e integridad

Se decidió completar la prueba de recuperación mediante un script independiente, evitando detener nuevamente MongoDB.

Se implementó:

database/mongodb/alimentacion_dat29/03_verificar_recuperacion.py

El script reutiliza funciones de los scripts anteriores sin ejecutar sus funciones main.

Se reconstruyeron los veinte registros originales mediante los mismos valores deterministas.

Se comprobó:

- Conexión autenticada mediante PyMongo.
- Coincidencia de los veinte documentos recuperados con los registros de origen.
- Conservación del índice único id_evento.
- Conservación de los cuatro registros PostgreSQL respecto a la referencia anterior al fallo.
- Permanencia de N1-R como nodo primario.
- Reintento satisfactorio de la importación.
- Conservación de los documentos completos antes y después del reintento.
- Ausencia de documentos duplicados.

#### Resultado del reintento

(20, 0, 20)

| Indicador | Resultado |
|---|---:|
| Eventos procesados | 20 |
| Documentos nuevos | 0 |
| Documentos existentes | 20 |
| Total final | 20 |
| Duplicados | 0 |
| Registros PostgreSQL conservados | 4 |
| Código de salida | 0 |

Resultado P07: satisfactorio.

### Conservación de datos MongoDB

| Actividad | Colección | Conteo inicial | Conteo final |
|---|---|---:|---:|
| DAT-28 | eventos_consulta | 6 | 6 |
| DAT-28 | eventos_interaccion | 6 | 6 |
| DAT-29 | eventos_consulta | 0 | 20 |
| DAT-30 | eventos_sinteticos | 100000 | 100000 |
| Total | | 100012 | 100032 |

La conservación de DAT-28 y DAT-30 se comprobó mediante conteos.

No se calculó un hash completo de estas colecciones.

La conservación de los campos de negocio DAT-29 se comprobó respecto a los registros de origen.

Los documentos completos DAT-29, incluyendo _id, se compararon antes y después del reintento posterior a la recuperación.

No se comprobó la identidad de los ObjectId anteriores al fallo respecto a los posteriores.

### Resumen de pruebas esenciales

| ID | Prueba | Resultado |
|---|---|---|
| P01 | Diagnóstico | Satisfactorio |
| P02 | Alimentación analítica | Satisfactorio |
| P03 | Validación de registros | Satisfactorio |
| P04 | Idempotencia | Satisfactorio |
| P05 | Independencia transaccional | Satisfactorio |
| P06 | Indisponibilidad analítica | Satisfactorio |
| P07 | Recuperación e integridad | Satisfactorio |

Se cubrieron siete grupos de pruebas dentro del alcance experimental documentado.

El script 02 no terminó satisfactoriamente como ejecución integral debido a la incidencia de recuperación.

P05 y P06 quedaron comprobadas mediante su ejecución.

P07 se completó mediante el procedimiento manual y el script 03.

### Incidencias adicionales

#### Entorno virtual

La importación de PyMongo falló inicialmente por utilizar el intérprete global.

La activación de .venv solucionó el problema.

#### Interpretación de comandos MongoDB

Un comando con --eval presentó problemas de interpretación de comillas entre PowerShell y sh.

Se sustituyó por consultas interactivas mediante mongosh.

#### Conexión PostgreSQL

Los primeros intentos de conexión utilizaron variables de entorno y usuarios incorrectos.

Se consultaron los archivos originales de DAT-18.

Se estableció correctamente la conexión mediante el usuario dat18 y la base dat18_lab.

#### Archivos temporales

Los CSV utilizados durante las pruebas se generaron mediante TemporaryDirectory.

Los archivos fueron eliminados automáticamente al finalizar los scripts.

Para P07 se reconstruyeron los mismos veinte registros mediante valores deterministas.

### Seguridad y conservación

- Se utilizaron exclusivamente datos sintéticos.
- No se almacenaron contraseñas en los scripts.
- No se publicaron credenciales explícitas.
- Se mantuvo excluido de Git el archivo .env.
- Se creó una cuenta analítica limitada a DAT-29.
- No se modificaron las cuentas anteriores.
- No se modificó el backend Python.
- No se modificó el esquema PostgreSQL.
- No se eliminaron volúmenes persistentes.
- No se eliminaron bases de datos de actividades anteriores.
- Se conservaron los cuatro registros PostgreSQL de referencia.
- Se verificaron los conteos de DAT-28 y DAT-30.
- Se recuperó el servicio MongoDB.
- No se volvió a provocar una interrupción innecesaria.

### Consecuencias

El proyecto dispone de un proceso reproducible de alimentación analítica mediante la reutilización del ETL existente.

La validación previa permite rechazar archivos inválidos antes de iniciar las escrituras analíticas.

La utilización de índices únicos y operaciones upsert permite repetir importaciones con contenido idéntico sin generar duplicados.

Las pruebas demuestran que una indisponibilidad del componente MongoDB no impidió ejecutar una transacción independiente en el laboratorio PostgreSQL.

Se comprobó que los cuatro registros históricos PostgreSQL permanecieron sin cambios.

La incidencia de recuperación permitió identificar y documentar un procedimiento adicional de restauración del contenedor conservando el volumen persistente.

Una futura integración con eventos reales deberá coordinar el contrato documental, los identificadores UUID, los permisos y el mecanismo de captura con los componentes Python y Flutter.

### Limitaciones

- Las pruebas se realizaron en infraestructura local.
- Los eventos utilizados son sintéticos.
- No se acredita captura automática de eventos desde Flutter o FastAPI.
- No se acredita integración con transacciones reales de pedidos.
- No se acredita sincronización automática entre PostgreSQL y MongoDB.
- No se implementaron colas de eventos.
- No se acredita una transacción distribuida entre ambos motores.
- No se garantiza entrega exactamente una vez.
- No se garantiza atomicidad completa de la importación ante fallos durante las escrituras por lotes.
- La idempotencia se comprobó utilizando contenido idéntico.
- Un identificador existente con contenido diferente puede actualizarse.
- No se acredita la instalación de los validadores JSON Schema de DAT-28 en la colección DAT-29.
- No se comprobó integridad referencial entre motores.
- No se utilizó la extensión documental UUID de DAT-28.
- No se comprobó experimentalmente el acceso denegado de dat29_etl a otras bases.
- La conservación de DAT-28 y DAT-30 se comprobó mediante conteos.
- No se calculó un hash completo de dichas colecciones.
- No se comprobó la identidad de los ObjectId DAT-29 antes y después de la interrupción.
- No se determinó la causa raíz del problema de permisos del socket.
- El script 02 no concluyó satisfactoriamente como ejecución integral.
- La recuperación final requirió una intervención manual.
- No se acredita aislamiento absoluto respecto a recursos compartidos.
- No se realizaron mediciones de rendimiento.
- No se acredita un despliegue en producción.
- No se acredita una revisión independiente de otra integrante.

### Organización de evidencias

Se incorporaron 25 capturas PNG correspondientes al Issue #125.

| Evidencias | Contenido |
|---|---|
| 01–12 | Diagnóstico y configuración |
| 13 | Alimentación, validación e idempotencia |
| 14 | Independencia transaccional, indisponibilidad y fallo de recuperación |
| 15 | MongoDB detenido |
| 16–18 | Recreación y conservación del volumen |
| 19–21 | Reconexión y conteos |
| 22–23 | Revisión de archivos y código |
| 24–25 | Resultados finales de P07 |

Las evidencias se organizaron según la secuencia de actividades.

Las capturas 24 y 25 corresponden a la misma ejecución satisfactoria de P07.

No se contabilizaron como pruebas independientes.

El detalle del log del socket y algunas incidencias iniciales se documentaron mediante las salidas de consola compartidas durante el desarrollo.

No se incorporaron archivos indice.md.

### Trazabilidad

**Issue:** #125 — DAT-29.

**Antecedentes:**

- Issue #38 — Arquitectura distribuida.
- Issue #67 — Integración MongoDB y analítica Python.
- PR #70 — Implementación analítica Python.
- Issue #69 — DAT-18: Resincronización PostgreSQL.
- Issue #97 — DAT-24: Roles y privilegios.
- Issue #106 — DAT-27: Protección de datos personales.
- Issue #110 — DAT-30: Carga de datos sintéticos.
- PR #111 — Implementación DAT-30.
- Issue #115 — DAT-33: Promoción y resincronización PostgreSQL.
- PR #117 — Implementación DAT-33.
- Issue #118 — DAT-28: Modelo documental MongoDB.
- PR #120 — Implementación DAT-28.
- DEC-030 — Carga y distribución de datos sintéticos.
- DEC-033 — Consolidación de promoción y resincronización PostgreSQL.
- DEC-034 — Modelo documental MongoDB.

**Rama:** feature/dat29-alimentacion-analitica-mongodb.

**Implementación y pruebas:**

- database/mongodb/alimentacion_dat29/01_alimentacion.py
- database/mongodb/alimentacion_dat29/02_independencia_recuperacion.py
- database/mongodb/alimentacion_dat29/03_verificar_recuperacion.py
- database/mongodb/alimentacion_dat29/README.md

**Documentación técnica:** docs/ingenieria/alimentacion_analitica_dat29.md.

**Diagrama:** docs/ingenieria/diagramas/flujo_alimentacion_analitica_dat29.svg.

**Evidencias:** docs/ingenieria/evidencias_ingenieria/issue_125/ — 25 capturas PNG.

**Bitácora IA:** docs/bitacora_ia.md.

**Commit de implementación:** 23c29ce.

**Pull Request:** #127.

## DEC-037 — Validación consolidada de consultas distribuidas PostgreSQL

**Fecha:** 01/12/2026.

**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr).

**Materia:** Ingeniería de Datos I.

**Rúbrica:** DAT-31.

**Categoría:** Validación.

**Entrega:** Final (2026-12-04).

**Issue:** #128.

**Estado:** Implementada y validada localmente; PR #129 pendiente de integración.

### Contexto

DAT-31 requiere documentar casos de prueba y resultados de lectura local y global, disponibilidad y conciliación de datos según el alcance del proyecto Cafeterías UAA.

Las actividades anteriores proporcionaron fragmentación horizontal de pedidos, fragmentación derivada de detalles, directorio centralizado de fragmentos, consultas dirigidas, carga significativa de eventos sintéticos, replicación física asíncrona, partición de red, failover manual y resincronización. Se identificó que duplicar estos laboratorios no aportaría una validación adicional proporcional al esfuerzo ni al riesgo de alterar los datos existentes.

### Alternativas consideradas

1. Crear un laboratorio distribuido nuevo y repetir las cargas, fallos y recuperaciones.
2. Consolidar únicamente resultados históricos, sin verificar el estado actual.
3. Reutilizar los laboratorios existentes, ejecutar verificaciones complementarias de lectura y una interrupción controlada de un fragmento, y documentar los antecedentes históricos pertinentes.
4. Incorporar un coordinador SQL distribuido nativo o réplicas por campus como ampliación de alcance.

### Decisión

Se seleccionó la tercera alternativa. Se reutilizan los laboratorios PostgreSQL de fragmentación DAT-11/DAT-32 y resincronización DAT-18, con DAT-17 como antecedente histórico. La coordinación de consultas se realiza mediante PowerShell, Docker y psql. La reconstrucción global no se presenta como una consulta SQL distribuida nativa ni como una instantánea transaccional global.

Se utiliza N0 como directorio y referencia de los 100 000 eventos DAT-30. Se consultan los fragmentos físicos N1, N2 y N3 y se comparan los conteos e identificadores únicos, así como hashes de contenido por campus. La copia de N0 no se suma como eventos independientes.

Ante la indisponibilidad de un fragmento, las consultas dirigidas a nodos disponibles pueden continuar de forma independiente. La reconstrucción global debe fallar explícitamente si no puede acceder a un fragmento, en lugar de presentar un resultado incompleto como satisfactorio. No se utiliza la referencia N0 como sustituto de un fragmento caído.

### Justificación

- Reutilizar implementaciones y evidencias ya versionadas.
- Comprobar el estado actual de los datos y la infraestructura.
- Diferenciar lectura local, reconstrucción global y conciliación.
- Demostrar la disponibilidad parcial sin afirmar disponibilidad global completa.
- Reducir el riesgo de alterar esquemas, datos y volúmenes existentes.
- Mantener la reproducibilidad mediante scripts y documentación técnica.
- Distinguir las pruebas nuevas de las históricas y las limitaciones del laboratorio.

### Infraestructura utilizada

| Nodo | Contenedor | Base de datos | Función |
|---|---|---|---|
| N0 | cafeterias-dat11-n0 | cafeterias_n0 | Directorio y referencia DAT-30 |
| N1 | cafeterias-dat11-n1 | cafeterias_n1 | Campus Central |
| N2 | cafeterias-dat11-n2 | cafeterias_n2 | Posta Zootécnica |
| N3 | cafeterias-dat11-n3 | cafeterias_n3 | Campus Sur |
| N1-R (DAT-18) | cafeterias-dat18-n1r | dat18_lab | Primario recuperado |
| N1 (DAT-18) | cafeterias-dat18-n1 | dat18_lab | Réplica física |

Los cuatro nodos de fragmentación utilizan instancias independientes y volúmenes propios `cafeterias-uaa-dat11_dat11_n0` a `cafeterias-uaa-dat11_dat11_n3`, montados en `/var/lib/postgresql`. DAT-18 constituye un laboratorio separado. DAT-17 permaneció detenido durante DAT-31. No se modificó MongoDB.

### Casos de prueba y resultados

| ID | Prueba | Modalidad | Resultado observado | Evidencias |
|---|---|---|---|---|
| P01 | Diagnóstico de infraestructura | Actual | Cuatro nodos disponibles y seis fragmentos registrados | 01–06 |
| P02 | Lecturas locales | Actual | Campus 1, 2 y 3 correctos; campus 99 rechazado con código 2 | 07–10 |
| P03 | Lectura global | Actual | Tres pedidos y tres detalles, total 270.00, sin huérfanos | 11–13 |
| P04 | Conciliación inicial | Actual | 100 000 eventos, tres hashes coincidentes | 14–16 |
| P05 | Disponibilidad parcial | Actual | N2 y reconstrucción global fallan; N1 y N3 disponibles | 17–21 |
| P06 | Recuperación y conciliación | Actual | N2 recuperado, consultas y hashes conservados | 22–28 |
| P07 | Partición de red | Histórica | Disponibilidad local, desfase y convergencia DAT-17 | Issue #66 |
| P08 | Conciliación de réplicas | Actual | Cuatro registros coincidentes, 20 verificaciones aprobadas | 29–31 |

Resultado: ocho grupos cubiertos satisfactoriamente dentro del alcance experimental, siete actuales y uno histórico. No se contabilizan evidencias históricas como nuevas ejecuciones.

### Lectura local y reconstrucción global

El directorio `public.directorio_fragmentos` de N0 conservó seis entradas: tres de `pedido` y tres de `detalle_pedido`. Las consultas dirigidas devolvieron un pedido y un detalle por campus, dos unidades a 45.00 y un importe de 90.00 por pedido. Los tres pedidos estaban en estado PENDIENTE.

El script de reconstrucción confirmó completitud, disyunción y ubicación correcta de los tres pedidos, con código de salida 0. Las consultas complementarias confirmaron tres detalles, seis unidades, importe y subtotal global de 270.00, cero detalles huérfanos y cero pedidos fuera del fragmento.

La consulta del campus 99 devolvió código 2 sin consultar los nodos de campus.

### Conciliación de datos DAT-30

| Campus | Conteo inicial y final en N0 y fragmento | MD5 inicial y final |
|---|---:|---|
| 1 — Central | 33334 | `4b985d81380a2a18f42e19286e8ae13d` |
| 2 — Posta Zootécnica | 33333 | `fcf2f366e74992f89032ffbf109ebde7` |
| 3 — Sur | 33333 | `6049839a2521759e03b7c1d898d06b90` |

N0 conservó 100 000 identificadores únicos. Los fragmentos sumaron 100 000 eventos, con cero duplicados locales y correspondencia exclusiva por campus. Se comparó MD5 de JSON ordenado por `id_evento` con zona horaria UTC. Los conteos y hashes coincidieron antes y después de la interrupción. La unicidad global se infiere de la coincidencia con N0, no de una unión explícita de identificadores de los tres nodos. MD5 se utiliza como comparación experimental, no como garantía criptográfica contra alteraciones maliciosas.

### Disponibilidad parcial y recuperación

Se detuvo exclusivamente `cafeterias-dat11-n2` mediante `docker stop`. N2 presentó Exited (0); N0, N1 y N3 permanecieron saludables. El directorio conservó los metadatos de N2, pero la consulta a su contenedor falló.

| Operación durante la interrupción | Código | Resultado |
|---|---:|---|
| Consulta dirigida N2 | 1 | Fallo esperado |
| Consulta dirigida N1 | 0 | Disponible |
| Consulta dirigida N3 | 0 | Disponible |
| Reconstrucción global | 1 | Fallo esperado |

La reconstrucción se detuvo al consultar N2; no consultó N3 ni devolvió resultados parciales como completos. N3 fue comprobado por separado.

Se restableció N2 mediante `docker start`, conservando su volumen original. Se verificó la recuperación de consultas locales y globales, tres pedidos y su importe global, seis entradas del directorio, los conteos y hashes DAT-30 y los cuatro nodos saludables al final. No se midió el tiempo de recuperación. No se demostró recuperación automática de fragmentos mediante réplicas.

### Partición de red histórica

Se reutilizó DAT-17 (Issue #66, DEC-019), sin repetir la interrupción de red.

| Indicador histórico | Antes | Durante | Después |
|---|---:|---:|---:|
| Registros en primario | 2 | 3 | 3 |
| Registros en réplica | 2 | 2 | 3 |
| Diferencia WAL observada | 0 bytes | 776 bytes | 0 bytes |

La réplica conservó lecturas locales, presentó desfase temporal y rechazó escrituras; al restablecer la comunicación se observó convergencia. Las 15 verificaciones históricas fueron satisfactorias. Las mediciones WAL corresponden al escenario observado y no implican disponibilidad o consistencia fuerte general.

### Conciliación de réplicas

En DAT-18 se verificaron N1-R como primario y N1 como réplica, ambos saludables, timeline 2 y streaming asíncrono. Coincidieron los cuatro registros de prueba, incluidos identificadores, descripciones y fechas. El verificador `03_verificar_resincronizacion.ps1` confirmó 20 verificaciones aprobadas, cero fallidas y código 0, incluyendo roles, identidad del clúster, permisos previamente revocados, ausencia del registro 5 y alcance del WAL de referencia.

La consulta manual utilizó `BEGIN READ ONLY`, por lo que ambos nodos mostraron `transaction_read_only = on` dentro de esa transacción. El verificador independiente confirmó que el primario permite escritura y la réplica permanece de solo lectura. No se realizó nuevo failover ni nueva escritura de prueba.

### Scripts complementarios y validaciones

| Archivo | Resultado | Evidencias |
|---|---|---|
| `01_verificar_integridad.sql` | Ejecutado satisfactoriamente en los tres nodos | 32–33 |
| `02_verificar_conciliacion.ps1` | Código 1 inicial; código 0 tras corrección, seis comparaciones satisfactorias | 34, 38 |
| `03_verificar_disponibilidad.ps1` | Escenario Normal satisfactorio, código 0 | 34–37 |

El escenario `N2Detenido` del script 03 no se ejecutó independientemente. La prueba de indisponibilidad está respaldada por la ejecución de los scripts originales durante P05.

### Incidencia INC-01 — Falso negativo de conciliación

El script 02 inicialmente informó una diferencia en N1 aunque la fila y el hash coincidían con N0. La emisión de un único campus desde una expresión condicional de PowerShell podía convertir el resultado en un escalar y alterar la clave de comparación.

Se sustituyó la asignación original por la siguiente expresión, garantizando un arreglo:

```powershell
$campuses = @(if ($n -eq 0) { '1'; '2'; '3' } else { [string]$n })
```

La segunda ejecución confirmó los seis grupos comparados, los 100 000 eventos y código de salida 0. No se observó afectación a los datos. Las capturas 34 y 38 documentan el fallo y la ejecución corregida; no existe una captura independiente de la edición del código.

### Consecuencias y limitaciones

**Positivas:**

- Se demuestra lectura local y reconstrucción lógica global en el laboratorio.
- Se distingue la disponibilidad parcial de la disponibilidad global.
- Se comprueba la conservación de los eventos mediante conteos y hashes por campus.
- Se reutiliza la infraestructura y se mantienen las evidencias anteriores sin duplicarlas.
- Se documentan procedimientos reproducibles y la incidencia resuelta.

**Limitaciones:**

- Los laboratorios se ejecutan en una sola computadora y son independientes.
- No se acredita una réplica integrada por cada campus, un coordinador SQL distribuido nativo ni postgres_fdw.
- No se garantiza una instantánea global, consistencia fuerte permanente, RPO cero ni recuperación automática.
- No se acredita resolución de conflictos entre primarios, integración distribuida con FastAPI o Flutter ni disponibilidad de producción.
- La disponibilidad mediante docker exec no acredita disponibilidad para todos los clientes.
- La conservación de pedidos y detalles se comprueba mediante los campos y conteos consultados, no hashes completos de esas tablas.
- No se midió tiempo de recuperación ni se ejecutó independientemente el escenario N2Detenido del nuevo script 03.

### Seguridad y conservación

Se utilizaron exclusivamente datos sintéticos e infraestructura experimental. No se modificaron las tablas operativas ni el backend Python, Flutter o MongoDB. No se eliminaron volúmenes ni se recrearon contenedores; no se generaron nuevos eventos ni se repitió la carga inicial. Se utilizaron consultas de lectura, se restableció N2 y se verificó la integridad posterior. No se incorporaron credenciales a los archivos técnicos.

### Evidencias

`docs/ingenieria/evidencias_ingenieria/issue_128/` contiene 38 capturas PNG originales renombradas según la convención del proyecto: 31 de pruebas esenciales actuales y siete de validaciones complementarias. Las capturas de una misma ejecución no constituyen pruebas independientes. P07 reutiliza las evidencias de `docs/ingenieria/evidencias_ingenieria/issue_66/` sin duplicarlas. No se incorpora indice.md. No existe una captura independiente de creación de rama, aunque se conserva la salida de terminal compartida.

### Trazabilidad

**Issue:** #128 — DAT-31.

**Antecedentes:** Issues #38, #44, #51, #54, #66, #69, #72, #110, #113, #115 y #125; PR #49, #59, #77, #78, #111, #114, #117 y #127; DEC-016, DEC-018, DEC-019, DEC-020, DEC-021, DEC-030, DEC-032, DEC-033 y DEC-035.

**Rama:** `feature/dat31-consultas-distribuidas`.

**Implementación y pruebas:**

- `database/postgresql/consultas_distribuidas_dat31/01_verificar_integridad.sql`
- `database/postgresql/consultas_distribuidas_dat31/02_verificar_conciliacion.ps1`
- `database/postgresql/consultas_distribuidas_dat31/03_verificar_disponibilidad.ps1`
- `database/postgresql/consultas_distribuidas_dat31/README.md`

**Documentación técnica:** `docs/ingenieria/consultas_distribuidas_dat31.md`.

**Evidencias:** `docs/ingenieria/evidencias_ingenieria/issue_128/` — 38 capturas PNG.

**Bitácora IA:** `docs/bitacora_ia.md`.

**Commit de implementación:** `d2d439d`.

**Pull Request:** #129.

## DEC-038 — Descubrimiento autorizado de red y servicios mediante Nmap

- **Fecha:** 2026-12-01.
- **Responsable(s):** Vanessa Carolina Torres Rojas (@carii-tr).
- **Estado:** Propuesta técnica validada experimentalmente, pendiente de integración.
- **Materia:** Seguridad en Sistemas de Cómputo I.
- **Rúbrica:** SEG-26.
- **Entrega:** Final (04/12/2026).

### Contexto

El proyecto Cafeterías UAA utiliza servicios PostgreSQL y MongoDB desplegados en infraestructura local Docker, además de una instancia PostgreSQL nativa en Windows.

Se requiere identificar los puertos y servicios activos, comprobar su exposición y contrastar los resultados con la configuración existente, sin afectar las implementaciones previas de Ingeniería de Datos ni intervenir infraestructura ajena.

### Alternativas consideradas

1. **Inventario exclusivamente mediante Docker y herramientas del sistema operativo:** permite identificar configuraciones y procesos, pero no comprueba directamente la respuesta de los servicios mediante conexiones TCP.

2. **Descubrimiento exhaustivo de la red:** proporciona una cobertura mayor, pero excede el alcance autorizado y puede incluir dispositivos o servicios ajenos al proyecto.

3. **Descubrimiento dirigido mediante Nmap y herramientas complementarias:** permite verificar los puertos específicos del proyecto, identificar los servicios activos y contrastar los resultados con Docker y Windows.

### Decisión tomada

Utilizar Nmap 7.993 desde Windows para realizar un descubrimiento dirigido exclusivamente sobre localhost y la dirección IPv4 de la interfaz Wi-Fi del propio equipo.

Complementar los resultados mediante:

- Inventario de contenedores y redes Docker.
- Identificación de procesos y puertos en escucha.
- Consulta de la política efectiva del firewall.
- Inspección de puertos publicados.
- Verificación de conectividad interna PostgreSQL mediante pg_isready.
- Conciliación del estado inicial y final de los contenedores.

Se reutiliza la infraestructura existente sin reconstruir laboratorios, modificar reglas de seguridad ni eliminar recursos.

### Justificación con datos del sistema

| Indicador | Resultado observado |
|---|---|
| Contenedores existentes | 16 |
| Contenedores activos | 6 |
| Contenedores detenidos | 10 |
| Redes Docker identificadas | 8 |
| Puertos locales evaluados | 10 |
| Puertos abiertos mediante localhost | 6 |
| Puertos cerrados mediante localhost | 4 |
| Estados de puertos coincidentes | 10/10 |
| Servicios identificados por tipo | 6/6 |
| Puertos Docker abiertos mediante localhost y cerrados mediante IP Wi-Fi propia | 5/5 |
| Comprobaciones de conectividad interna PostgreSQL | 4/4 |
| Contenedores activos con estado y publicación conservados | 6/6 |
| Grupos de pruebas satisfactorios | 5/5 |

### Hallazgos relevantes

PostgreSQL nativo escucha en todas las interfaces IPv4 e IPv6 y respondió mediante localhost y la dirección Wi-Fi del propio equipo.

Los cinco puertos publicados por Docker se encuentran vinculados a localhost y respondieron únicamente mediante dicha dirección entre las interfaces evaluadas.

La réplica DAT12-N1R no tiene puertos publicados en Windows, pero acepta conexiones desde N0 mediante la red privada Docker.

Los tres perfiles del firewall de Windows están habilitados, con bloqueo predeterminado de conexiones entrantes y permiso predeterminado de conexiones salientes.

Estos resultados proporcionan una referencia para las actividades posteriores de firewall, NAT, ACL, captura de tráfico y auditoría de contenedores.

### Consecuencias y riesgos

**Positivas:**

- Se obtiene un inventario contrastado de puertos y servicios activos.
- Se distinguen los servicios nativos de los publicados mediante Docker.
- Se evita duplicar la infraestructura experimental.
- Se conserva el estado operativo de los contenedores.
- Se generan procedimientos reproducibles para futuras verificaciones.
- Se establecen antecedentes para SEG-11, SEG-12, SEG-13, SEG-18, SEG-25 y SEG-30.

**Riesgos y limitaciones:**

- PostgreSQL nativo presenta una interfaz de escucha más amplia que los servicios publicados mediante Docker.
- Se requiere revisar la necesidad de dicha exposición durante SEG-11.
- Las pruebas desde el mismo equipo no demuestran accesibilidad desde dispositivos externos.
- No se acredita aislamiento completo entre nodos.
- No se realizó un escaneo exhaustivo de todos los puertos.
- No se ejecutó Nmap dentro de Docker.
- No se determinaron las versiones exactas de todos los motores mediante Nmap.
- No se acredita una política completa de firewall, NAT o ACL.
- Los resultados corresponden a infraestructura experimental y no a producción.

### Seguridad y conservación

Se realizaron pruebas exclusivamente sobre infraestructura propia y autorizada.

No se escanearon equipos ajenos, redes universitarias, públicas o VPN. No se realizaron pruebas de explotación ni modificaciones de reglas del firewall.

No se eliminaron contenedores, redes, bases de datos o volúmenes persistentes.

La conservación operativa de los servicios no constituye una verificación exhaustiva de integridad de los datos almacenados.

### Trazabilidad

**Issue:** #139 — SEG-26.

**Pull Request:** #141.

**Rama:** `feature/seg26-descubrimiento-red`.

**Actividades relacionadas:** SEG-11, SEG-12, SEG-13, SEG-18, SEG-25 y SEG-30.

**Antecedentes:** Issues #38, #44, #51, #55, #72, #79, #99, #113 y #128.

**Documentación técnica:** `docs/seguridad/seg26_descubrimiento_red.md`.

**Evidencias:** `docs/seguridad/evidencias/issue_139/` — 27 capturas PNG originales renombradas.

**Bitácora IA:** `docs/bitacora_ia.md`.

## DEC-039 — Auditoría no destructiva de contenedores Docker y puertos expuestos

- **Fecha:** 2026-12-01.
- **Responsable(s):** Vanessa Carolina Torres Rojas (@carii-tr).
- **Estado:** Propuesta técnica validada experimentalmente, pendiente de integración.
- **Materia:** Seguridad en Sistemas de Cómputo I.
- **Rúbrica:** SEG-30.
- **Entrega original:** Segunda entrega (18/11/2026).

### Contexto

El proyecto Cafeterías UAA utiliza contenedores Docker para implementar los laboratorios de fragmentación, replicación, disponibilidad, recuperación y almacenamiento analítico desarrollados durante Ingeniería de Datos.

Se requiere auditar la configuración de los contenedores y sus puertos expuestos, verificando la correspondencia entre los archivos Docker Compose y la infraestructura realmente activa.

SEG-26, Issue #139, PR #141 y DEC-037 proporcionan antecedentes de descubrimiento autorizado de servicios, interfaces de escucha y exposición de puertos.

La auditoría debe conservar las implementaciones anteriores y evitar modificaciones innecesarias sobre los contenedores, redes y volúmenes persistentes.

### Alternativas consideradas

1. **Revisión exclusivamente estática de Docker Compose:** permite identificar la configuración declarada, pero no garantiza que coincida con la configuración efectiva de los contenedores en ejecución.

2. **Reconstrucción de los laboratorios y aplicación inmediata de controles adicionales:** permitiría evaluar nuevas configuraciones de seguridad, pero introduciría riesgos de indisponibilidad, incompatibilidad y afectación de los laboratorios existentes.

3. **Auditoría no destructiva mediante revisión estática y dinámica:** permite contrastar la configuración versionada con el estado efectivo de los contenedores activos, identificar riesgos y documentar recomendaciones sin modificar la infraestructura.

### Decisión tomada

Realizar una auditoría no destructiva mediante Docker Compose, Docker Inspect, Docker Top y herramientas de PowerShell.

La auditoría comprende:

- Inventario inicial de contenedores y redes Docker.
- Revisión estática de los seis archivos Compose versionados.
- Validación mediante docker compose config --quiet.
- Inspección selectiva de los seis contenedores activos.
- Comparación de publicaciones declaradas y efectivas.
- Verificación de interfaces de escucha.
- Revisión de privilegios, capacidades y usuarios efectivos.
- Inspección de montajes y volúmenes.
- Revisión de políticas de reinicio y configuración de registros.
- Conciliación del estado operativo inicial y final.

Se reutilizan los resultados de SEG-26 como antecedentes, sin repetir los escaneos de Nmap ni duplicar sus evidencias.

Los controles identificados como mejorables se documentan como recomendaciones y no se modifican durante SEG-30.

### Justificación con datos del sistema

| Indicador | Resultado observado |
|---|---:|
| Contenedores existentes | 16 |
| Contenedores activos | 6 |
| Contenedores detenidos | 10 |
| Redes Docker identificadas | 8 |
| Archivos Compose revisados | 6/6 |
| Archivos Compose validados | 6/6 |
| Contenedores activos inspeccionados | 6/6 |
| Publicaciones restringidas a localhost | 5 |
| Contenedores activos sin publicación al host | 1 |
| Publicaciones Docker en todas las interfaces | 0 |
| Discrepancias de publicación | 0 |
| Contenedores privilegiados | 0 |
| Procesos observados como root | 0 |
| Montajes identificados | 8 |
| Incidencias de consulta resueltas | 2/2 |
| Contenedores conservados | 16/16 |
| Redes conservadas | 8/8 |
| Grupos de pruebas satisfactorios | 7/7 |

La configuración declarada de los servicios activos coincidió con sus publicaciones efectivas.

### Controles favorables identificados

- Los cuatro nodos PostgreSQL de fragmentación publican sus puertos exclusivamente en localhost.
- MongoDB publica su puerto exclusivamente en localhost.
- La réplica DAT12-N1R no tiene publicación de puertos al host.
- Ninguno de los seis contenedores activos utiliza el modo privilegiado.
- No se observaron capacidades adicionales explícitas.
- No se observó uso explícito de la red ni del espacio PID del host.
- Los procesos PostgreSQL y MongoDB observados se ejecutaban con UID 999.
- No se observaron destinos de montaje correspondientes al socket Docker.
- El script de inicialización de MongoDB se encuentra montado en modo de solo lectura.

### Riesgos y oportunidades de mejora

| Hallazgo | Recomendación |
|---|---|
| PostgreSQL nativo escucha en todas las interfaces IPv4 e IPv6 | Revisar la necesidad de exposición y las reglas de firewall durante SEG-11 |
| Sistemas de archivos raíz modificables | Evaluar configuraciones de solo lectura compatibles con los motores |
| Sin capacidades eliminadas explícitamente | Revisar las capacidades predeterminadas y aplicar mínimo privilegio cuando sea compatible |
| Sin opciones adicionales de seguridad explícitas | Evaluar mecanismos complementarios de protección |
| Sin límites explícitos de rotación de registros | Evaluar max-size y max-file para prevenir crecimiento excesivo |
| Cinco contenedores sin reinicio automático | Definir políticas de reinicio conforme a las necesidades de disponibilidad |
| Redes Docker diferenciadas | Complementar con pruebas específicas de comunicación y ACL |

Las recomendaciones deberán evaluarse por separado antes de modificar la infraestructura.

La ausencia de configuraciones adicionales explícitas no implica automáticamente la ausencia de mecanismos de seguridad predeterminados de Docker.

### Consecuencias y riesgos

**Positivas:**

- Se verifica la correspondencia entre configuración declarada y efectiva.
- Se obtiene una clasificación reproducible de los puertos publicados.
- Se identifican controles favorables y oportunidades de mejora.
- Se conservan los laboratorios de Ingeniería de Datos.
- Se evita duplicar infraestructura y evidencias.
- Se establecen antecedentes para SEG-11, SEG-12, SEG-13, SEG-18 y SEG-25.

**Limitaciones:**

- La auditoría corresponde a una sola computadora de laboratorio.
- La inspección dinámica se limita a los seis contenedores activos.
- Los diez contenedores detenidos se incluyeron únicamente en el inventario.
- La revisión estática de los archivos Compose fue selectiva.
- No se realizó una auditoría de vulnerabilidades de las imágenes Docker.
- No se acredita aislamiento absoluto entre redes.
- No se comprobó accesibilidad desde dispositivos externos.
- No se verificó experimentalmente la rotación de registros.
- No se acredita una política completa de firewall, NAT o ACL.
- No se acredita seguridad de producción.
- No se realizó una validación independiente por otra integrante.

### Seguridad y conservación

Se utilizaron consultas de configuración e inventario de solo lectura sobre infraestructura propia y autorizada.

No se iniciaron los laboratorios detenidos, no se interrumpieron los contenedores activos y no se eliminaron contenedores, redes ni volúmenes.

No se modificaron los archivos Docker Compose, las variables de entorno ni las reglas de firewall, NAT o ACL.

Las consultas fueron selectivas para evitar imprimir variables de entorno sensibles.

La conciliación final confirmó la conservación del estado operativo, las publicaciones de puertos y los nombres e identificadores de las redes.

La conservación operativa no constituye una verificación exhaustiva de integridad de los datos almacenados.

### Trazabilidad

**Issue:** #55 — SEG-30.

**Pull Request:** #142.

**Rama:** `feature/seg30-auditoria-contenedores`.

**Antecedentes:** Issues #44, #51, #54, #66, #69, #72, #79, #99, #113, #118, #128 y #139.

**Decisión relacionada:** DEC-037 — Descubrimiento autorizado de red y servicios mediante Nmap.

**PR relacionado:** #141 — SEG-26.

**Actividades relacionadas:** SEG-11, SEG-12, SEG-13, SEG-18, SEG-25 y SEG-26.

**Documentación técnica:** `docs/seguridad/seg30_auditoria_contenedores.md`.

**Evidencias nuevas:** `docs/seguridad/evidencias/issue_55/` — 25 capturas PNG originales renombradas.

**Evidencias reutilizadas:** `docs/seguridad/evidencias/issue_139/`, sin duplicar archivos.

**Bitácora IA:** `docs/bitacora_ia.md`.

**Commit de implementación:** `d0429ea`.

## DEC-040 — Validación complementaria de HTTPS/TLS y preparación de la integración segura con Flutter

- **Fecha:** 2026-12-01.
- **Responsable de la implementación original:** Valeria Bernal Salcedo.
- **Responsable de la validación complementaria:** Vanessa Carolina Torres Rojas (@carii-tr).
- **Estado:** Propuesta técnica validada experimentalmente en localhost, pendiente de integración completa y aprobación del equipo.
- **Materia:** Seguridad en Sistemas de Cómputo I.
- **Rúbrica:** SEG-08.
- **Entrega original:** Segunda entrega (18/11/2026).

### Contexto

El sistema Cafeterías UAA utiliza Flutter como cliente multiplataforma y FastAPI como backend para el consumo de información y la ejecución de operaciones del sistema.

La implementación original de SEG-08 incorporó scripts para generar certificados autofirmados de desarrollo, iniciar FastAPI mediante HTTPS y verificar la confianza e identidad del servidor.

Se requiere comprobar que esta implementación permanece funcional después de incorporar las funcionalidades posteriores del backend y preparar su integración con Flutter.

La validación debe preservar el trabajo original, evitar modificaciones innecesarias y distinguir las pruebas locales del despliegue compartido.

### Alternativas consideradas

1. **Mantener exclusivamente HTTP durante la integración:** facilita la conectividad inicial, pero no proporciona cifrado ni autenticación del servidor mediante TLS y no permite acreditar SEG-08.

2. **Reemplazar inmediatamente la implementación existente por un proxy inverso con terminación TLS:** permite preparar una arquitectura de despliegue compartido, pero requiere acordar la dirección del servidor, certificados, redes, puertos y configuración de los clientes.

3. **Reutilizar y validar la implementación HTTPS existente antes de integrar Flutter:** permite comprobar los controles criptográficos y el comportamiento de FastAPI, conservar el trabajo original y preparar instrucciones reproducibles sin modificar prematuramente la infraestructura.

### Decisión tomada

Reutilizar los scripts y las pruebas originales de SEG-08 para realizar una validación técnica complementaria mediante HTTPS local.

La validación comprende:

- Diagnóstico del entorno y dependencias.
- Generación y protección de certificados.
- Verificación de propiedades criptográficas y vigencia.
- Correspondencia entre certificado y llave privada.
- Ejecución de FastAPI mediante HTTPS en 127.0.0.1:8443.
- Validación de confianza e identidad del servidor.
- Identificación del protocolo TLS y suite criptográfica negociados.
- Pruebas negativas de seguridad.
- Reproducción local de los controles de Python CI.
- Revisión de la configuración URL_API de Flutter.
- Validación dinámica de CORS mediante HTTPS.
- Conciliación final del entorno de pruebas.

Se mantiene la validación obligatoria del certificado y de la identidad del servidor.

Para el entorno compartido se conserva la propuesta original de utilizar un proxy inverso con terminación TLS delante de FastAPI, sujeta a coordinación y aprobación del equipo.

No se declara implementada dicha arquitectura durante esta actividad.

### Justificación con datos del sistema

| Indicador | Resultado observado |
|---|---|
| Etapas de validación local | 9/9 |
| Algoritmo de llave | RSA |
| Longitud de llave | 3072 bits |
| Algoritmo de firma | SHA-256 |
| Correspondencia certificado y llave | Correcta |
| Identidades verificadas | 2/2 |
| Dirección de escucha | 127.0.0.1 |
| Puerto HTTPS | 8443 |
| Protocolo negociado | TLS 1.3 |
| Suite criptográfica | TLS_AES_256_GCM_SHA384 |
| Cifrado simétrico | 256 bits |
| Pruebas negativas TLS | 3/3 |
| Pruebas automatizadas específicas TLS | 2/2 |
| Pruebas generales del backend | 422/422 |
| Cobertura mínima requerida | 60 % |
| Cobertura obtenida | 94.16 % |
| Ruff | Aprobado |
| Bandit: severidad baja | 4 |
| Bandit: severidad media | 0 |
| Bandit: severidad alta | 0 |
| Vulnerabilidades conocidas en dependencias auditadas | 0 |
| Pruebas dinámicas CORS | 2/2 |
| Repositorios Flutter con URL configurable | 5 |
| Incidencias de ejecución recuperadas | 1 |
| Evidencias complementarias | 52 |
| Evidencias originales conservadas | 6/6 |
| Enlaces de evidencias verificados | 29/29 |
| Archivos de código fuente modificados | 0 |

Las pruebas específicas TLS se encuentran incluidas en las 422 pruebas generales.

Los resultados de pip-audit corresponden exclusivamente a las dependencias que pudieron ser auditadas.

### Controles de seguridad comprobados

- Exclusión del material criptográfico mediante .gitignore.
- Protección contra sobrescritura accidental de certificados.
- Certificado vigente durante las pruebas.
- Autenticación de servidor mediante identidades localhost y 127.0.0.1.
- Verificación obligatoria de certificados.
- Comprobación del nombre del servidor.
- Rechazo de certificados autofirmados sin confianza explícita.
- Rechazo de identidades incorrectas.
- Rechazo de solicitudes HTTP sin TLS sobre el puerto HTTPS evaluado.
- Restricción de Uvicorn a la interfaz loopback.
- Configuración CORS mediante orígenes explícitos.
- Rechazo de solicitudes preflight de orígenes no autorizados.

### Preparación de la integración con Flutter

Se identificó que Flutter utiliza el parámetro URL_API mediante String.fromEnvironment.

Los repositorios de catálogo, autenticación, administración, pedidos y foros reciben dicha dirección.

Para pruebas locales de Flutter Web se propone utilizar:

- Origen del cliente: http://localhost:8080.
- Dirección de la API: https://localhost:8443.
- Variable CAFETERIAS_CORS_ORIGINS: http://localhost:8080.

Esta configuración fue validada desde el backend mediante solicitudes preflight HTTPS.

La conexión desde Flutter requiere configurar correctamente la confianza del certificado según la plataforma.

Para Android y dispositivos externos deberá establecerse una dirección accesible y utilizarse un certificado cuya identidad corresponda al servidor.

No se compartirán llaves privadas ni se utilizarán mecanismos de aceptación indiscriminada de certificados.

La configuración definitiva deberá acordarse entre las responsables de Flutter, Python, Ingeniería de Datos y Seguridad.

### Incidencia INC-SEG08-01

Durante el primer intento de validación dinámica de CORS se produjo un timeout de lectura.

Las comprobaciones posteriores presentaron un timeout durante la negociación TLS.

Durante el apagado del servidor se observó un AssertionError de asyncio.

Se realizó un reinicio controlado de Uvicorn, previa comprobación de liberación del puerto 8443.

Las pruebas posteriores confirmaron:

- Recuperación de HTTPS.
- HTTP 200 para el origen CORS autorizado.
- HTTP 400 para el origen CORS no autorizado.
- Ausencia de la cabecera de autorización para el origen rechazado.
- Funcionamiento posterior del endpoint /health.

La causa raíz de la incidencia no pudo confirmarse.

No fue necesario modificar código fuente, certificados ni infraestructura.

### Consecuencias y riesgos

**Positivas:**

- Se conserva y valida la implementación original de SEG-08.
- Se confirma el establecimiento de conexiones TLS 1.3.
- Se comprueba el rechazo de conexiones incorrectas.
- Se reproducen satisfactoriamente los controles locales de calidad.
- Se obtiene una configuración CORS comprobada mediante HTTPS.
- Se reduce el trabajo pendiente para la integración con Flutter.
- Se mantienen protegidos los archivos criptográficos.
- Se documentan procedimientos y evidencias reproducibles.

**Limitaciones:**

- Las pruebas se realizaron exclusivamente en localhost.
- FastAPI se ejecutó en modo demostración, sin persistencia configurada.
- Los certificados son autofirmados y de vigencia limitada.
- No se comprobó la conexión real desde Flutter.
- No se comprobó accesibilidad desde dispositivos externos.
- No se implementó el proxy inverso propuesto.
- No se modificaron las reglas de firewall.
- No se evaluó el cifrado de las conexiones con PostgreSQL o MongoDB.
- Se registraron cuatro hallazgos de severidad baja en Bandit.
- El paquete local cafeterias-uaa-api no pudo ser auditado mediante PyPI.
- Se registró una advertencia de compatibilidad de Starlette durante pytest.
- La causa raíz de INC-SEG08-01 permanece sin confirmar.
- Está pendiente una nueva ejecución de GitHub Actions.
- Está pendiente la revisión independiente.

### Seguridad y conservación

La validación reutilizó los scripts originales sin modificar el código fuente de FastAPI o Flutter.

No se modificaron contenedores, redes Docker, bases de datos, volúmenes ni reglas de firewall.

No se instalaron certificados en los almacenes de confianza del sistema operativo.

La llave privada permaneció en backend/generated/tls/, excluida del control de versiones.

Al finalizar las pruebas se detuvo Uvicorn, se eliminó la variable temporal de CORS y se comprobó la liberación del puerto 8443.

Las seis evidencias originales fueron reubicadas sin modificar su contenido, comprobando la igualdad de hashes Git y la detección de renombramientos con similitud del 100 %.

Las 52 evidencias complementarias fueron clasificadas y renombradas conservando sus hashes SHA-256.

### Criterio de cumplimiento

La validación técnica local complementaria se considera satisfactoria.

El cumplimiento completo de SEG-08 permanece pendiente hasta acreditar la comunicación HTTPS real entre Flutter y FastAPI en el entorno compartido, verificar GitHub Actions y realizar la revisión independiente correspondiente.

El Issue #20 deberá permanecer abierto hasta satisfacer dichos criterios.

### Trazabilidad

**Issue:** #20 — SEG-08.

**Pull Request:** #144.

**Rama:** `feature/seg08-https-tls`.

**Documentación técnica:** `docs/seguridad/seg08_https_tls.md`.

**Scripts originales:**

- `backend/scripts/generar_certificado_tls.py`.
- `backend/scripts/verificar_https.py`.

**Pruebas relacionadas:**

- `backend/tests/test_tls_local.py`.
- `backend/tests/test_cors_flutter.py`.

**Configuración relacionada:**

- `backend/pyproject.toml`.
- `.github/workflows/python-ci.yml`.
- `backend/src/cafeterias_api/security/cors.py`.
- `app_flutter/lib/main.dart`.

**Evidencias:** `docs/seguridad/evidencias/issue_20/` — 58 capturas PNG, correspondientes a seis evidencias originales y 52 complementarias.

**Bitácora IA:** `docs/bitacora_ia.md`.

**Commit de documentación y evidencias:** `6333a13`.

## DEC-041 — Fortalecimiento de autenticación y limitación temporal de intentos

**Fecha:** 02/12/2026.

**Responsable:** Valeria Bernal Salcedo.

**Área:** Seguridad en Sistemas de Cómputo y Programación en Python.

**Estado:** Implementado y validado localmente; pendiente de integración.

### Contexto

El sistema Cafeterías UAA ya dispone de autenticación mediante Argon2id, tokens JWT firmados y consulta de perfiles asociados a PostgreSQL.

SEG-14 requiere proteger las sesiones de usuarios y administradores mediante un mecanismo seguro, presentando pruebas de inicio de sesión.

Durante la revisión se identificaron oportunidades de fortalecimiento relacionadas con la representación de contraseñas, la configuración duplicada de la duración del JWT y la ausencia de un límite temporal de intentos de autenticación.

También se identificó la necesidad de complementar las pruebas existentes y acreditar la autenticación de los diferentes tipos de usuario.

### Alternativas consideradas

1. Conservar exclusivamente la implementación existente y documentar las pruebas disponibles.
2. Incorporar bloqueo permanente o temporal por cuenta de usuario.
3. Implementar un limitador temporal por cliente en memoria del proceso FastAPI.
4. Incorporar un servicio externo de almacenamiento compartido para limitar intentos de forma distribuida.
5. Rediseñar el ciclo de vida de sesiones mediante refresh tokens y mecanismos de revocación anticipada.

### Decisión adoptada

Se seleccionó la tercera alternativa como fortalecimiento inicial, conservando la arquitectura de autenticación existente.

Se mantiene Argon2id para la protección de contraseñas y HS256 para la firma de JWT.

Se centraliza la duración del token en 1 800 segundos y se incorpora `repr=False` al campo de contraseña del modelo de inicio de sesión.

Se establece la siguiente política de limitación:

- Cinco intentos permitidos por cliente.
- Ventana móvil de 60 segundos.
- Identificación mediante la dirección observada por el servidor.
- Capacidad máxima de 10 000 clientes.
- Almacenamiento temporal en memoria.
- Protección concurrente mediante Lock.
- Respuesta HTTP 429 con Retry-After.
- Registro estructurado del evento limite_login_excedido.

La limitación contabiliza solicitudes correctas e incorrectas y no prolonga el bloqueo debido a solicitudes rechazadas.

No se incorporan nuevas dependencias externas, refresh tokens ni mecanismos de revocación anticipada.

### Justificación

La alternativa seleccionada permite fortalecer el prototipo sin modificar PostgreSQL ni rediseñar el contrato de autenticación utilizado por Flutter.

El uso de un limitador por cliente evita introducir un bloqueo permanente por cuenta que pueda ser provocado por terceros.

La ventana móvil, el reloj monotónico y el control concurrente permiten gestionar intentos temporales dentro de un único proceso.

El límite de clientes controla el crecimiento del almacenamiento.

Los valores seleccionados constituyen una política inicial del prototipo y deberán revisarse antes del despliegue definitivo.

### Validación realizada

Se implementaron 27 pruebas complementarias de autenticación y 18 pruebas del limitador.

Los resultados finales fueron:

- 45 pruebas nuevas aprobadas.
- 81 pruebas en la suite específica combinada.
- 504 pruebas totales del backend aprobadas.
- Cobertura específica de 192 de 192 instrucciones, equivalente al 100 %.
- Cobertura general del backend del 93.89 %.
- Ruff aprobado.
- Bandit con 5 963 líneas analizadas, cero hallazgos altos, cero medios y cuatro bajos preexistentes.
- pip-audit sin vulnerabilidades conocidas en las dependencias auditables.

Las pruebas reales se realizaron mediante Uvicorn, Swagger, PowerShell y PostgreSQL local.

Se observaron tres inicios de sesión satisfactorios correspondientes a identidades distintas, tres consultas de perfil satisfactorias, rechazos HTTP 401 y una respuesta HTTP 429 después de cinco intentos fallidos consecutivos.

Se recuperó el acceso mediante HTTP 200 aproximadamente 68.67 segundos después de la denegación, sin reiniciar Uvicorn.

### Consecuencias positivas

- Se fortalece la protección de los mecanismos de autenticación existentes.
- Se conserva el formato de solicitudes y respuestas exitosas de Flutter.
- Se evita duplicar la configuración de duración de JWT.
- Se limita la ejecución repetida de verificaciones de credenciales.
- Se amplía la cobertura de pruebas de seguridad.
- Se obtiene evidencia directa de inicio de sesión para SEG-14.
- Se integra el control de intentos con las bitácoras de SEG-17.
- Se prepara una base para la validación posterior de SEG-15.

### Limitaciones y riesgos residuales

- El estado del limitador se pierde cuando se reinicia el proceso FastAPI.
- El estado no se comparte entre diferentes procesos, workers o nodos.
- Los usuarios detrás de una misma dirección IP pueden compartir el límite.
- La configuración de proxies inversos y encabezados de reenvío debe validarse durante el despliegue.
- No constituye una protección distribuida contra ataques de denegación de servicio.
- La capacidad máxima de clientes puede provocar rechazos temporales de clientes nuevos.
- No existe revocación anticipada de JWT.
- La eliminación del token en el cliente no invalida una copia del JWT que permanezca vigente.
- El registro público conserva HTTP 409 para correos existentes, permitiendo inferir la existencia de cuentas.
- La uniformidad de las respuestas de login no elimina necesariamente las diferencias temporales de procesamiento.
- El nuevo código HTTP 429 requiere coordinación con Flutter.
- No se comprobó el comportamiento extremo a extremo desde Flutter ni mediante múltiples nodos.
- Los controles adicionales de producción deberán evaluarse en conjunto con Ingeniería de Datos y Seguridad.

### Trazabilidad

**Rúbrica:** SEG-14.

**Issue:** #145.

**Rama:** `feature/seg14-autenticacion-segura`.

**Antecedentes:** Issue #108, PR #112, Issue #116, Issue #124 y PR #126.

**Documentación técnica:** `docs/seguridad/seg14_autenticacion.md`.

**Evidencias:** `docs/seguridad/evidencias/issue_145/`.

**Bitácora IA:** `docs/bitacora_ia.md`.

**Commit:** pendiente de registrar.

**Pull Request:** pendiente de creación.

**GitHub Actions:** pendiente de ejecución sobre el nuevo PR.

## DEC-042 — Validación de autorización por rol y aislamiento de establecimientos

**Fecha:** 02/12/2026.

**Responsable:** Valeria Bernal Salcedo.

**Área:** Seguridad en Sistemas de Cómputo y Programación en Python.

**Estado:** Validado localmente; pendiente de integración.

### Contexto

SEG-15 requiere asegurar que cada negocio edite únicamente sus propios productos y menús, presentando pruebas de autorización cruzada.

El backend ya dispone de autenticación JWT, consultas de roles y asignaciones, comprobaciones preliminares en los servicios de negocio y revalidación transaccional en los repositorios PostgreSQL.

También existe una política de protección de productos compartidos y gestión centralizada de responsables.

### Alternativas consideradas

1. Rediseñar los servicios y mecanismos de autorización existentes.
2. Incorporar una nueva capa de autorización directamente mediante políticas de seguridad por filas de PostgreSQL.
3. Reutilizar los controles existentes, ampliar las pruebas de seguridad y realizar modificaciones únicamente si se identifican fallos.
4. Limitar la validación a pruebas manuales mediante Swagger.

### Decisión adoptada

Se seleccionó la tercera alternativa.

Se conservaron los módulos de producción y se incorporaron pruebas específicas de autorización cruzada, comprobación transaccional y validación real mediante FastAPI y PostgreSQL.

La autorización sigue dependiendo de los roles y asignaciones vigentes en PostgreSQL.

Se mantiene la política de:

- Autorizar responsables únicamente sobre establecimientos activos asignados.
- Autorizar al administrador general conforme a las reglas de integridad.
- Rechazar operaciones administrativas de usuarios generales.
- Comprobar la asociación entre establecimiento y producto.
- Proteger los datos generales e imágenes de productos compartidos.
- Permitir modificaciones independientes del menú correspondiente a cada establecimiento.
- Revalidar los permisos dentro de las transacciones de escritura.

### Justificación

La arquitectura existente contiene los mecanismos principales necesarios para el cumplimiento de SEG-15.

La incorporación de pruebas complementarias permite acreditar su funcionamiento sin introducir cambios innecesarios ni romper los contratos de integración con Flutter.

Se seleccionó una estrategia que combina pruebas HTTP, pruebas de repositorios con conexiones simuladas y pruebas reales contra PostgreSQL.

### Validación

Se obtuvieron:

- 66 pruebas nuevas de autorización HTTP aprobadas.
- 12 pruebas transaccionales nuevas aprobadas.
- 78 pruebas nuevas SEG-15.
- 163 pruebas en la suite específica combinada.
- 87 % de cobertura específica.
- 582 pruebas totales del backend aprobadas.
- 93.89 % de cobertura general.
- 57 comprobaciones HTTP reales satisfactorias, según el resultado final reportado.
- Ruff aprobado.
- Bandit con cero hallazgos altos, cero medios y cuatro bajos preexistentes.
- pip-audit sin vulnerabilidades conocidas en las dependencias auditables.

Se comprobó la autorización de responsables sobre establecimientos propios, el rechazo de operaciones cruzadas, la protección de productos compartidos y la independencia de sus menús.

También se verificó que la revocación de una asignación impide nuevas operaciones administrativas no autorizadas utilizando un JWT todavía vigente.

### Incidencias

Durante la validación se presentaron incidencias relacionadas con credenciales sintéticas rechazadas, el límite de autenticación SEG-14 y una referencia de categoría incorrecta.

Se ajustaron los datos de laboratorio y el script de integración para respetar Retry-After y mejorar el diagnóstico.

La primera ejecución completa produjo 49 de 57 comprobaciones satisfactorias. Tras la corrección de los datos de entrada, se reportó la aprobación de las 57 comprobaciones.

No fue necesario modificar los módulos de producción.

### Consecuencias positivas

- Se acredita el requisito principal de autorización cruzada.
- Se amplía la cobertura de pruebas de seguridad.
- Se conserva la arquitectura de administración existente.
- Se mantiene la compatibilidad del contrato API.
- Se comprueba la separación entre autenticación y autorización.
- Se protege el catálogo frente a modificaciones cruzadas.
- Se obtiene un procedimiento reproducible de integración.
- Se aprovechan los mecanismos de auditoría desarrollados en SEG-17.

### Limitaciones y riesgos residuales

- Las pruebas reales se realizaron contra una sola instancia PostgreSQL local.
- Las pruebas transaccionales automatizadas utilizan conexiones simuladas.
- No se acredita exhaustivamente la seguridad bajo carreras concurrentes entre revocación y escritura.
- SERIALIZABLE no sustituye pruebas específicas de concurrencia.
- Los productos compartidos no pueden editarse globalmente mediante los endpoints actuales, incluso por un administrador general.
- La revocación de permisos no invalida el JWT como mecanismo de identificación.
- Las credenciales técnicas de escritura deben permanecer exclusivamente en el servidor.
- No se implementaron políticas adicionales RLS en PostgreSQL.
- No se acredita el comportamiento del sistema distribuido entre nodos.
- Los controles visuales de Flutter no sustituyen la autorización del backend.
- No se realizó una validación completa de extremo a extremo desde Flutter.
- Las comprobaciones de integración no constituyen una auditoría integral.
- Los registros de auditoría existentes no proporcionan necesariamente trazabilidad exhaustiva de cada recurso modificado.

### Conservación y limpieza

Se establece un procedimiento de limpieza controlada de productos, menús e imágenes sintéticas y de la asignación temporal del responsable B.

El establecimiento B debe quedar desactivado para conservar la integridad de sus relaciones y del foro generado automáticamente.

Se conservan las evidencias, el reporte de integración y los registros de auditoría.

### Trazabilidad

**Rúbrica:** SEG-15.

**Issue:** #152.

**Rama:** `feature/seg15-autorizacion-cruzada`.

**Documentación:** `docs/seguridad/seg15_autorizacion.md`.

**Evidencias:** `docs/seguridad/evidencias/issue_152/`.

**Script:** `backend/scripts/verificar_seg15.py`.

**Bitácora IA:** `docs/bitacora_ia.md`.

**Commit:** pendiente.

**Pull Request:** pendiente.

**GitHub Actions:** pendiente.
## DEC-043 — Instancia independiente de OpenSSH para validación segura y reutilización en SEG-10

- **Fecha:** 2026-12-02.
- **Responsable de la implementación original:** Valeria Bernal Salcedo.
- **Responsable de la validación complementaria:** Vanessa Carolina Torres Rojas (@carii-tr).
- **Estado:** Propuesta técnica validada experimentalmente en laboratorio local, pendiente de aprobación del equipo y aplicación en servidores definitivos.
- **Materia:** Seguridad en Sistemas de Cómputo I.
- **Rúbrica:** SEG-09.
- **Actividad dependiente:** SEG-10.

### Contexto

El proyecto Cafeterías UAA contempla utilizar servidores Linux para alojar servicios y contenedores de su infraestructura.

La implementación original de SEG-09 demostró el acceso administrativo mediante OpenSSH y autenticación con llaves Ed25519 en Ubuntu WSL2.

Durante la validación complementaria se identificó que la computadora utilizada ya disponía de un servidor OpenSSH activo en el puerto 22, administrado mediante ssh.service y ssh.socket.

También existían archivos de autorización y llaves utilizados en actividades anteriores.

Modificar directamente dicho servicio podía afectar configuraciones ajenas al proyecto.

Se requiere comprobar los controles de seguridad de SEG-09, conservar los servicios anteriores y preparar una base reutilizable para el túnel SSH de SEG-10.

### Alternativas consideradas

1. **Modificar directamente el servidor SSH existente:** permite aplicar los controles de seguridad sobre el servicio principal, pero puede afectar autorizaciones, conexiones y actividades anteriores.

2. **Instalar otra distribución Linux o crear una máquina virtual adicional:** proporciona mayor separación del entorno, pero requiere recursos y configuración adicionales.

3. **Crear una instancia independiente de OpenSSH dentro de Ubuntu WSL2:** permite utilizar el servidor instalado, aplicar una configuración específica y comprobar los controles sin modificar directamente el servicio original.

### Decisión tomada

Implementar una instancia independiente de OpenSSH destinada exclusivamente al laboratorio SEG-09.

La instancia utiliza:

- Dirección de escucha 127.0.0.1.
- Puerto TCP 2222.
- Configuración independiente en /etc/ssh/sshd_config_seg09.
- Archivo de autorizaciones ~/.ssh/authorized_keys_seg09.
- Archivo PID /run/sshd-seg09.pid.
- Registro independiente /var/log/sshd-seg09.log.
- Llave de usuario Ed25519 generada exclusivamente para el proyecto.
- Llave privada protegida mediante frase de contraseña.
- Archivo independiente de identidades conocidas en Windows.
- Autenticación obligatoria mediante llave pública.
- Restricción de usuario mediante AllowUsers.
- Desactivación de acceso directo como root.
- Desactivación de autenticación mediante contraseña.
- Desactivación de autenticación interactiva.
- Nivel de registro VERBOSE.

La instancia reutiliza la llave de identidad Ed25519 existente del servidor Ubuntu.

Se conserva habilitado el reenvío TCP para reutilizar el laboratorio durante SEG-10.

Esta separación corresponde a la configuración y operación del servicio, no a aislamiento entre máquinas independientes.

### Justificación con datos del sistema

| Indicador | Resultado observado |
|---|---|
| Distribución Linux | Ubuntu 24.04.2 LTS |
| Entorno de virtualización | WSL2 |
| Cliente OpenSSH | 9.5p2 |
| Servidor OpenSSH | 9.6p1 |
| Puerto SSH original | 22 |
| Puerto SSH del laboratorio | 2222 |
| Dirección de escucha del laboratorio | 127.0.0.1 |
| Algoritmo de llave | Ed25519 |
| Longitud reportada de llave | 256 bits |
| Rondas KDF solicitadas | 100 |
| Llaves autorizadas para SEG-09 | 1 |
| Etapas experimentales satisfactorias | 9/9 |
| Autenticaciones exitosas antes del endurecimiento | 2 |
| Autenticaciones exitosas después del endurecimiento | 1 |
| Autenticaciones exitosas totales | 3 |
| Pruebas negativas satisfactorias | 3/3 |
| Sesiones conservadas durante la recarga | 2/2 |
| Recargas de configuración | 1 |
| Respaldos verificados mediante SHA-256 | 2/2 |
| Permisos del directorio SSH | 700 |
| Permisos de archivos de autorización | 600 |
| Permisos de configuración y registros | 600 |
| Identidad criptográfica del servidor | Verificada |
| Código de salida de pruebas negativas | 255 |
| Puerto del laboratorio liberado al finalizar | Sí |
| Evidencias complementarias | 68 |
| Evidencias originales conservadas | 4/4 |
| Total de evidencias | 72 |
| Archivos de código fuente modificados | 0 |

Los resultados corresponden a una validación experimental local.

### Controles de seguridad comprobados

- Generación de un par de llaves exclusivo del proyecto.
- Protección de la llave privada mediante frase de contraseña.
- Conservación de la llave privada fuera del repositorio.
- Autorización exclusiva de la llave pública correspondiente.
- Verificación de la huella digital del servidor.
- Validación estricta de identidad después de la primera conexión.
- Restricción de escucha a la interfaz loopback.
- Comprobación de dos sesiones autenticadas antes de restringir los métodos de acceso.
- Respaldo y validación de configuración antes de aplicar cambios.
- Autenticación mediante llave pública después del endurecimiento.
- Rechazo de autenticación mediante contraseña.
- Rechazo de autenticación interactiva.
- Rechazo de acceso directo como root.
- Registro de autenticaciones y conexiones rechazadas.
- Finalización controlada de la instancia de laboratorio.

### Conservación de servicios existentes

La instancia original del puerto 22 no fue modificada.

Se conservaron activos ssh.service, ssh.socket y apache2.service.

Las autorizaciones originales del usuario Linux se conservaron sin modificaciones, comprobando la igualdad de hashes SHA-256 con su respaldo.

No se eliminaron las llaves de actividades anteriores.

No se modificaron FastAPI, Flutter, PostgreSQL ni MongoDB.

Docker Desktop permaneció en ejecución y se observó un contenedor saludable al finalizar.

No se dispone de un inventario inicial equivalente de Docker para acreditar la conservación exhaustiva de todos los contenedores.

### Incidencias registradas

**INC-SEG09-01 — Directorio SSH Windows inexistente.**

Se identificó que el perfil de Windows no contenía el directorio .ssh.

La incidencia se resolvió mediante la creación del directorio antes de generar el par de llaves.

**INC-SEG09-02 — Identificación de terminal incorrecta.**

Las variables SSH_CONNECTION y SSH_CLIENT aparecieron vacías al ejecutar comandos desde WSL directo.

Se identificó la diferencia mediante las terminales, conexiones establecidas y registros del servidor.

Las sesiones SSH posteriores permitieron comprobar correctamente las variables de conexión.

**INC-SEG09-03 — Comando diff duplicado.**

La concatenación accidental de dos comandos diff produjo un error de argumentos.

Se repitió correctamente la comparación y se confirmó que únicamente cambiaron PasswordAuthentication y AuthenticationMethods.

También se observaron avisos no bloqueantes relacionados con cp, actualizaciones de Ubuntu y procesos zombie.

Estos avisos no impidieron completar las pruebas.

### Recuperación y conservación del laboratorio

Se mantuvo una terminal directa de Ubuntu WSL2 como vía alternativa de administración.

Antes de deshabilitar la autenticación mediante contraseña se verificaron dos conexiones SSH mediante llave pública.

Se respaldaron las autorizaciones originales y la configuración inicial del laboratorio.

Ambos respaldos fueron verificados mediante SHA-256.

La configuración respaldada también fue validada mediante sshd -t, obteniendo código de salida 0.

No se realizó una restauración experimental completa.

Se conservó la configuración endurecida para evitar habilitar nuevamente la autenticación mediante contraseña.

Al finalizar las pruebas se cerraron las sesiones SSH y se detuvo exclusivamente la instancia independiente mediante SIGTERM.

Se comprobó que el puerto 2222 dejó de responder desde Windows.

### Preparación para SEG-10

Se conservaron las siguientes directivas efectivas:

| Directiva | Valor |
|---|---|
| allowtcpforwarding | yes |
| gatewayports | no |
| permitopen | any |
| permitlisten | any |
| allowagentforwarding | no |
| x11forwarding | no |
| disableforwarding | no |

La instancia podrá reutilizarse para comprobar el establecimiento de un túnel SSH mediante reenvío local de puertos.

Durante SEG-10 deberán evaluarse los destinos permitidos y aplicar restricciones específicas cuando corresponda.

La configuración actual permite reenvío TCP de forma amplia y no constituye una política definitiva de mínimo privilegio.

No se comprobó experimentalmente el túnel durante SEG-09.

### Consecuencias positivas

- Se conserva y valida el trabajo original de SEG-09.
- Se comprueba la reproducibilidad del acceso mediante llaves Ed25519.
- Se evita modificar directamente servicios utilizados previamente.
- Se demuestra el rechazo de métodos de autenticación no permitidos.
- Se conserva una vía alternativa de administración.
- Se amplía la documentación de seguridad.
- Se obtienen registros independientes de las pruebas.
- Se prepara una base técnica reutilizable para SEG-10.
- Se conservan íntegramente las evidencias originales.

### Limitaciones y riesgos residuales

- Windows y Ubuntu WSL2 pertenecen a una misma computadora.
- No se acredita comunicación SSH entre equipos independientes.
- No se acredita configuración de servidores definitivos.
- El servicio original del puerto 22 conserva autenticación mediante contraseña.
- No se evaluó la accesibilidad del servicio original desde la LAN o Internet.
- No se realizó una restauración experimental completa del respaldo.
- No se realizaron pruebas con una llave diferente no autorizada.
- El rechazo de root corresponde al efecto conjunto de las políticas configuradas.
- No se realizó una auditoría de vulnerabilidades de OpenSSH.
- No se evaluaron mecanismos avanzados de detección de intentos repetidos.
- El reenvío TCP del laboratorio todavía requiere restricciones específicas.
- No se modificaron reglas de firewall, NAT o ACL.
- No se comprobó experimentalmente un túnel SSH.
- No se acredita la conservación exhaustiva de toda la infraestructura Docker.
- Permanece pendiente la revisión independiente.
- Permanece pendiente verificar GitHub Actions sobre el nuevo PR.

### Criterio de cumplimiento

La validación complementaria local de SEG-09 se considera satisfactoria.

La aplicación del control en los servidores definitivos del proyecto continúa pendiente.

El Issue #24 deberá permanecer abierto mientras no se acrediten los criterios pendientes de integración y revisión establecidos en su descripción original.

### Trazabilidad

**Issue:** #24 — SEG-09.

**Rama:** `feature/seg09-ssh-llaves`.

**Documento técnico:** `docs/seguridad/seg09_ssh_llaves.md`.

**Evidencias:** `docs/seguridad/evidencias/issue_24/`.

**Cantidad de evidencias:** 72 imágenes PNG, correspondientes a cuatro originales y 68 complementarias.

**Bitácora IA:** `docs/bitacora_ia.md`.

**Actividad dependiente:** Issue #33 — SEG-10.

**Commit de documentación y evidencias:** `1dcbfea`.

**Pull Request:** #154.

**GitHub Actions:** pendiente de verificación.

## DEC-044 — Despliegue local aislado de FastAPI mediante Docker Compose

- **Fecha:** 2026-12-02
- **Responsable:** Valeria Bernal Salcedo
- **Estado:** Aceptada para laboratorio local; no constituye arquitectura de producción.
- **Issue:** #156.
- **Contexto:** La entrega final de Python requiere ejecutar FastAPI en contenedores con un archivo Compose, reutilizando el PostgreSQL ya configurado por el equipo y sin alterar el MongoDB analítico.
- **Alternativas consideradas:**
  1. Ejecutar solo Uvicorn en Windows: conserva el entorno funcional, pero no evidencia despliegue containerizado.
  2. Crear un Compose nuevo con FastAPI y otra base PostgreSQL: facilita el arranque aislado, pero duplicaría los datos y podría introducir diferencias con el esquema y permisos usados durante el proyecto.
  3. Ejecutar FastAPI en un contenedor y conectar al PostgreSQL existente mediante `host.docker.internal`: conserva las cuentas y datos existentes, pero depende de la configuración de red del anfitrión.
- **Decisión tomada:** Seleccionar la tercera alternativa. Construir `cafeterias-uaa-api:local` con Python 3.11, Uvicorn, usuario no privilegiado (UID 10001) y `backend/compose.yaml` con nombre de proyecto `cafeterias-python`. Publicar exclusivamente `127.0.0.1:8001:8000`, ejecutar healthcheck a `/health`, mantener secretos fuera de Git mediante `.env` privado y persistir imágenes en un volumen Docker. No modificar el Compose `cafeterias-analitica`.
- **Justificación con resultados:** Construcción satisfactoria, contenedor `healthy`, consultas HTTP 200, conectividad TCP al PostgreSQL 18.7, conexión autenticada con `cafeterias_api`, catálogo PostgreSQL real, login/perfil y pruebas Swagger confirmadas. El archivo temporal `.prueba_persistencia` conservó el contenido `ok` después de recrear el contenedor y fue eliminado. La restauración de una imagen heredada desde Windows fue ejecutada; el GET posterior debe registrarse por separado.
- **Consecuencias positivas:** Reproducibilidad del backend, separación de las configuraciones por servicio, preservación de la base existente, privilegios acotados y almacenamiento persistente de imágenes.
- **Limitaciones y riesgos residuales:** El despliegue es local, HTTP limitado a loopback, no prueba TLS ni la arquitectura de nodos distribuidos; `GET /health` es estático. PostgreSQL informó `listen_addresses='*'` y requiere revisión de exposición, firewall y `pg_hba.conf` para escenarios externos. El volumen no equivale a un respaldo; las imágenes históricas requieren migración manual. Las variables de entorno son visibles para administradores de Docker. Las comprobaciones de MongoDB y CI deben registrarse después de ejecutarse.
- **Trazabilidad:** `backend/Dockerfile`, `backend/.dockerignore`, `backend/compose.yaml`, `backend/.env.example`, `docs/python/docker_fastapi.md`, evidencias del Issue #156, bitácora IA y PR por registrar.
  - **Actualización de cierre (02/12/2026, hora local):** PR #157 fusionado a `main`, Issue #156 cerrado y Python CI exitoso después de la fusión (582 pruebas, 94.26 % de cobertura). La documentación de despliegue y seis capturas de evidencia quedaron incluidas en el PR. La comprobación específica del GET posterior a la copia de imagen debe conservar su estado real, sin inventar un HTTP 200.

## DEC-045 — Indicadores de pedidos PostgreSQL por establecimiento para Flutter FL-14

- **Fecha:** 2026-12-02.
- **Responsable:** Equipo Python, en coordinación con Programación Móvil.
- **Estado:** Aceptada para el prototipo de laboratorio, pendiente de validar la consulta real y la integración visual antes del cierre.
- **Contexto:** El panel del gestor FL-14 requiere series de pedidos por día y productos más vendidos; la API existente no expone una agregación protegida para este uso.
- **Alternativas:** (1) calcular las estadísticas desde Flutter descargando pedidos; (2) derivarlas de eventos sintéticos de MongoDB; (3) agregar una ruta de consulta sobre PostgreSQL con autorización por establecimiento.
- **Decisión:** Adoptar la tercera alternativa. Exponer `GET /api/v1/admin/establecimientos/{id_establecimiento}/indicadores`, con JWT, autorización del actor en PostgreSQL, siete fechas locales incluyendo ceros, y hasta cinco productos de pedidos con estado actual `ENTREGADO`.
- **Fundamento:** PostgreSQL ya almacena `pedido`, `detalle_pedido` y `producto`. La consulta usa los datos operativos del establecimiento y evita transferir el historial completo a Flutter o presentar eventos sintéticos como ventas.
- **Seguridad:** Cuenta `cafeterias_indicadores` con permisos de lectura por columnas, SQL parametrizado y comprobación de roles/asignación. El servicio no debe exponer datos de establecimientos ajenos al actor autorizado.
- **Verificación automatizada:** Ruff aprobado; 10 pruebas FL-14 y 592 pruebas globales aprobadas; cobertura global 93.95 %. Docker actualizado y contenedor `healthy`, según salidas de la responsable del 02/12/2026.
- **Pendiente de evidencia:** consulta real de PostgreSQL desde Swagger con respuestas HTTP 200/401/403, documentación de resultados, aprobación CI sobre el futuro PR e integración FL-14 en Flutter.
- **Límites:** Los pedidos diarios incluyen todos los estados; los productos vendidos se calculan a partir del estado actual `ENTREGADO` y fecha de creación del pedido, no de la fecha efectiva de entrega. Las gráficas Flutter aún no están incluidas en este backend.
- **Trazabilidad:** `docs/python/indicadores_gestor_fl14.md`; Issue y PR a consignar después de su creación.

## DEC-046 — Túnel SSH con restricciones de reenvío y validación de integridad

- **Fecha:** 2026-12-02.
- **Responsable de la implementación original:** Valeria Bernal Salcedo.
- **Responsable de la validación complementaria:** Vanessa Carolina Torres Rojas (@carii-tr).
- **Estado:** Propuesta técnica validada experimentalmente en laboratorio local, pendiente de aprobación del equipo y aplicación entre nodos reales.
- **Materia:** Seguridad en Sistemas de Cómputo I.
- **Rúbrica:** SEG-10.
- **Antecedente:** SEG-09.

### Contexto

La infraestructura del proyecto Cafeterías UAA contempla comunicaciones entre servicios y nodos que deberán protegerse mediante mecanismos de cifrado, autenticación y control de acceso.

La implementación original de SEG-10 demostró el funcionamiento de un túnel SSH mediante reenvío local de puertos entre Windows y Ubuntu WSL2.

Durante SEG-09 se estableció una instancia independiente de OpenSSH con autenticación obligatoria mediante llaves Ed25519, validación de identidad del servidor y restricciones de acceso administrativo.

La configuración conservada permitía reenvío TCP sin restricciones específicas de destino.

Se requiere comprobar la reproducibilidad del túnel, fortalecer sus controles de autorización y verificar que la información transmitida conserva su integridad.

### Alternativas consideradas

1. **Mantener el reenvío TCP amplio de SEG-09:** facilita la comunicación con diferentes servicios, pero permite solicitar destinos innecesarios para la demostración.

2. **Implementar directamente una VPN entre redes:** permitiría proteger comunicaciones de múltiples servicios, pero requiere identificar y acordar los nodos, interfaces, subredes y reglas de acceso definitivas.

3. **Reutilizar la instancia independiente de SSH y restringir el reenvío a un destino autorizado:** permite comprobar el transporte cifrado y los controles de autorización sin modificar la infraestructura existente.

### Decisión tomada

Reutilizar la instancia independiente de OpenSSH implementada durante SEG-09 para realizar una validación complementaria de SEG-10.

Se establece un túnel SSH autenticado mediante Ed25519 entre Windows y Ubuntu WSL2.

El túnel utiliza:

- Servidor SSH en 127.0.0.1:2222.
- Puerto local reenviado 127.0.0.1:18766.
- Servicio HTTP ficticio en 127.0.0.1:18765.
- Validación estricta de identidad del servidor.
- Autenticación obligatoria mediante llave pública.
- Información completamente sintética.
- Identificación del proceso propietario del puerto reenviado.
- Verificación SHA-256 del contenido recibido.

Se restringe la configuración del servidor SSH mediante las siguientes directivas:

| Directiva | Configuración anterior | Configuración final |
|---|---|---|
| AllowTcpForwarding | yes | local |
| PermitOpen | any | 127.0.0.1:18765 |
| PermitListen | any | none |
| GatewayPorts | no | no |
| PasswordAuthentication | no | no |
| AuthenticationMethods | publickey | publickey |

Se permite exclusivamente el reenvío TCP local hacia el destino requerido por el laboratorio.

La política restringe los mecanismos de reenvío de OpenSSH, pero no constituye un aislamiento completo de las operaciones que puede realizar una cuenta con acceso a terminal.

### Arquitectura experimental

Windows → Puerto local 18766 → Cliente OpenSSH → Transporte SSH cifrado → OpenSSH independiente en Ubuntu WSL2 → Servicio HTTP ficticio 18765.

El transporte SSH protege la comunicación entre el cliente y el servidor SSH.

El servicio HTTP no utiliza TLS directamente.

El laboratorio utiliza Windows y Ubuntu WSL2 dentro de una misma computadora y no equivale a una VPN de red completa.

### Justificación con datos del sistema

| Indicador | Resultado observado |
|---|---|
| Distribución Linux | Ubuntu 24.04.2 LTS |
| Entorno | WSL2 |
| Cliente OpenSSH | 9.5p2 |
| Servidor OpenSSH | 9.6p1 |
| Python | 3.12.3 |
| curl | 8.5.0 |
| Autenticación | Ed25519 |
| Identidad del servidor | Verificada |
| Protocolo | SSH 2.0 |
| Intercambio de llaves | curve25519-sha256 |
| Cifrado negociado | chacha20-poly1305@openssh.com |
| Puerto SSH independiente | 2222 |
| Destino autorizado | 127.0.0.1:18765 |
| Puerto local del túnel | 18766 |
| Proceso propietario del túnel | ssh.exe |
| PID del cliente durante la prueba | 96220 |
| Etapas experimentales satisfactorias | 8/8 |
| Solicitudes HTTP consecutivas | 5/5 |
| Código HTTP observado | 200 |
| Tamaño del archivo original | 113 bytes |
| Tamaño del archivo recibido | 113 bytes |
| Integridad SHA-256 | Coincidente |
| Pruebas negativas satisfactorias | 2/2 |
| Reenvío hacia destino no autorizado | Rechazado |
| Reenvío remoto | Rechazado |
| Túnel autorizado después de las pruebas negativas | Operativo |
| Recargas de configuración | 1 |
| Sintaxis de configuración | Código 0 |
| Cierre controlado | Satisfactorio |
| Evidencias complementarias recibidas | 45 |
| Evidencias complementarias seleccionadas | 35 |
| Evidencias originales conservadas | 5/5 |
| Total de evidencias | 40 |
| Archivos de código fuente modificados | 0 |

La negociación criptográfica se identificó mediante los registros de diagnóstico del cliente OpenSSH.

No se realizó una captura independiente de paquetes.

### Verificación de integridad

Se utilizó un archivo de información sintética de 113 bytes.

El contenido se recuperó desde Windows mediante el puerto local reenviado y se almacenó temporalmente fuera del repositorio.

Se comparó el hash SHA-256 del archivo original en Ubuntu con el del archivo recibido en Windows.

Ambos coincidieron con el siguiente valor:

`d464a9bf33abdff0494d44873a6f3cec58711d61f1edc2c1fec82ae3e4ae8242`

El resultado confirma que los bytes recibidos coincidieron con el archivo original durante la prueba.

La comparación no constituye por sí sola una demostración independiente del cifrado del transporte.

### Validación de restricciones

| Operación | Resultado |
|---|---|
| Reenvío local hacia el servicio HTTP autorizado | Permitido |
| Reenvío local hacia el puerto 80 | Rechazado administrativamente |
| Reenvío remoto | Rechazado con código 255 |
| Consulta mediante el túnel autorizado después de las pruebas negativas | HTTP 200 |

Las pruebas negativas se realizaron mediante una identidad SSH autorizada.

El rechazo correspondió a las operaciones de reenvío solicitadas, no a un fallo de autenticación.

Esto permitió comprobar la diferencia entre autenticación y autorización.

### Diferenciación del reenvío automático de WSL2

Durante el diagnóstico se observó que Windows podía acceder al puerto 18765 antes de establecer el túnel SSH.

Esta condición es compatible con los mecanismos de comunicación localhost proporcionados por WSL2.

Para distinguir ambos mecanismos se comprobó:

- Puerto 18766 inaccesible antes de establecer el túnel.
- Puerto 18766 perteneciente al proceso ssh.exe durante la prueba.
- Puerto 18766 accesible con el túnel activo.
- Puerto 18766 inaccesible después de finalizar el túnel.
- Puerto 18765 todavía disponible después de cerrar el túnel y antes de detener el servicio HTTP.

Estos resultados respaldan la identificación del reenvío proporcionado por OpenSSH.

### Incidencias y correcciones

**INC-SEG10-01 — Bloqueo de terminal Ubuntu.**

Una terminal Ubuntu dejó de responder durante la preparación del laboratorio.

Se abrió una nueva terminal directa mediante WSL2 y se comprobó que la instancia independiente continuaba operativa.

No fue necesario reiniciar WSL2 ni Docker Desktop.

No se determinó la causa raíz del bloqueo.

**INC-SEG10-02 — Error de transcripción de SHA-256.**

ChatGPT proporcionó inicialmente un hash esperado con 63 caracteres hexadecimales, omitiendo una letra f.

La primera comparación devolvió False.

La participante identificó la discrepancia y se corrigió el procedimiento obteniendo directamente el hash original desde Ubuntu mediante sha256sum.

La comparación posterior devolvió True.

No fue necesario reiniciar el túnel ni descargar nuevamente el contenido.

El resultado inicial no acreditaba una alteración del archivo.

**INC-SEG10-03 — Error en argumento de ps.**

Durante la identificación final del proceso SSH se introdujo un argumento incompleto.

Se corrigió la opción args y se verificó la identidad del proceso antes de detenerlo.

La incidencia no afectó los resultados experimentales.

### Conservación y recuperación

Antes de modificar la configuración se creó el respaldo:

`/etc/ssh/sshd_config_seg09.pre_seg10.bak`

Se comprobó su integridad mediante SHA-256 y se validó su sintaxis.

Se conservó la configuración restrictiva al finalizar el laboratorio.

No se realizó una restauración experimental completa del respaldo.

La restauración de dicho archivo implicaría recuperar una política de reenvío más amplia y deberá evaluarse antes de aplicarla.

Se conservaron:

- Llaves Ed25519 de SEG-09.
- Archivo de identidad conocida del servidor.
- Autorizaciones del laboratorio.
- Configuración SSH endurecida.
- Respaldos.
- Registros de autenticación y reenvío.

Al finalizar se cerraron los túneles, el servidor HTTP ficticio y exclusivamente la instancia independiente de OpenSSH.

Los servicios originales SSH, ssh.socket y Apache permanecieron activos.

Docker Desktop continuó en ejecución y se observó un contenedor saludable.

No se acredita una conciliación exhaustiva de todos los contenedores, redes y volúmenes.

### Consecuencias positivas

- Se conserva y amplía el trabajo original de SEG-10.
- Se reutilizan los controles de autenticación de SEG-09.
- Se restringen los destinos permitidos para el reenvío TCP.
- Se comprueba el rechazo de operaciones no autorizadas.
- Se identifica el transporte criptográfico negociado.
- Se verifica la integridad del contenido transmitido.
- Se distingue el túnel SSH del reenvío automático de WSL2.
- Se conservan los servicios originales.
- Se obtiene un procedimiento reproducible para la futura integración entre nodos.
- Se conservan íntegramente las evidencias originales.

### Limitaciones y riesgos residuales

- Windows y Ubuntu WSL2 pertenecen a una misma computadora.
- No se acredita comunicación cifrada entre nodos independientes.
- No se implementó una VPN de red completa.
- El servicio HTTP ficticio no utiliza TLS directamente.
- No se realizó una captura independiente de paquetes.
- La verificación SHA-256 se limita al archivo sintético utilizado.
- Las cinco solicitudes consecutivas no constituyen una prueba de carga.
- No se evaluó rendimiento, latencia ni capacidad máxima del túnel.
- Las restricciones de reenvío no sustituyen reglas generales de firewall.
- No se realizaron modificaciones de NAT, ACL o firewall.
- No se realizó una restauración experimental completa.
- No se verificó accesibilidad desde la LAN o Internet.
- No se acredita seguridad de producción.
- Permanece pendiente la revisión independiente.
- Permanece pendiente verificar GitHub Actions sobre el nuevo PR.

### Integración futura

El equipo deberá identificar los nodos, servicios, puertos y subredes de la infraestructura definitiva.

Se deberá evaluar el uso de túneles SSH para servicios puntuales o una VPN para comunicaciones permanentes entre redes.

La selección definitiva dependerá de las necesidades de Ingeniería de Datos, FastAPI, Flutter y Seguridad.

Las direcciones y puertos utilizados durante el laboratorio no deberán trasladarse automáticamente al entorno definitivo.

### Criterio de cumplimiento

La validación complementaria local de SEG-10 se considera satisfactoria.

El cumplimiento integral permanece pendiente hasta implementar y verificar comunicaciones protegidas entre nodos reales.

El Issue #33 permanecerá abierto mientras no se acrediten los criterios pendientes de integración y revisión independiente.

### Trazabilidad

**Issue:** #33 — SEG-10.

**Rama:** `feature/seg10-tunel-ssh`.

**Antecedente:** Issue #24 — SEG-09.

**PR antecedente:** #154.

**Decisión antecedente:** DEC-043.

**Documento técnico:** `docs/seguridad/seg10_tunel_ssh.md`.

**Evidencias:** `docs/seguridad/evidencias/issue_33/`.

**Cantidad de evidencias:** 40 imágenes PNG, correspondientes a cinco originales y 35 complementarias.

**Bitácora IA:** `docs/bitacora_ia.md`.

**Commit de documentación y evidencias:** `9d1e9cb`.

**Pull Request:** #159.

**GitHub Actions:** pendiente de verificación.

## DEC-047 — Criptografía aplicada a reportes de auditoría y gestión de secretos

**Fecha:** 02/12/2026.

**Responsable:** Valeria Bernal Salcedo.

**Área:** Seguridad en Sistemas de Cómputo.

**Estado:** Implementado y validado localmente; pendiente de integración.

### Contexto

Los requisitos SEG-19, SEG-20 y SEG-21 solicitan demostrar almacenamiento seguro de contraseñas, cifrado simétrico de información sensible y firma o verificación de integridad mediante un par de llaves.

El proyecto ya dispone de hashing Argon2id, autenticación JWT, HTTPS/TLS, SSH y mecanismos de cifrado de almacenamiento demostrados durante Ingeniería de Datos.

Se requiere complementar estas implementaciones sin modificar innecesariamente los servicios existentes.

### Alternativas consideradas

1. Incorporar un segundo mecanismo de hashing de contraseñas.
2. Cifrar directamente columnas de PostgreSQL utilizadas por los servicios.
3. Desarrollar ejemplos criptográficos independientes del proyecto.
4. Reutilizar Argon2id y aplicar cifrado autenticado y firma digital a reportes sintéticos de auditoría.
5. Implementar infraestructura centralizada de gestión de claves y certificados.

### Decisión adoptada

Se seleccionó la cuarta alternativa.

Se reutiliza el hashing Argon2id desarrollado y validado en SEG-14 para satisfacer SEG-19.

Para SEG-20 se utiliza AES-256-GCM, con claves de 256 bits y nonces aleatorios de 96 bits.

Para SEG-21 se utiliza Ed25519, con una llave privada temporal para firmar y una llave pública para verificar.

Ambos mecanismos se aplican a un reporte de diez eventos sintéticos generado mediante la demostración existente de SEG-17.

Las claves secretas se generan durante cada ejecución y no se guardan deliberadamente en archivos.

La herramienta se implementa en `backend/scripts/demostrar_criptografia.py`, utilizando la dependencia de desarrollo cryptography.

También se actualizan `.env.example`, `.gitignore` y la documentación de SEG-22.

### Justificación

La alternativa seleccionada demuestra los requisitos criptográficos mediante información representativa del sistema.

Permite conservar la arquitectura existente, evitar duplicación de mecanismos y realizar pruebas positivas y negativas reproducibles.

AES-GCM proporciona confidencialidad y autenticación del contenido.

Ed25519 proporciona integridad y autenticidad criptográfica respecto al par de llaves utilizado.

La generación temporal de claves reduce la necesidad de almacenar secretos durante el laboratorio.

### Validación

- Diez cuentas sintéticas inspeccionadas en PostgreSQL.
- Ocho cuentas con formato Argon2id y hashes de 97 caracteres.
- Dos cuentas de demostración deshabilitadas.
- Cero cuentas clasificadas en otros formatos.
- 15 pruebas nuevas de cifrado simétrico aprobadas.
- Seis pruebas nuevas de firma digital e integración aprobadas.
- 21 pruebas criptográficas nuevas aprobadas.
- Cobertura específica del script del 45 %.
- Diez comprobaciones criptográficas reales aprobadas.
- Reporte original de 1 858 bytes y cifrado de 1 891 bytes.
- Igualdad del contenido original y recuperado.
- SHA-256 coincidente.
- Firma Ed25519 de 64 bytes.
- Llave pública de 32 bytes.
- Rechazo de claves, contenido cifrado, firmas y mensajes alterados según los escenarios evaluados.
- 613 pruebas totales del backend aprobadas.
- Cobertura general del 93.95 %.
- Ruff aprobado.
- Bandit sin hallazgos medios o altos.
- Cuatro hallazgos bajos preexistentes en el backend y dos bajos en el nuevo script.
- pip-audit sin vulnerabilidades conocidas en dependencias auditables.
- Exclusiones de secretos verificadas.

### Consecuencias positivas

- Se reutilizan controles criptográficos existentes.
- Se demuestra el cifrado de información representativa del sistema.
- Se demuestra firma digital y verificación de contenido alterado.
- Se evitan cambios innecesarios en PostgreSQL y Flutter.
- Se incorporan pruebas reproducibles.
- Se actualiza la configuración externa del backend.
- Se fortalece la exclusión de archivos sensibles.
- Se conserva la trazabilidad con SEG-14, SEG-17 y SEG-22.

### Limitaciones y riesgos residuales

- El cifrado se aplica únicamente a reportes sintéticos de laboratorio.
- Las claves simétricas y privadas son temporales.
- No se implementan almacenamiento persistente, rotación ni recuperación de llaves.
- El archivo cifrado no puede recuperarse después de perder su clave.
- No se implementa una infraestructura institucional de confianza para llaves públicas.
- No se acredita cifrado automático de todas las bitácoras ni de bases de datos productivas.
- La cobertura del script es del 45 %, complementada mediante una demostración independiente.
- Se conservan dos hallazgos bajos de Bandit relacionados con subprocess, justificados por la ejecución controlada de un script local.
- Las búsquedas de secretos utilizan patrones seleccionados y no constituyen una auditoría exhaustiva.
- No se acredita una implementación criptográfica integral de producción.

### Trazabilidad

**Rúbrica:** SEG-19, SEG-20, SEG-21 y revisión SEG-22.

**Issue:** #162.

**Rama:** `feature/seg-criptografia-secretos`.

**Documentación técnica:** `docs/seguridad/seg19_seg20_seg21_criptografia.md`.

**Gestión de secretos:** `docs/seguridad/seg22_secretos.md`.

**Evidencias:** `docs/seguridad/evidencias/issue_162/`.

**Script:** `backend/scripts/demostrar_criptografia.py`.

**Pruebas:** `backend/tests/test_seg20_seg21_criptografia.py`.

## DEC-048 — Firewall restrictivo mediante nftables en espacios de nombres de red aislados

- **Fecha:** 2026-12-02.
- **Responsable:** Vanessa Carolina Torres Rojas (@carii-tr).
- **Estado:** Implementada, validada experimentalmente e integrada en main mediante el PR #163. Pendiente de aplicación y verificación en la infraestructura definitiva.
- **Materia:** Seguridad en Sistemas de Cómputo I.
- **Rúbrica:** SEG-11.
- **Entrega original:** Segunda.
- **Antecedentes:** SEG-08, SEG-09, SEG-10, SEG-26 y SEG-30.

### Contexto

El proyecto Cafeterías UAA requiere establecer controles de exposición mínima para los servicios de API, administración remota, bases de datos y comunicaciones privadas entre nodos.

La rúbrica SEG-11 solicita configurar firewall y exponer únicamente los puertos imprescindibles de API, SSH/VPN y redes privadas.

Durante las actividades SEG-26 y SEG-30 se identificó que PostgreSQL nativo escucha en todas las interfaces de Windows, mientras que varios servicios Docker utilizan publicaciones limitadas a localhost o redes internas.

Se requiere comprobar experimentalmente el funcionamiento de una política restrictiva y evaluar los servicios existentes sin comprometer la disponibilidad de la infraestructura previamente implementada.

El entorno de desarrollo también contiene servicios SSH, Apache, PostgreSQL, interfaces de virtualización y contenedores utilizados en Ingeniería de Datos.

Una modificación directa de las reglas generales de firewall podría afectar estas dependencias.

### Alternativas consideradas

1. **Modificar directamente Windows Defender Firewall:** permite controlar la exposición del anfitrión, pero requiere conocer las reglas existentes, perfiles activos, aplicaciones, interfaces y dependencias de todos los servicios. Una configuración incorrecta podría afectar otros proyectos o comunicaciones necesarias.

2. **Configurar UFW en el entorno principal de Ubuntu WSL2:** proporciona una interfaz simplificada para administrar reglas, pero modificaría la política general del entorno Linux y no garantizaría aislamiento respecto a los servicios existentes.

3. **Implementar nftables dentro de contenedores Docker:** permitiría construir un entorno experimental, pero requeriría revisar capacidades administrativas, configuración de redes y efectos sobre la infraestructura de contenedores.

4. **Implementar nftables dentro de espacios de nombres de red independientes:** permite utilizar mecanismos reales de filtrado del kernel Linux, crear interfaces y rutas propias, controlar los servicios experimentales y retirar las reglas sin modificar el firewall general del anfitrión.

### Decisión tomada

Seleccionar la cuarta alternativa: implementar nftables dentro de un laboratorio aislado mediante espacios de nombres de red de Linux.

Se utilizarán:

- Ubuntu WSL2 como entorno de ejecución.
- nftables como herramienta de filtrado.
- Tres espacios de nombres de red.
- Dos pares de interfaces virtuales veth.
- Dos servicios HTTP con contenido sintético.
- curl para las pruebas de conectividad.
- SHA-256 y comparación byte por byte para verificar integridad.
- Contadores de nftables para comprobar aceptación y descarte de paquetes.

El servicio general de nftables permanecerá enmascarado e inactivo.

La configuración se aplicará exclusivamente mediante `ip netns exec` dentro del namespace experimental.

No se modificarán las reglas generales de Windows Defender Firewall, Hyper-V ni Ubuntu durante la validación local.

### Arquitectura experimental

| Namespace | Interfaz | Dirección IPv4 |
|---|---|---|
| seg11-cliente-ok | s11-ok | 10.211.11.2/24 |
| seg11-cliente-no | s11-no | 10.211.12.2/24 |
| seg11-servidor | s11-srv-ok | 10.211.11.1/24 |
| seg11-servidor | s11-srv-no | 10.211.12.1/24 |

El servidor experimental contiene dos servicios HTTP:

- TCP 18080: servicio autorizado.
- TCP 18081: servicio restringido.

Ambos servicios permanecen activos durante las pruebas de línea base, aplicación de firewall y recuperación.

No se configuran rutas predeterminadas IPv4 ni conexiones deliberadas con las redes existentes de Docker, Wi-Fi, Tailscale o VirtualBox.

Se deshabilita el reenvío IPv4 exclusivamente dentro del namespace del servidor experimental.

### Política de filtrado

| Cadena | Política |
|---|---|
| input | drop |
| forward | drop |
| output | accept |

Las reglas de entrada establecen:

- Descarte de conexiones inválidas.
- Permisión de comunicaciones loopback.
- Permisión de conexiones establecidas y relacionadas.
- Permisión de conexiones nuevas TCP 18080 únicamente desde la interfaz `s11-srv-ok`, origen `10.211.11.2` y destino `10.211.11.1`.
- Descarte de conexiones restantes hacia TCP 18081.
- Descarte de conexiones restantes hacia TCP 18080.
- Registro limitado del tráfico residual.
- Descarte del tráfico entrante no autorizado.

Las reglas de aceptación y bloqueo incluyen contadores de paquetes y bytes.

Las restricciones por dirección e interfaz no sustituyen los mecanismos de autenticación criptográfica.

### Justificación con datos del sistema

El diagnóstico confirmó que el kernel WSL2 dispone de las capacidades necesarias:

| Capacidad | Estado |
|---|---|
| CONFIG_NET_NS | Habilitada |
| CONFIG_NETFILTER | Habilitada |
| CONFIG_NF_TABLES | Habilitada |
| CONFIG_NF_CONNTRACK | Habilitada |
| CONFIG_VETH | Habilitada |

Se verificó experimentalmente la creación de espacios de nombres temporales, interfaces virtuales y tablas nftables.

La validación de sintaxis de la configuración y su aplicación dentro del namespace experimental devolvieron código de salida 0.

### Resultados experimentales

| Indicador | Resultado |
|---|---|
| Etapas experimentales ejecutadas | 8/8 |
| Namespaces creados | 3 |
| Pares veth creados | 2 |
| Interfaces virtuales | 4 |
| Servicios HTTP sintéticos | 2 |
| Solicitudes HTTP de línea base | 4/4 satisfactorias |
| Solicitudes HTTP autorizadas con firewall | 9/9 satisfactorias |
| Conexiones TCP no autorizadas | 3/3 bloqueadas |
| Solicitudes ICMP no autorizadas | 3/3 bloqueadas |
| Paquetes descartados | 12 |
| Bytes descartados | 792 |
| Integridad del contenido autorizado | Coincidente |
| Integridad de paquetes instalados | 3/3 coincidentes |
| Recuperación HTTP | 4/4 |
| Recuperación ICMP | 3/3 |
| Namespaces eliminados | 3/3 |
| Evidencias originales recibidas | 96 |
| Evidencias seleccionadas | 85 |
| Enlaces de evidencias verificados | 85/85 |

### Comparación experimental

| Comunicación | Sin firewall | Con firewall | Después de recuperación |
|---|---|---|---|
| Cliente autorizado hacia TCP 18080 | HTTP 200 | HTTP 200 | HTTP 200 |
| Cliente autorizado hacia TCP 18081 | HTTP 200 | Bloqueada | HTTP 200 |
| Cliente no autorizado hacia TCP 18080 | HTTP 200 | Bloqueada | HTTP 200 |
| Cliente no autorizado hacia TCP 18081 | HTTP 200 | Bloqueada | HTTP 200 |
| ICMP echo desde cliente autorizado | 3/3 | 0/3 | 3/3 |

La conservación de los mismos procesos HTTP permitió demostrar que las restricciones correspondieron a las reglas del firewall y no a la detención de los servicios.

Las conexiones TCP bloqueadas presentaron código curl 28 y no recibieron contenido HTTP.

### Contadores de filtrado

| Regla | Paquetes | Bytes |
|---|---:|---:|
| Conexiones establecidas y relacionadas | 47 | 3164 |
| Conexiones nuevas autorizadas | 9 | 540 |
| Bloqueo TCP 18081 | 6 | 360 |
| Bloqueo TCP 18080 | 3 | 180 |
| Descarte residual | 3 | 252 |

Los contadores corresponden a paquetes y bytes procesados por las reglas, no a solicitudes HTTP individuales.

El total de doce paquetes y 792 bytes descartados acredita el funcionamiento de los bloqueos experimentales.

### Integridad de la configuración

La configuración original utilizada durante las pruebas se incorporó al repositorio sin modificaciones.

**Archivo:**

`docs/seguridad/configuraciones/seg11/seg11_firewall.nft`

**SHA-256:**

`1d9f4b5060d7d3c07b9273679e3ac46d1051f09c43502fb001f4a05cd8e1e280`

El hash obtenido en Ubuntu coincidió con el calculado posteriormente en Windows.

También se comprobó que el identificador Git del archivo original coincidiera con el identificador del contenido incorporado al índice.

**Identificador Git del contenido:**

`09fe6a7f01b8aa0c01eb3b31dc5b4ca659a9cef5`

La configuración versionada corresponde al archivo efectivamente probado.

### Incidencias y correcciones

**INC-SEG11-01 — Herramientas de firewall inicialmente ausentes.**

El entorno Ubuntu no disponía inicialmente de nftables, iptables, UFW ni firewalld como comandos disponibles.
Se verificaron las capacidades del kernel y se seleccionó nftables como herramienta experimental.

**INC-SEG11-02 — Conectividad externa de WSL2.**

La instalación mediante APT falló debido a errores de conectividad IPv6 y tiempos de espera agotados en IPv4.
Windows pudo establecer conexiones con el repositorio oficial de Ubuntu mediante TCP 80 y TCP 443.
Ubuntu pudo comunicarse con su gateway virtual, pero no con los destinos externos probados.
Se identificó un solapamiento entre la subred Wi-Fi y la subred virtual WSL2.
El solapamiento constituye una hipótesis de la incidencia, no una causa demostrada.
No se modificaron rutas, DNS, interfaces ni configuraciones de virtualización.

**INC-SEG11-03 — Descarga e instalación alternativa.**

Se descargaron desde Windows tres paquetes oficiales de Ubuntu mediante HTTPS.
Se verificó la coincidencia de sus hashes SHA-256 con los registrados en el catálogo APT local.
Los paquetes se copiaron al sistema de archivos de Linux y se verificaron nuevamente sus hashes.
La preparación de instalación local mediante APT con `--no-download` presentó un error.
Se sustituyó el procedimiento por una simulación y posterior instalación directa mediante dpkg.
La instalación definitiva devolvió código 0 y la auditoría de dpkg no reportó incidencias.

**INC-SEG11-04 — Reenvío IPv4 habilitado.**

El namespace experimental del servidor presentó inicialmente `net.ipv4.ip_forward = 1`.
Se corrigió exclusivamente dentro del namespace experimental.
El entorno principal conservó el valor original 1.

**INC-SEG11-05 — Registros del kernel no observados.**

Se implementó una regla de registro limitado con prefijo `SEG11-DROP:`.
Durante las pruebas ICMP no se observaron mensajes correspondientes en journalctl ni dmesg.
El descarte sí quedó acreditado mediante los contadores de nftables.
No se modificaron parámetros globales del kernel para habilitar el registro.
La emisión efectiva de eventos de bloqueo permanece pendiente de verificación.

**INC-SEG11-06 — Errores de concatenación de comandos.**

Durante la descarga de paquetes y la conciliación Docker se concatenaron accidentalmente comandos independientes.
Se repitieron individualmente y se obtuvieron los resultados esperados.
Las incidencias no afectaron la configuración ni los resultados de filtrado.

### Evaluación de infraestructura del proyecto

Se confirmó que los tres perfiles del firewall de Windows permanecían habilitados, con política predeterminada de entrada Block y salida Allow.
PostgreSQL nativo continuó escuchando en `0.0.0.0:5432` y `[::]:5432`.
La conexión TCP local desde Windows fue satisfactoria.
La conexión TCP desde Ubuntu WSL2 hacia el puerto 5432 del anfitrión presentó timeout.
Este resultado no puede atribuirse exclusivamente al firewall debido a la incidencia de conectividad previamente identificada.
No se comprobó accesibilidad desde otros equipos físicos.
De los dieciséis puertos consultados mediante Windows localhost IPv4, únicamente TCP 22 y TCP 5432 aceptaron conexiones durante las pruebas.
Los resultados negativos de los demás puertos no acreditan automáticamente un bloqueo de firewall, debido a servicios detenidos y diferencias de interfaces o familias de direcciones.

### Política propuesta para la infraestructura definitiva

| Servicio | Puerto | Acceso propuesto |
|---|---|---|
| API HTTPS | 443 o puerto TLS acordado | Clientes autorizados |
| FastAPI interno | 8000/8001 según configuración | Proxy o componentes internos |
| SSH | 22 o puerto acordado | Administradores autorizados |
| PostgreSQL | 5432 | Backend y nodos requeridos |
| Replicación PostgreSQL | Según topología | Nodos autorizados |
| MongoDB | 27017 | Componentes internos autorizados |
| Túneles | Según mecanismo seleccionado | Nodos autorizados |
| Puertos experimentales | Según laboratorio | Entornos aislados |
| Otros puertos innecesarios | Cualquiera | Denegar por defecto |

La política definitiva deberá adaptarse a las direcciones, interfaces, servicios y dependencias reales.
Esta propuesta no implica que las reglas hayan sido aplicadas a la infraestructura distribuida.

### Recuperación y conservación de infraestructura

Antes de retirar las reglas se guardaron la configuración efectiva y los contadores finales.
Se eliminó exclusivamente la tabla `inet seg11_firewall` dentro del namespace experimental.
Se recuperaron las cuatro conexiones HTTP iniciales y la conectividad ICMP.
Posteriormente se detuvieron los dos servicios HTTP y se eliminaron los tres namespaces junto con sus interfaces virtuales.

La conciliación final registró:

| Recurso | Inicial | Final |
|---|---|---|
| Interfaces principales Ubuntu | lo, eth0 | lo, eth0 |
| Namespaces registrados | 0 | 0 |
| Reglas nftables principales visibles | Ninguna | Ninguna |
| Reenvío IPv4 principal | 1 | 1 |
| SSH Service | Active | Active |
| SSH Socket | Active | Active |
| Apache | Active | Active |
| Contenedores Docker | 16 | 16 |
| Contenedores activos | 1 | 1 |
| Redes Docker | 8 | 8 |
| Volúmenes Docker | 40 | 40 |
| Réplica DAT-12 | Healthy | Healthy |
| Perfiles de firewall Windows habilitados | 3 | 3 |
| Reglas Windows identificadas | 796 | 796 |
| PostgreSQL nativo | Running | Running |
| Conectividad TCP local PostgreSQL | Disponible | Disponible |

La comparación de archivos de reglas nftables del entorno principal devolvió código 0.
La conciliación de Windows se realizó mediante políticas y cantidades, no mediante una comparación exhaustiva de cada regla individual.
Se conservaron los paquetes nftables y sus dos dependencias, el servicio enmascarado e inactivo y los archivos reproducibles del laboratorio.
No se realizó una reversión completa de la instalación de herramientas.

### Consecuencias positivas

- Se implementa un mecanismo real de firewall utilizando Netfilter.
- Se comprueba el filtrado por interfaz, origen y puerto.
- Se verifica el principio de denegación por defecto.
- Se conserva la disponibilidad de las comunicaciones autorizadas.
- Se comprueba la integridad del contenido recibido.
- Se demuestra la recuperación de conectividad al retirar las restricciones.
- Se conserva la infraestructura existente durante el laboratorio.
- Se proporciona una configuración reproducible y verificable mediante hash.
- Se identifican riesgos de exposición de servicios.
- Se establecen antecedentes técnicos para SEG-12 y SEG-13.
- Se conservan evidencias de resultados satisfactorios, errores y limitaciones.

### Limitaciones y riesgos residuales
- El laboratorio se ejecutó dentro de una misma computadora.
- Los namespaces no equivalen a servidores físicos independientes.
- Los servicios experimentales no corresponden a la API ni a las bases de datos reales.
- No se acredita la aplicación de una política definitiva entre nodos reales.
- No se comprobó accesibilidad desde otros equipos físicos o Internet.
- No se realizó una evaluación exhaustiva de IPv6.
- La política experimental de salida es permisiva.
- El bloqueo general de nuevas solicitudes ICMP deberá adaptarse a los requisitos de una red definitiva.
- No se realizaron pruebas de carga, saturación o resistencia frente a ataques.
- No se observaron registros del kernel asociados a los bloqueos.
- La conectividad externa de WSL2 continúa pendiente de resolución.
- El solapamiento de subredes es una hipótesis de la incidencia, no una causa demostrada.
- PostgreSQL continúa escuchando en todas las interfaces.
- No se acredita que el timeout hacia PostgreSQL sea causado exclusivamente por el firewall.
- La conciliación de Windows no constituye una auditoría exhaustiva de todas las reglas individuales.
- Los paquetes nftables permanecen instalados con el servicio enmascarado.
- Los resultados negativos de conectividad local no acreditan automáticamente bloqueos del firewall.

### Integración futura
El equipo deberá identificar los nodos, servicios, interfaces y puertos definitivos de Cafeterías UAA. Será necesario establecer una matriz de comunicaciones autorizadas y coordinar las reglas de firewall con los requisitos de NAT y ACL correspondientes a SEG-12 y SEG-13.

Para completar la integración definitiva será necesario:
- Identificar las direcciones, interfaces y servicios reales.
- Definir los orígenes autorizados para API, SSH, PostgreSQL y MongoDB.
- Adaptar las reglas experimentales a la arquitectura definitiva.
- Coordinar la política de firewall con NAT y ACL.
- Establecer mecanismos de administración y recuperación.
- Verificar conexiones desde orígenes autorizados y no autorizados.
- Comprobar la exposición efectiva de los servicios desde otros equipos.
- Verificar la emisión efectiva de registros de bloqueo y su relación con SEG-18.
- Evaluar la exposición efectiva de PostgreSQL y MongoDB.
- Documentar las reglas, resultados y evidencias de integración definitiva.
- Registrar los pendientes en el seguimiento de integración de infraestructura y Seguridad.

La configuración experimental no deberá aplicarse directamente a servidores remotos o al entorno principal sin adaptar previamente sus reglas y comprobar sus dependencias.

### Criterio de cumplimiento
La validación experimental local de SEG-11 se considera completada. Los resultados acreditan el funcionamiento de una política restrictiva mediante nftables, incluyendo la aceptación de conexiones autorizadas, el bloqueo de conexiones no autorizadas, la verificación de contadores y la recuperación controlada de conectividad.
La implementación original se encuentra integrada en main mediante el PR #163, con GitHub Actions satisfactorio. La emisión efectiva de registros de bloqueo del kernel permanece sin acreditar.
El cumplimiento integral de la rúbrica permanece pendiente de aplicar y verificar la política de exposición mínima de servicios en la infraestructura definitiva.
El Issue #160 podrá cerrarse dentro de su alcance experimental y documental, conservando los pendientes técnicos en el seguimiento de integración definitiva de infraestructura y Seguridad.

- **Estado experimental:** Completado.
- **Estado de la rúbrica SEG-11:** Corregir.

### Trazabilidad
- **Rúbrica:** SEG-11.
- **Issue:** #160.
- **Decisión técnica:** DEC-048.
- **Rama:** `feature/seg11-firewall`.

**Antecedentes:**
- SEG-08 — Issue #20, DEC-040.
- SEG-09 — Issue #24, DEC-043.
- SEG-10 — Issue #33, DEC-046.
- SEG-26 — Issue #139, DEC-038.
- SEG-30 — Issue #55, DEC-039.

**Archivos y referencias:**
- **Documento técnico:** `docs/seguridad/seg11_firewall.md`.
- **Configuración reproducible:** `docs/seguridad/configuraciones/seg11/seg11_firewall.nft`.
- **Evidencias:** `docs/seguridad/evidencias/issue_160/`.
- **Cantidad de evidencias:** 85 imágenes PNG.
- **Referencias de evidencias verificadas:** 85/85.
- **Bitácora IA:** `docs/bitacora_ia.md`.
- **Registro de decisiones:** `docs/registro_decisiones.md`.

**Implementación original:**
- **Commit de implementación y documentación:** `4217d59`.
- **Commit de trazabilidad:** `f47a859`.
- **Commit de sincronización con main:** `b5f4a88`.
- **Commit de vinculación del PR:** `592694c1e740f603b84218fd4e5081df0421ba5b`.
- **Pull Request:** [#163](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/163).
- **GitHub Actions:** [Python CI #402 — Success](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47028697219).
- **ID de ejecución:** `47028697219`.
- **Merge commit:** `e6c67a5b423029178b91323e72e33c69b4a3f5ce`.
- **Integración en main:** Completada el 02/12/2026.

### Actualización de integración y cierre experimental — 03/12/2026
Se realizó una revisión complementaria de la implementación experimental de SEG-11 para consolidar los resultados, la documentación y su trazabilidad. Se verificaron la configuración nftables incorporada en main, los resultados experimentales documentados, los contadores de filtrado, la correspondencia de las referencias de evidencias y la integración del PR #163.

| Elemento | Resultado |
|---|---|
| Issue | #160 |
| Decisión técnica | DEC-048 |
| Etapas experimentales | 8/8 |
| Solicitudes HTTP de línea base | 4/4 |
| Solicitudes HTTP autorizadas con firewall | 9/9 |
| Conexiones TCP no autorizadas bloqueadas | 3/3 |
| Solicitudes ICMP bloqueadas | 3/3 |
| Paquetes aceptados por conexiones establecidas y relacionadas | 47 |
| Bytes aceptados por conexiones establecidas y relacionadas | 3164 |
| Paquetes correspondientes a conexiones nuevas autorizadas | 9 |
| Bytes correspondientes a conexiones nuevas autorizadas | 540 |
| Paquetes descartados | 12 |
| Bytes descartados | 792 |
| Integridad de contenido autorizado | Coincidente |
| Integridad de paquetes instalados | 3/3 |
| Integridad de configuración reproducible | Coincidente |
| Recuperación HTTP | 4/4 |
| Recuperación ICMP | 3/3 |
| Namespaces eliminados | 3/3 |
| Contenedores Docker conservados | 16 |
| Redes Docker conservadas | 8 |
| Volúmenes Docker conservados | 40 |
| Reglas Windows identificadas | 796 |
| Configuraciones nftables | 1 |
| Evidencias originales recibidas | 96 |
| Evidencias seleccionadas | 85 |
| Referencias de evidencias coincidentes | 85/85 |
| Emisión de registros de bloqueo | No acreditada |
| Pull Request de implementación | #163 |
| Merge commit | `e6c67a5b423029178b91323e72e33c69b4a3f5ce` |
| GitHub Actions | Python CI #402 — Success |
| Integración en main | Completada |
| Evidencias revisadas visualmente | 85/85 |
| Secretos de acceso visibles identificados | 0 |
| Solicitudes HTTP satisfactorias durante todo el ciclo | 17 |

#### Regularización de la referencia de decisión técnica
Durante la revisión documental se identificó que algunos documentos originales de SEG-11 referenciaban DEC-047 como identificador de la decisión técnica de firewall. Sin embargo, en el registro consolidado de decisiones:
- DEC-047 corresponde a criptografía aplicada a reportes de auditoría y gestión de secretos.
- DEC-048 corresponde a firewall restrictivo mediante nftables en espacios de nombres de red aislados.

Se regulariza la referencia de SEG-11 utilizando DEC-048 en el documento técnico y la bitácora IA. La descripción del Issue #160 deberá actualizarse con la misma referencia durante su cierre documental.

Esta corrección es exclusivamente documental y no modifica los resultados originales, las configuraciones experimentales ni las evidencias.

#### Verificación de integración
Se confirmó que el PR #163 incorporó 89 archivos:
- 85 evidencias PNG.
- Una configuración nftables reproducible.
- Un documento técnico.
- El registro de decisiones.
- La bitácora IA.

Se verificó la correspondencia de las 85 referencias de evidencias registradas en el documento técnico con los archivos incorporados mediante el PR #163. No se identificaron referencias faltantes ni archivos PNG adicionales respecto al inventario documental.

También se confirmó que la configuración nftables se encuentra disponible en main. El identificador Git del contenido publicado corresponde a:
`09fe6a7f01b8aa0c01eb3b31dc5b4ca659a9cef5`

La ejecución de GitHub Actions correspondiente al commit de vinculación del PR obtuvo resultado Success.

[Consultar GitHub Actions — Python CI #402](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47028697219).

El resultado satisfactorio del CI acredita las comprobaciones automatizadas del repositorio, pero no sustituye las pruebas manuales realizadas dentro del laboratorio experimental. Durante esta revisión documental no se repitieron las pruebas experimentales ni se modificaron las reglas originales, los servicios del proyecto o las evidencias.

#### Revisión de información sensible
El 03/12/2026 se realizó una revisión visual de las 85 evidencias PNG con apoyo de ChatGPT. No se identificaron contraseñas, tokens JWT, llaves privadas ni credenciales de bases de datos visibles.

Se corroboraron los registros finales de los servicios HTTP, con 17 respuestas satisfactorias durante todo el ciclo experimental, y los contadores finales de nftables, con doce paquetes y 792 bytes descartados.

La revisión visual no constituye una auditoría exhaustiva de secretos del repositorio. No se modificaron las evidencias originales ni se repitieron las pruebas experimentales.

### Conclusión
La decisión de implementar nftables mediante espacios de nombres de red aislados permitió verificar experimentalmente una política de firewall basada en denegación predeterminada de entrada y reenvío, manteniendo disponibles las comunicaciones autorizadas.

Las ocho etapas experimentales se completaron satisfactoriamente y permitieron comprobar nueve solicitudes HTTP autorizadas, tres conexiones TCP no autorizadas bloqueadas, tres solicitudes ICMP descartadas y la recuperación posterior de las comunicaciones. Los contadores acreditaron el descarte de doce paquetes y 792 bytes.

Se comprobó la integridad del contenido sintético recibido, de los paquetes utilizados durante la instalación y de la configuración reproducible incorporada al repositorio. La infraestructura original evaluada permaneció disponible durante el procedimiento experimental.

La implementación quedó respaldada mediante una configuración nftables reproducible, 85 evidencias PNG, documentación técnica, registro de decisiones y bitácora IA. La integración original se completó mediante el PR #163, con Python CI #402 satisfactorio. La referencia técnica correcta corresponde a DEC-048.

La emisión efectiva de registros de bloqueo del kernel permanece sin acreditar y deberá comprobarse durante la integración definitiva, en coordinación con SEG-18.

La política experimental constituye una base técnica para configurar controles de exposición mínima en Cafeterías UAA, pero deberá adaptarse a las necesidades reales de API, SSH, PostgreSQL, MongoDB y comunicaciones entre nodos, en coordinación con SEG-12 y SEG-13.

Los pendientes técnicos se conservarán en el seguimiento de integración definitiva de infraestructura y Seguridad.

- **Estado experimental:** Completado.
- **Integración de la implementación en main:** Completada.
- **Integración definitiva:** Pendiente.
- **Estado de la rúbrica SEG-11:** Corregir.

El cierre experimental no acredita un despliegue definitivo.

## DEC-049 — Traducción de direcciones mediante nftables y justificación de NAT según topología

- **Fecha:** 2026-12-02.
- **Responsable:** Vanessa Carolina Torres Rojas (@carii-tr).
- **Estado:** Implementada, validada experimentalmente e integrada en main mediante el PR #168. Pendiente de evaluación de la necesidad de NAT en la infraestructura definitiva y aplicación cuando corresponda.
- **Materia:** Seguridad en Sistemas de Cómputo I.
- **Rúbrica:** SEG-12.
- **Bloque:** Bloque 3 — Redes y comunicaciones.
- **Entrega original:** Segunda (18/11/2026).
- **Fecha límite de integración:** 04/12/2026.
- **Antecedentes:** SEG-08, SEG-09, SEG-10, SEG-11, SEG-26, SEG-30, DAT-11 y DAT-12.

### Contexto

El proyecto Cafeterías UAA contempla una aplicación Flutter, una API desarrollada mediante FastAPI, servicios PostgreSQL distribuidos y una infraestructura MongoDB destinada al almacenamiento y procesamiento de información analítica.

La comunicación entre estos componentes requiere definir mecanismos de direccionamiento, enrutamiento, publicación de servicios y controles de acceso.

La rúbrica SEG-12 establece el requisito de justificar y configurar traducción de direcciones de red cuando corresponda a la infraestructura, presentando un diagrama, reglas y pruebas.

Durante SEG-11 se comprobó el funcionamiento de nftables dentro de espacios de nombres de red aislados, utilizando interfaces virtuales y servicios HTTP sintéticos.

Esta implementación permitió establecer una metodología experimental que conserva los servicios originales y evita modificaciones sobre las reglas generales del sistema.

Durante SEG-26 y SEG-30 también se identificaron publicaciones Docker limitadas a localhost, servicios internos sin publicación y una instancia PostgreSQL nativa que escucha en todas las interfaces del equipo.

Por lo tanto, se requiere determinar si la infraestructura necesita reglas NAT adicionales o si las comunicaciones pueden resolverse mediante los mecanismos existentes de Docker, enrutamiento privado y acceso controlado.

La traducción de direcciones no debe implementarse indiscriminadamente, ya que puede aumentar la complejidad de la infraestructura y dificultar la identificación de los orígenes reales de las comunicaciones.

### Problema identificado

Se requiere comprobar experimentalmente los mecanismos de traducción de direcciones y justificar su aplicación dentro de la arquitectura de Cafeterías UAA.

Los principales aspectos que deben resolverse son:

- Diferenciar NAT de enrutamiento y firewall.
- Comprobar la traducción de direcciones de origen.
- Comprobar la traducción de direcciones y puertos de destino.
- Evaluar masquerade como alternativa a SNAT estático.
- Determinar cuándo se requiere traducción de direcciones entre redes.
- Evitar publicaciones innecesarias de servicios internos.
- Mantener la disponibilidad de los servicios existentes.
- Conservar la infraestructura de Ingeniería de Datos.
- Evitar modificaciones no autorizadas de Windows, WSL2, Docker o routers físicos.
- Establecer procedimientos reproducibles de configuración y recuperación.

### Alternativas consideradas

1. **Configurar NAT directamente en Windows o Hyper-V.**

   Permitiría realizar traducciones sobre la infraestructura de virtualización existente.

   Sin embargo, requeriría modificar configuraciones generales del anfitrión y evaluar sus efectos sobre WSL2, Docker Desktop y otros servicios.

   No se seleccionó debido al riesgo de afectar recursos ajenos al laboratorio experimental.

2. **Modificar las publicaciones y redes Docker existentes.**

   Docker proporciona mecanismos de publicación de puertos y traducción de direcciones para redes bridge.

   Esta alternativa permitiría estudiar dichos mecanismos dentro de contenedores reales, pero implicaría intervenir en recursos utilizados durante las actividades de Ingeniería de Datos.

   No se seleccionó como mecanismo principal de implementación.

3. **Implementar únicamente enrutamiento privado sin NAT.**

   Permitiría establecer comunicaciones entre segmentos con rutas compatibles.

   Esta alternativa constituye una solución válida cuando los componentes disponen de conectividad directa y no requieren modificar sus direcciones.

   Sin embargo, por sí sola no permite comprobar experimentalmente los mecanismos SNAT y DNAT solicitados dentro de la actividad.

4. **Implementar NAT mediante nftables dentro de espacios de nombres de red independientes.**

   Permite utilizar mecanismos reales de traducción y seguimiento de conexiones del kernel Linux.

   Facilita la creación de segmentos aislados, la configuración de un router virtual, la comprobación de direcciones traducidas y la retirada controlada de las reglas.

   También permite reutilizar las herramientas y conocimientos adquiridos durante SEG-11.

### Decisión tomada

Seleccionar la cuarta alternativa para la validación experimental de SEG-12.

Implementar un laboratorio IPv4 aislado mediante tres namespaces de Linux, dos pares de interfaces virtuales veth y un router experimental configurado con nftables.

Se comprobarán los siguientes mecanismos:

- Enrutamiento IPv4 sin traducción de direcciones.
- SNAT estático.
- Masquerade.
- DNAT con traducción de dirección y puerto.
- Filtrado complementario mediante una cadena forward restrictiva.
- Seguimiento de conexiones establecidas y relacionadas.
- Recuperación de la conectividad después de retirar las reglas.
- Conservación de la infraestructura original.

Para la arquitectura definitiva se establece como propuesta utilizar enrutamiento privado cuando resulte suficiente y aplicar NAT únicamente cuando exista una necesidad técnica justificada.

No se introducirán reglas manuales adicionales sobre las publicaciones gestionadas por Docker sin una evaluación previa de la topología definitiva.

### Herramientas seleccionadas

| Herramienta | Versión o característica | Finalidad |
|---|---|---|
| Ubuntu | 24.04.2 LTS | Entorno experimental |
| Kernel WSL2 | 6.6.87.1 | Capacidades de red y aislamiento |
| nftables | 1.0.9 | Traducción de direcciones y filtrado |
| iproute2 | 6.1.0 | Namespaces, interfaces y rutas |
| Python | 3.12.3 | Servicios HTTP sintéticos |
| curl | 8.5.0 | Pruebas HTTP |
| ping | Disponible en Ubuntu | Pruebas ICMP |
| SHA-256 | sha256sum y Get-FileHash | Verificación de integridad |
| cmp | Herramienta Linux | Comparación binaria |
| PowerShell | Entorno Windows | Diagnóstico y conciliación |
| Docker Desktop | Infraestructura existente | Evaluación no destructiva |
| Git y GitHub | Control de versiones | Trazabilidad e integración |

Se reutilizaron las herramientas instaladas durante SEG-11.

El servicio general nftables permaneció enmascarado e inactivo.

### Topología experimental

Se definieron dos segmentos IPv4 privados:

- Red interna: `10.212.12.0/24`.
- Red externa simulada: `10.212.13.0/24`.

La red externa representa únicamente otro segmento experimental y no una conexión real a Internet.

| Namespace | Interfaz | Dirección IPv4 | Función |
|---|---|---|---|
| seg12-interno | s12-int | 10.212.12.2/24 | Cliente y servidor HTTP interno |
| seg12-router | s12-r-int | 10.212.12.1/24 | Interfaz interna del router |
| seg12-router | s12-r-ext | 10.212.13.1/24 | Interfaz externa del router |
| seg12-externo | s12-ext | 10.212.13.2/24 | Cliente y servidor HTTP externo |

```mermaid
flowchart TB
    subgraph INTERNA["Red interna: 10.212.12.0/24"]
        I["seg12-interno<br/>10.212.12.2<br/>HTTP TCP 18080"]
    end

    R["seg12-router<br/>10.212.12.1 / 10.212.13.1<br/>Reenvío IPv4<br/>nftables: SNAT, DNAT y firewall"]

    subgraph EXTERNA["Red externa simulada: 10.212.13.0/24"]
        E["seg12-externo<br/>10.212.13.2<br/>HTTP TCP 18080"]
    end

    I <-->|"veth: s12-int / s12-r-int"| R
    R <-->|"veth: s12-r-ext / s12-ext"| E
```

Se configuraron rutas específicas entre ambos segmentos.

No se utilizaron rutas predeterminadas IPv4 dentro de los namespaces experimentales.

El reenvío IPv4 se habilitó exclusivamente como parte de la configuración del router experimental, mientras que los extremos permanecieron con reenvío deshabilitado.

No se modificó el valor del reenvío IPv4 del entorno principal.

### Decisión sobre SNAT

Se implementó una traducción estática de dirección de origen para las conexiones TCP desde el nodo interno hacia el servicio HTTP externo.

La traducción se restringió mediante:

- Interfaz de salida.
- Dirección IPv4 de origen.
- Dirección IPv4 de destino.
- Puerto TCP de destino.

| Elemento | Antes de SNAT | Después de SNAT |
|---|---|---|
| Origen | 10.212.12.2 | 10.212.13.1 |
| Destino | 10.212.13.2 | 10.212.13.2 |
| Puerto destino | 18080 | 18080 |

La regla se implementó en la cadena postrouting de la tabla `ip seg12_nat`.

El servidor externo registró inicialmente la dirección original `10.212.12.2`.

Después de aplicar SNAT, registró `10.212.13.1`, comprobando la traducción efectiva de origen.

La respuesta HTTP permaneció disponible y devolvió el contenido sintético esperado.

### Decisión sobre masquerade

Se evaluó masquerade como alternativa al SNAT estático.

Mientras SNAT utiliza una dirección explícitamente configurada, masquerade selecciona la dirección correspondiente a la interfaz de salida.

Ambos mecanismos produjeron la dirección traducida `10.212.13.1` bajo las condiciones del laboratorio.

| Escenario | Dirección observada por el servidor externo | Resultado |
|---|---|---|
| Sin NAT | 10.212.12.2 | HTTP 200 |
| SNAT estático | 10.212.13.1 | HTTP 200 |
| Masquerade | 10.212.13.1 | HTTP 200 |
| Recuperación sin NAT | 10.212.12.2 | HTTP 200 |

No se realizaron cambios dinámicos de dirección de la interfaz durante las pruebas.

Se decidió restaurar SNAT estático para conservar una configuración final determinista.

Masquerade permanece como alternativa documentada para escenarios donde la dirección de salida pueda variar.

### Decisión sobre DNAT

Se implementó una regla de traducción de destino dentro de la cadena prerouting de la tabla `ip seg12_nat`.

El objetivo fue publicar un servicio HTTP sintético interno mediante una dirección y puerto del router experimental.

| Elemento | Antes de DNAT | Después de DNAT |
|---|---|---|
| Origen | 10.212.13.2 | 10.212.13.2 |
| Destino | 10.212.13.1 | 10.212.12.2 |
| Puerto destino | 19080 | 18080 |

Antes de aplicar la traducción, la conexión hacia TCP 19080 del router presentó código 7 de curl.

Después de aplicar DNAT, la misma dirección y puerto devolvieron HTTP 200 con el contenido correspondiente al servidor interno.

Se comprobó que:

- El contenido correspondía al servicio interno.
- El servidor interno registró la dirección original del cliente externo.
- El contador DNAT aumentó.
- La respuesta conservó 90 bytes.
- La comparación binaria del contenido devolvió código 0.
- Los hashes SHA-256 del archivo original y del contenido recibido fueron idénticos.

SHA-256 del contenido interno:

`8325a8053ab0ad4ce7f963bd120a8ef2e49d1e908e7b03f2c01c700d4671180b`

También se comprobó la coexistencia de SNAT y DNAT.

### Decisión sobre filtrado complementario

NAT no constituye por sí mismo un mecanismo suficiente de control de acceso.

La línea base demostró que el nodo externo podía acceder directamente al servicio interno cuando existían rutas válidas y no se aplicaban restricciones de reenvío.

Por este motivo se creó una tabla independiente de filtrado denominada `ip seg12_filtro`.

La cadena forward utilizó una política de denegación por defecto.

Se establecieron las siguientes restricciones:

| Comunicación | Política |
|---|---|
| Conexiones inválidas | Descartar |
| Conexiones establecidas o relacionadas | Permitir |
| Interno hacia externo TCP 18080 | Permitir |
| Externo hacia interno mediante DNAT autorizado | Permitir |
| Acceso directo externo hacia interno | Descartar |
| Otros paquetes reenviados | Descartar |

La expresión `ct status dnat` permitió distinguir las conexiones que habían pasado por la traducción de destino de las conexiones directas.

La política se aplicó exclusivamente dentro del router experimental.

No constituye una configuración completa de firewall para el router ni una política de seguridad definitiva de producción.

### Resultados de las etapas experimentales

| Etapa | Actividad | Resultado |
|---|---|---|
| P01 | Diagnóstico inicial | Satisfactorio |
| P02 | Diseño y justificación de NAT | Satisfactorio |
| P03 | Preparación del laboratorio | Satisfactorio |
| P04 | SNAT estático y masquerade | Satisfactorio |
| P05 | DNAT e integridad de información | Satisfactorio |
| P06 | Pruebas negativas y restricciones | Satisfactorio |
| P07 | Evaluación de topología | Satisfactorio |
| P08 | Recuperación y cierre controlado | Satisfactorio |

**Resultado general:** ocho etapas experimentales ejecutadas y documentadas.

Los resultados satisfactorios corresponden al alcance experimental local y no acreditan por sí mismos un despliegue definitivo.

### Matriz de pruebas

| Prueba | Resultado esperado | Resultado observado |
|---|---|---|
| Comunicación ICMP inicial | Disponible | 12/12 respuestas |
| HTTP interno hacia externo sin NAT | Disponible | HTTP 200 |
| HTTP externo hacia interno sin NAT | Disponible | HTTP 200 |
| Puerto 19080 antes de DNAT | Sin conexión | curl 7 |
| Traducción SNAT | Origen traducido | 10.212.13.1 |
| Traducción masquerade | Origen traducido | 10.212.13.1 |
| Traducción DNAT | Servicio interno disponible | HTTP 200 |
| Integridad del contenido DNAT | Coincidencia | SHA-256 y cmp satisfactorios |
| Acceso directo antes del firewall | Disponible | HTTP 200 |
| Puerto no publicado 19081 | Sin conexión | curl 7 |
| Acceso directo después del firewall | Bloqueado | curl 28 |
| DNAT con firewall activo | Disponible | HTTP 200 |
| SNAT con firewall activo | Disponible | HTTP 200 |
| ICMP hacia router local | Disponible | 3/3 respuestas |
| ICMP entre segmentos con firewall | Bloqueado | 0/3 respuestas |
| Retiro del firewall | Recuperación de acceso directo | HTTP 200 |
| Retiro de NAT | Recuperación de dirección original | 10.212.12.2 |
| Puerto 19080 después de retirar DNAT | Sin conexión | curl 7 |
| Recuperación ICMP entre segmentos | Disponible | 6/6 respuestas |
| Eliminación de recursos experimentales | Satisfactoria | 3/3 namespaces eliminados |
| Comparación nftables principal | Sin diferencias | Código 0 |

La ausencia de conexión hacia un puerto no publicado se distingue de un bloqueo mediante firewall.

El código 7 de curl acredita una conexión no establecida, mientras que el código 28 observado en el acceso directo restringido corresponde a un timeout respaldado por los contadores de descarte.

### Contadores de traducción

Al finalizar P06 se registraron los siguientes valores:

| Regla | Handle | Paquetes | Bytes |
|---|---|---|---|
| SNAT | 3 | 2 | 120 |
| DNAT | 5 | 3 | 180 |
| Total | — | 5 | 300 |

Estos valores corresponden a las reglas vigentes después de restaurar SNAT estático.

No representan la totalidad histórica de las traducciones realizadas durante P04 y P05.

Las cadenas NAT establecen la traducción de conexiones nuevas mediante conntrack, por lo que sus contadores no representan todos los paquetes intercambiados posteriormente.

### Contadores de filtrado

| Regla | Handle | Paquetes | Bytes |
|---|---|---|---|
| Descartar conexiones inválidas | 2 | 0 | 0 |
| Permitir conexiones establecidas o relacionadas | 3 | 22 | 1870 |
| Permitir conexiones nuevas interno hacia externo | 4 | 1 | 60 |
| Permitir conexiones nuevas mediante DNAT | 5 | 1 | 60 |
| Descartar tráfico restante | 6 | 6 | 432 |

Se contabilizaron 24 paquetes aceptados y seis descartados.

El tráfico descartado correspondió a:

- Tres paquetes TCP del intento de acceso directo: 180 bytes.
- Tres solicitudes ICMP entre segmentos: 252 bytes.

Total descartado: seis paquetes y 432 bytes.

Estos resultados corresponden exclusivamente a las pruebas controladas y no representan indicadores de rendimiento o eficacia frente a tráfico de producción.

### Evaluación de la infraestructura existente

Se revisaron siete archivos Compose versionados y las publicaciones de puertos relacionadas con FastAPI, PostgreSQL y MongoDB.

| Servicio | Publicación declarada | Puerto interno |
|---|---|---|
| FastAPI | 127.0.0.1:8001 | 8000 |
| PostgreSQL N0 | 127.0.0.1:5433 | 5432 |
| PostgreSQL N1 | 127.0.0.1:5434 | 5432 |
| PostgreSQL N2 | 127.0.0.1:5435 | 5432 |
| PostgreSQL N3 | 127.0.0.1:5436 | 5432 |
| MongoDB | 127.0.0.1:27018 | 27017 |

Las publicaciones identificadas se encuentran declaradas para localhost.

Durante la inspección se mantuvo activa únicamente la réplica `cafeterias-dat12-n1r`, sin publicación de puertos al host.

Los cinco contenedores con publicaciones configuradas de PostgreSQL y MongoDB se encontraban detenidos.

Se distinguió entre publicaciones declaradas y servicios efectivamente disponibles.

También se observó que la red bridge predeterminada presenta la opción:

`com.docker.network.bridge.enable_ip_masquerade=true`

Esta configuración acredita la habilitación de la opción de masquerade para dicha red.

No se realizó una comprobación experimental de traducción de paquetes dentro de Docker durante SEG-12.

Los comandos Get-NetNat y Get-NetNatStaticMapping no mostraron registros.

Este resultado no demuestra la ausencia total de mecanismos NAT utilizados por Windows, WSL2, Hyper-V o Docker Desktop.

### Decisión sobre la arquitectura de Cafeterías UAA

Se propone utilizar NAT únicamente cuando las condiciones de conectividad, direccionamiento y publicación de servicios lo requieran.

| Comunicación | Decisión propuesta |
|---|---|
| Flutter hacia FastAPI | HTTPS mediante acceso controlado; NAT cuando corresponda |
| Host hacia FastAPI Docker | Reutilizar la publicación gestionada por Docker |
| FastAPI hacia PostgreSQL | Preferir comunicación privada directa |
| PostgreSQL primario hacia réplicas | Preferir enrutamiento privado |
| Backend hacia MongoDB | Preferir comunicación privada directa |
| Host hacia PostgreSQL Docker | Conservar publicaciones locales necesarias |
| Host hacia MongoDB Docker | Conservar publicación local necesaria |
| Administración SSH | Acceso privado o túneles autorizados |
| Salida desde redes privadas | SNAT o masquerade cuando corresponda |
| Publicación de API hacia otra red | Evaluar DNAT, proxy inverso o enrutamiento directo |
| Publicación pública de bases de datos | Evitar publicaciones innecesarias |

Se recomienda que las comunicaciones privadas entre servicios y nodos utilicen enrutamiento directo cuando las redes sean compatibles y existan controles de acceso adecuados.

No se recomienda agregar traducciones manuales redundantes sobre publicaciones Docker existentes.

La selección definitiva de mecanismos deberá realizarse después de confirmar las direcciones, interfaces, servicios y restricciones de la arquitectura integrada.

### Recuperación del laboratorio

Se respaldaron las reglas y contadores antes de retirar las configuraciones experimentales.

El procedimiento se realizó en dos etapas:

1. Eliminar exclusivamente la tabla de filtrado experimental.
2. Eliminar posteriormente la tabla NAT experimental.

Después de retirar el filtro se recuperó el acceso directo al servicio interno y se comprobó que DNAT continuaba funcionando.

Después de retirar NAT:

- Se recuperó la dirección de origen `10.212.12.2`.
- El acceso al puerto 19080 del router dejó de estar disponible.
- Las comunicaciones HTTP directas permanecieron operativas.
- Se recuperaron las seis respuestas ICMP entre segmentos.
- Se detuvieron ambos servidores HTTP.
- Se comprobó la ausencia de procesos experimentales restantes.
- Se eliminaron los tres namespaces.
- Se retiraron las cuatro interfaces virtuales asociadas.

Las configuraciones y registros experimentales se conservaron para documentación.

### Conciliación de infraestructura

| Recurso | Estado inicial | Estado final |
|---|---|---|
| Contenedores Docker | 16 | 16 |
| Contenedores activos | 1 | 1 |
| Redes Docker | 8 | 8 |
| Volúmenes Docker | 40 | 40 |
| Réplica DAT-12 | Healthy | Healthy |
| Namespaces registrados | 0 | 0 |
| Interfaces principales Ubuntu | lo, eth0 | lo, eth0 |
| Reenvío IPv4 Ubuntu | 1 | 1 |
| Reglas nftables principales visibles | Ninguna | Ninguna |
| SSH Service | Active | Active |
| SSH Socket | Active | Active |
| Apache | Active | Active |
| Servicio nftables | Masked e inactive | Masked e inactive |
| Registros visibles Get-NetNat | Ninguno | Ninguno |
| Reenvío IPv4 Windows consultado | Disabled | Disabled |
| PostgreSQL nativo | Running | Running |
| Conectividad PostgreSQL local | Disponible | Disponible |

La comparación del estado inicial y final de las reglas nftables principales devolvió código 0.

No se observaron alteraciones en los recursos originales evaluados.

La conciliación no constituye una auditoría exhaustiva de todos los mecanismos de red del anfitrión.

### Configuraciones reproducibles

Se conservaron siete archivos nftables originales.

| Archivo | Bytes | Finalidad |
|---|---|---|
| seg12_snat.nft | 346 | Configuración inicial SNAT |
| seg12_masquerade.nft | 144 | Sustitución temporal por masquerade |
| seg12_restaurar_snat.nft | 153 | Restauración SNAT estático |
| seg12_dnat.nft | 145 | Incorporación DNAT |
| seg12_forward.nft | 523 | Filtrado complementario |
| seg12_nat_aplicado.nft | 451 | Respaldo de reglas NAT |
| seg12_configuracion_final.nft | 1017 | Respaldo final NAT y firewall |
| Total | 2779 | Siete archivos |

Ubicación:

`docs/seguridad/configuraciones/seg12/`

Los archivos de sustitución de reglas dependen de la existencia de la tabla, cadena y handle correspondientes.

El handle deberá comprobarse antes de reproducir dichos procedimientos.

Los dos respaldos de reglas aplicadas contienen contadores históricos y se conservan como evidencia del estado experimental.

No deben confundirse con configuraciones independientes listas para aplicarse indiscriminadamente sobre un entorno existente.

### Integridad SHA-256

| Archivo | SHA-256 |
|---|---|
| seg12_snat.nft | 0689a07e2c77cab9bb4b0fe975d21f7e6ace741eecf25fc05b4cfb9dbeec0b24 |
| seg12_masquerade.nft | 324bb6a9470c02bb1b16c99d0414697426ff6817aa4f4310fd7ba78a688732d8 |
| seg12_restaurar_snat.nft | 40e421fa25c52fdea14eac7383f9236cfa696382d9559571166907d4a6ea568b |
| seg12_dnat.nft | 57db91b591c813bbf84759489ee3251d3063d270e1d5ead3df54d92a3c7a8e38 |
| seg12_forward.nft | 7825d6d3fcee8e7f0670e89a2651255f34aa13e89234106b8c5e77e2ca585bea |
| seg12_nat_aplicado.nft | 9165a15978a59cc6c63c368ff4cacc6a07d4c27b03a903c7bf03a0a049450ef0 |
| seg12_configuracion_final.nft | dd0f7301e1677bf68b0d6a1ae9e19702b42266542307d73038597ef416a0e052 |

Los hashes de los archivos copiados al repositorio se comprobaron mediante PowerShell y se contrastaron con los valores experimentales.

### Evidencias

Se recibieron 89 capturas originales.

Se seleccionaron 84 evidencias, omitiendo cinco capturas redundantes cuyos resultados quedaron respaldados mediante otras imágenes.

| Clasificación | Evidencias |
|---|---|
| P01 — Diagnóstico inicial | 8 |
| P02 — Diseño y justificación | 2 |
| P03 — Preparación del laboratorio | 12 |
| P04 — SNAT y masquerade | 13 |
| P05 — DNAT | 10 |
| P06 — Pruebas negativas | 13 |
| P07 — Evaluación de topología | 7 |
| P08 — Recuperación y cierre | 17 |
| Inventario e integridad de configuraciones | 2 |
| Total | 84 |

Las imágenes seleccionadas se renombraron mediante identificadores descriptivos, conservando su contenido original.

Se realizó una comparación de integridad durante la organización.

El documento técnico contiene los enlaces relativos a las evidencias correspondientes.

La participante confirmó la existencia y validez de los 84 enlaces en su repositorio local.

Ubicación:

`docs/seguridad/evidencias/issue_164/`

### Consecuencias positivas

- Validación experimental de tres mecanismos NAT.
- Reutilización de las herramientas instaladas durante SEG-11.
- Separación entre enrutamiento, traducción y filtrado.
- Comprobación de traducciones mediante registros de aplicaciones y contadores.
- Identificación de comunicaciones donde NAT no resulta necesario.
- Reducción de modificaciones innecesarias sobre Docker.
- Conservación de los servicios originales evaluados.
- Disponibilidad de configuraciones y procedimientos reproducibles.
- Documentación de criterios para la arquitectura definitiva.
- Preparación de antecedentes para SEG-13.

### Consecuencias y consideraciones técnicas

- NAT modifica la información de direccionamiento observada por los servicios.
- SNAT puede dificultar la identificación directa del cliente original.
- DNAT requiere una política de filtrado complementaria cuando existen rutas directas hacia servicios internos.
- Masquerade resulta conveniente cuando la dirección de salida puede cambiar.
- La utilización innecesaria de NAT aumenta la complejidad de diagnóstico.
- Las reglas dependen de interfaces, direcciones y puertos específicos.
- Las traducciones de conexiones existentes pueden permanecer temporalmente en conntrack después de modificar reglas.
- Los contadores NAT no representan todo el tráfico de una conexión.
- La utilización de NAT no reemplaza HTTPS, autenticación, autorización, firewall ni ACL.

### Limitaciones

- La validación se realizó dentro de una sola computadora.
- Los namespaces no representan nodos físicos independientes.
- Los servicios utilizaron información sintética.
- El alcance de las pruebas fue IPv4.
- No se realizó una evaluación equivalente de traducción IPv6.
- No se simuló un cambio dinámico de IP durante masquerade.
- No se realizó una captura exhaustiva de paquetes.
- No se realizaron pruebas de carga o saturación.
- No se verificaron traducciones de paquetes reales dentro de Docker.
- No se modificaron las configuraciones NAT de Windows, Hyper-V o Docker Desktop.
- No se implementaron traducciones en routers físicos.
- No se realizó una reparación general de la conectividad externa de WSL2.
- La necesidad de NAT en los nodos definitivos permanece pendiente de confirmación.
- No se acredita un despliegue de producción.

### Riesgos residuales

PostgreSQL nativo continúa escuchando en todas las interfaces del equipo Windows.

La disponibilidad local de TCP 5432 no acredita su accesibilidad desde otros equipos.

Las publicaciones Docker observadas deberán reevaluarse cuando los servicios definitivos se encuentren activos.

Los controles de exposición, autenticación, cifrado y autorización deberán verificarse conjuntamente durante la integración.

La propuesta NAT deberá coordinarse con los requisitos de SEG-11 y SEG-13.

### Actividades posteriores

- Confirmar la topología definitiva de Cafeterías UAA.
- Identificar direcciones, interfaces y servicios autorizados.
- Determinar si el enrutamiento privado resulta suficiente.
- Justificar las traducciones adicionales que sean necesarias.
- Evitar publicaciones redundantes de servicios Docker.
- Coordinar la configuración con firewall y ACL.
- Verificar los flujos entre componentes reales.
- Aplicar NAT únicamente cuando corresponda al diseño definitivo.
- Registrar los resultados de integración.

### Uso de inteligencia artificial

ChatGPT se utilizó como herramienta de apoyo para:

- Definir el alcance del issue.
- Diseñar el laboratorio experimental.
- Preparar comandos de diagnóstico e implementación.
- Interpretar resultados de terminal.
- Elaborar matrices de comunicaciones y traducciones.
- Diseñar procedimientos de recuperación.
- Organizar y renombrar evidencias originales.
- Elaborar documentación técnica.
- Preparar la trazabilidad documental.

La participante ejecutó los comandos directamente sobre su infraestructura autorizada, obtuvo las evidencias originales, verificó los resultados y realizó las operaciones de control de versiones.

La IA no sustituyó la ejecución experimental ni la verificación de los resultados.

### Trazabilidad

- **Issue:** #164 — SEG-12.
- **Rama:** `feature/seg12-nat-topologia`.
- **Decisión técnica:** DEC-049.
- **Antecedente principal:** SEG-11 — Issue #160, PR #163, DEC-048.
- **Nota de numeración:** SEG-11 se registró originalmente como DEC-047 y posteriormente fue renumerada como DEC-048 en main.
- **Commit base inicial:** `537d018`.
- **Commit de implementación y documentación:** `5bed577`.
- **Commit de sincronización con main:** `65295c9`.
- **Commit de trazabilidad:** `f173dc3`.
- **Main de referencia al registrar la decisión:** `ff6d211`.
- **Documento técnico:** `docs/seguridad/seg12_nat_topologia.md`.
- **Configuraciones:** `docs/seguridad/configuraciones/seg12/`.
- **Evidencias:** `docs/seguridad/evidencias/issue_164/`.
- **Bitácora IA:** `docs/bitacora_ia.md`.
- **Registro de decisiones:** `docs/registro_decisiones.md`.
- **Pull Request:** [#168](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/168).
- **Commit de vinculación del PR:** `5ed00a4b6ce45b9b60bd940442de76a4363e2f09`.
- **Merge commit:** `061499d3c214f42b0fe1b7333fc0c0809095cb8f`.
- **GitHub Actions:** [Python CI #414 — Success](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47051838965).
- **Integración en main:** Completada.
- **Estado experimental:** Completado.
- **Estado de la rúbrica SEG-12:** Corregir, hasta evaluar la infraestructura definitiva.

### Actualización de integración y cierre experimental — 03/12/2026
Se realizó una revisión complementaria de la implementación experimental de SEG-12, verificando la documentación técnica, las configuraciones nftables, las evidencias, los resultados experimentales y la trazabilidad del PR #168.

| Elemento | Resultado |
|---|---|
| Issue | #164 |
| Decisión técnica | DEC-049 |
| Pull Request | #168 |
| Merge commit | `061499d` |
| GitHub Actions | Python CI #414 — Success |
| Etapas experimentales | 8/8 satisfactorias |
| Mecanismos NAT | 3/3 satisfactorios |
| Solicitudes HTTP satisfactorias | 14 |
| Recuperación ICMP | 6/6 |
| Paquetes aceptados | 24 |
| Bytes aceptados | 1990 |
| Paquetes descartados | 6 |
| Bytes descartados | 432 |
| Configuraciones nftables | 7 |
| Evidencias revisadas visualmente | 84/84 |
| Secretos de acceso visibles identificados | 0 |
| Referencias de evidencias coincidentes | 84/84 |
| Integración en main | Completada |
| PR de cierre documental | #189 |

Se corroboró la coherencia de los registros finales de los servidores HTTP, los contadores nftables y los resultados documentados.
La revisión visual de las 84 evidencias no identificó contraseñas, tokens, llaves privadas ni credenciales de bases de datos visibles. Se conservaron las capturas originales por su valor como evidencia académica.
La revisión corresponde al contenido visual de las capturas y no constituye una auditoría exhaustiva de secretos de todo el repositorio.
No se repitieron las pruebas experimentales ni se modificaron las configuraciones nftables o las evidencias originales.
La duplicidad histórica del identificador DEC-049 con SEG-29 fue regularizada mediante DEC-051, conservando DEC-049 como la decisión correspondiente a SEG-12.
La decisión técnica permanece vigente como fundamento experimental para determinar la necesidad de NAT en Cafeterías UAA.
Los pendientes relacionados con la topología definitiva, las publicaciones Docker, el enrutamiento privado, el firewall y las ACL deberán conservarse durante la integración final de infraestructura y Seguridad.

**Estado experimental:** Completado.
**Evaluación definitiva:** Pendiente de integración.
**Estado de la rúbrica SEG-12:** Corregir.

### Conclusión

Se implementaron y verificaron satisfactoriamente los mecanismos SNAT estático, masquerade y DNAT dentro de un laboratorio IPv4 aislado mediante nftables.

La incorporación de una política complementaria de firewall permitió demostrar que la traducción de direcciones no sustituye los controles de acceso.

Se comprobó la integridad de la información transmitida, la recuperación de la conectividad original y la conservación de los servicios y recursos previamente existentes.

Las ocho etapas experimentales se documentaron mediante 84 evidencias y siete configuraciones nftables originales.

Para Cafeterías UAA se establece como propuesta utilizar enrutamiento privado cuando resulte suficiente, reutilizar los mecanismos de publicación proporcionados por Docker y aplicar NAT únicamente cuando la topología definitiva lo justifique.

La decisión queda validada dentro del alcance experimental local, sin acreditar todavía su aplicación en la infraestructura definitiva.

## DEC-050 — Listas de control de acceso entre servicios y nodos mediante nftables

**Fecha:** 03/12/2026.

**Responsable:** Vanessa Carolina Torres Rojas.

**Materia:** Seguridad en Sistemas de Cómputo I.

**Rúbrica:** SEG-13 — Definir ACL entre servicios/nodos.

**Issue:** #169.

**Estado:** Implementada, verificada experimentalmente e integrada satisfactoriamente en main mediante el PR #172. Pendiente de revisión independiente y aplicación en la infraestructura definitiva.

### Contexto

El proyecto Cafeterías UAA contempla comunicaciones entre clientes Flutter, servicios FastAPI, bases de datos PostgreSQL y MongoDB, nodos de replicación y servicios administrativos.

Las actividades SEG-11 y SEG-12 permitieron comprobar mecanismos de firewall restrictivo y traducción de direcciones mediante nftables en entornos aislados.

Sin embargo, era necesario definir restricciones específicas de comunicación entre componentes, aplicando el principio de mínimo privilegio y verificando experimentalmente los flujos permitidos y denegados.

### Alternativas consideradas

| Alternativa | Consideración |
|---|---|
| Firewall principal de Windows | Puede controlar conexiones del anfitrión, pero modificarlo directamente podría afectar los servicios existentes. |
| Redes y publicaciones Docker | Permiten segmentación y restricciones de exposición, pero no sustituyen por sí solas una política explícita de ACL. |
| nftables en namespaces aislados | Permite comprobar reglas específicas de origen, destino, interfaz y puerto sin alterar la infraestructura principal. |
| Controles de autenticación de aplicaciones y bases de datos | Complementan las ACL de red, pero operan en niveles diferentes. |

### Decisión

Se decidió implementar y verificar una política experimental de ACL mediante nftables dentro de un namespace de red independiente, utilizando una política de denegación predeterminada y permisos explícitos para los flujos autorizados.

El laboratorio representa cinco componentes del proyecto mediante seis namespaces, incluyendo un router experimental.

Las reglas consideran:

- Interfaz de entrada y salida.
- Dirección IPv4 de origen y destino.
- Protocolo y puerto TCP.
- Estado de las conexiones.
- Contadores de paquetes y bytes.
- Denegación predeterminada de comunicaciones no autorizadas.
- Registro limitado de descartes restantes.

No se modificaron las reglas nftables del anfitrión ni las configuraciones Docker existentes.

### Matriz experimental de comunicaciones

| ID | Origen | Destino | Puerto TCP | Política |
|---|---|---|---:|---|
| ACL-01 | Cliente | API | 443 | Permitir |
| ACL-02 | API | PostgreSQL | 5432 | Permitir |
| ACL-03 | API | MongoDB | 27017 | Permitir |
| ACL-04 | Administrador | API | 22 | Permitir |
| ACL-05 | Administrador | PostgreSQL | 22 | Permitir |
| ACL-06 | Administrador | MongoDB | 22 | Permitir |
| ACL-07 | Cliente | PostgreSQL | 5432 | Denegar |
| ACL-08 | Cliente | MongoDB | 27017 | Denegar |
| ACL-09 | Cliente | API | 22 | Denegar |
| ACL-10 | API | PostgreSQL | 22 | Denegar |
| ACL-11 | PostgreSQL | MongoDB | 27017 | Denegar |
| ACL-12 | MongoDB | PostgreSQL | 5432 | Denegar |
| ACL-13 | Cliente | API | 8080 | Denegar |

Los flujos nuevos restantes se deniegan por defecto. Se permite el tráfico establecido y relacionado conforme al seguimiento de conexiones.

### Resultados experimentales

| Indicador | Resultado |
|---|---:|
| Namespaces experimentales | 6 |
| Pares veth | 5 |
| Interfaces virtuales | 10 |
| Segmentos IPv4 | 5 |
| Servicios HTTP sintéticos | 7 |
| Respuestas ICMP iniciales | 22/22 |
| Conexiones TCP de línea base | 7/7 |
| Pruebas positivas ACL | 6/6 |
| Pruebas negativas ACL | 7/7 |
| Pruebas principales satisfactorias | 13/13 |
| Transferencias HTTP | 3/3 |
| Paquetes aceptados | 78 |
| Bytes aceptados | 5103 |
| Paquetes descartados | 14 |
| Bytes descartados | 840 |
| Conexiones recuperadas | 7/7 |
| Namespaces eliminados | 6/6 |
| Incidencias resueltas | 1/1 |
| Configuraciones nftables | 2 |
| Capturas originales | 61 |
| Evidencias seleccionadas | 60 |
| Enlaces válidos | 60/60 |

Las pruebas confirmaron la correspondencia entre las reglas de filtrado, los resultados de conectividad y los contadores experimentales.

### Incidencias

**INC-01 — Incompatibilidad de saltos de línea CRLF.**

La aplicación inicial de las reglas nftables produjo errores de sintaxis y código de salida 1.

Se identificaron terminadores de línea CRLF mediante los comandos `file` y `cat -A`.

El archivo fue convertido a formato LF mediante `sed`. Posteriormente se obtuvieron códigos de validación y aplicación iguales a 0.

No fue necesario modificar la lógica de las ACL.

Se recomienda utilizar terminadores LF en los archivos `.nft` destinados a Linux.

### Evaluación de la arquitectura del proyecto

Se revisaron siete archivos Docker Compose y seis publicaciones declaradas:

| Servicio | Publicación declarada |
|---|---|
| FastAPI | 127.0.0.1:8001 hacia 8000 |
| MongoDB | 127.0.0.1:27018 hacia 27017 |
| PostgreSQL N0 | 127.0.0.1:5433 hacia 5432 |
| PostgreSQL N1 | 127.0.0.1:5434 hacia 5432 |
| PostgreSQL N2 | 127.0.0.1:5435 hacia 5432 |
| PostgreSQL N3 | 127.0.0.1:5436 hacia 5432 |

Las publicaciones declaradas se encuentran restringidas a localhost.

Se identificó que PostgreSQL nativo escucha en todas las interfaces IPv4 e IPv6 del anfitrión Windows. Esta condición requiere evaluación complementaria de accesibilidad y no demuestra por sí misma exposición externa.

Se propone que Flutter acceda exclusivamente a la API, que los servicios de datos permanezcan restringidos a los componentes autorizados y que la administración se realice mediante canales protegidos.

Las comunicaciones de replicación PostgreSQL deberán autorizarse expresamente según el origen, destino y puerto requeridos por la configuración definitiva.

### Conservación de infraestructura

| Recurso | Inicial | Final |
|---|---:|---:|
| Contenedores Docker | 16 | 16 |
| Contenedores activos | 1 | 1 |
| Redes Docker | 8 | 8 |
| Volúmenes Docker | 40 | 40 |
| Namespaces registrados | 0 | 0 |
| Interfaces principales Ubuntu | 2 | 2 |
| Reenvío IPv4 del anfitrión | 1 | 1 |
| Reglas nftables principales visibles | Ninguna | Ninguna |
| Réplica DAT-12 | Healthy | Healthy |
| SSH | Active | Active |
| Apache | Active | Active |
| Servicio nftables | Inactive | Inactive |

Los recursos originales evaluados conservaron su estado operativo observado.

La conciliación no constituye una comprobación exhaustiva de todos los estados internos ni de la integridad de los datos almacenados.

### Consecuencias y beneficios

- Aplicación experimental del principio de mínimo privilegio.
- Separación de comunicaciones de aplicación, datos y administración.
- Restricción de accesos directos no autorizados.
- Verificación de permisos y bloqueos mediante pruebas reproducibles.
- Obtención de contadores de aceptación y descarte.
- Conservación de la infraestructura existente.
- Disponibilidad de una configuración reutilizable para actividades posteriores de seguridad.

### Limitaciones y riesgos pendientes

- Los servicios utilizados fueron simulaciones HTTP sobre puertos TCP representativos.
- No se verificaron los protocolos reales HTTPS, PostgreSQL, MongoDB ni SSH mediante estas ACL.
- No se comprobó la replicación PostgreSQL real bajo la política experimental.
- Las ACL controlan principalmente el tráfico reenviado por el router experimental.
- No se realizó una auditoría integral de tráfico IPv6.
- No se verificaron todos los mecanismos de registro del kernel.
- No se acredita aislamiento absoluto entre componentes.
- No se aplicaron las reglas sobre la infraestructura definitiva.
- No se acredita seguridad de producción.
- La revisión independiente por otra integrante permanece pendiente.

### Archivos asociados

- Documento técnico: `docs/seguridad/seg13_acl_servicios_nodos.md`.
- Configuración reproducible: `docs/seguridad/configuraciones/seg13/seg13_acl.nft`.
- Respaldo experimental: `docs/seguridad/configuraciones/seg13/seg13_acl_aplicada.nft`.
- Evidencias: `docs/seguridad/evidencias/issue_169/`.
- Bitácora IA: `docs/bitacora_ia.md`.

### Trazabilidad

- **Issue:** #169.
- **Rúbrica:** SEG-13.
- **Decisión técnica:** DEC-050.
- **Rama:** `feature/seg13-acl-servicios-nodos`.
- **Commit de implementación:** `04abcd2`.
- **Pull Request:** #172 — Pendiente de integración.
- **Commit de integración:** Pendiente.

### Antecedentes

- SEG-11 — Issue #160, PR #163 y DEC-048.
- SEG-12 — Issue #164, PR #168 y DEC-049.
- SEG-08 — Issue #20.
- SEG-09 — Issue #24.
- SEG-10 — Issue #33.
- SEG-26 — Issue #139.
- SEG-30 — Issue #55.
- DAT-11 — Issue #44.
- DAT-12 — Issue #51.

### Actualización de integración y cierre experimental — 03/12/2026

Se verificó la incorporación de los cambios correspondientes a SEG-13 en la rama main mediante el PR #172.

| Elemento | Referencia |
|---|---|
| Issue | #169 |
| Rúbrica | SEG-13 |
| Rama | `feature/seg13-acl-servicios-nodos` |
| Commit de implementación | `04abcd2f05d3f2f980aa066b068c48eeed6e316f` |
| Commit de vinculación del PR | `2241eea18af42e9e5b402a3f8a2e1eefb3ded576` |
| Pull Request | #172 |
| Merge commit | `62f8bfcc8efc1d23b99454d3db715ef75a168e72` |
| GitHub Actions | Python CI #422 |
| Resultado de CI | Success |
| Evidencias relacionadas | 60 PNG |
| Pruebas principales | 13/13 satisfactorias |
| Integración en main | Completada |
| Revisión independiente | Pendiente |
| PR de cierre documental | #187 |

Ejecución de CI: [47060767853](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47060767853).

Se comprobó la existencia en main del documento técnico, las dos configuraciones nftables y los registros de trazabilidad. Los resultados documentados coinciden con los contadores de la configuración aplicada.

La decisión técnica DEC-050 se mantiene vigente como fundamento experimental para la aplicación de ACL en Cafeterías UAA.

No se requiere repetir el laboratorio experimental. Los esfuerzos posteriores deberán concentrarse en adaptar las reglas a la arquitectura definitiva y comprobar los flujos efectivos entre los componentes del sistema.

**Estado del alcance experimental:** Completado.

**Estado de la integración definitiva:** Pendiente.

**Estado de la rúbrica SEG-13:** Corregir.

### Conclusión

Se adopta una política de ACL basada en permisos explícitos y denegación predeterminada, validada experimentalmente mediante nftables en espacios de nombres de red aislados.

Las 13 pruebas principales fueron satisfactorias y se comprobó la recuperación de las siete conexiones previamente bloqueadas al retirar las reglas.

La implementación satisface el requisito técnico de SEG-13 dentro del alcance experimental documentado. La aplicación en la infraestructura definitiva y la revisión independiente deberán completarse posteriormente.

## DEC-051 — Validación de resistencia a inyección SQL y NoSQL

**Fecha de validación:** 02/12/2026.

**Fecha de regularización documental:** 03/12/2026.

**Responsable:** Valeria Bernal Salcedo.

**Estado:** Implementado, validado e integrado.

### Contexto y decisión

SEG-29 requiere comprobar la resistencia a inyecciones SQL y NoSQL mediante pruebas negativas reproducibles.

Se decidió conservar las consultas parametrizadas mediante Psycopg y los esquemas Pydantic existentes, ampliando su validación mediante pruebas automatizadas y comprobaciones reales con PostgreSQL y MongoDB.

Se utilizaron datos sintéticos e infraestructura local autorizada. El laboratorio MongoDB se desplegó mediante Docker Compose con red y volumen independientes.

### Resultados

- 19 pruebas automatizadas nuevas.
- 632 pruebas totales aprobadas.
- Cobertura general del 94.00 %.
- Diez comprobaciones reales FastAPI/PostgreSQL aprobadas.
- Once productos conservados y huellas SHA-256 coincidentes.
- Cinco pruebas negativas MongoDB aprobadas.
- Documento legítimo de control conservado.
- Sin modificaciones de los módulos de producción.

### Limitaciones

Las pruebas corresponden a escenarios seleccionados e infraestructura local. No acreditan resistencia absoluta frente a inyecciones ni atomicidad de todas las escrituras MongoDB.

### Trazabilidad

- Issue #166.
- Rama `test/seg29-inyeccion-sql-nosql`.
- Documento `docs/seguridad/seg29_inyeccion_sql_nosql.md`.
- Evidencias `docs/seguridad/evidencias/issue_166/`.

Se regulariza el identificador de esta decisión para evitar duplicidad con DEC-049, correspondiente a SEG-12 y NAT. Se conserva íntegramente la documentación técnica original de SEG-29.

## DEC-052 — Endurecimiento Linux y detección de intrusiones mediante Suricata

**Fecha:** 03/12/2026.

**Responsable:** Valeria Bernal Salcedo.

**Área:** Seguridad en Sistemas de Cómputo.

**Estado:** Validado localmente; pendiente de integración.

### Contexto

SEG-23 solicita aplicar medidas de endurecimiento sobre servidores Linux. SEG-24 requiere instalar y configurar un IDS y acreditar alertas de prueba.

El proyecto dispone de Ubuntu WSL2, antecedentes de SSH y firewall, y una imagen Docker de FastAPI ejecutada mediante un usuario no privilegiado.

### Alternativas consideradas

1. Modificar directamente los servidores y contenedores existentes.
2. Desplegar un laboratorio independiente mediante Docker y reutilizar los controles Linux existentes.
3. Limitar la actividad a una revisión estática de configuraciones.

### Decisión adoptada

Se seleccionó la segunda alternativa.

Se revisó y actualizó Ubuntu WSL2, se incorporó una configuración complementaria de OpenSSH y se mantuvieron inactivos su servicio y socket.

Se construyó una imagen complementaria de FastAPI con actualización de paquetes y se aplicaron restricciones de privilegios, capacidades, escritura, procesos, memoria y exposición de puertos.

Para SEG-24 se seleccionó Suricata 7.0.3, desplegado en un contenedor independiente junto al servidor FastAPI DEMO.

Se configuraron dos firmas sintéticas y se realizaron pruebas mediante capturas PCAP y detección en vivo.

### Validación

- Configuración SSH con sintaxis válida.
- Servicio y socket SSH inactivos y deshabilitados.
- Usuario FastAPI 10001:10001.
- Sistema de archivos raíz de solo lectura.
- CapEff igual a cero.
- NoNewPrivs igual a uno.
- Límite de 128 procesos y 512 MiB de memoria.
- Sin puertos publicados en el laboratorio.
- Escritura en /app rechazada.
- Escritura en /tmp permitida.
- HTTP 200 en /health.
- Dos reglas Suricata cargadas correctamente.
- 36 paquetes procesados offline.
- Dos alertas offline y dos alertas en vivo.
- Ruff satisfactorio.
- 632 pruebas aprobadas y cobertura general del 94.00 %.

### Consecuencias y limitaciones

Se obtienen controles reproducibles y evidencias reales sin modificar los módulos de producción ni intervenir sobre los contenedores originales.

El laboratorio no representa un despliegue institucional definitivo. No se acredita una nueva autenticación SSH funcional ni monitoreo IDS de toda la red. Las reglas son sintéticas y la detección no constituye prevención automática.

### Trazabilidad

- Issue #171.
- Rúbrica SEG-23 y SEG-24.
- Rama `feature/seg23-seg24-hardening-ids`.
- `docs/seguridad/seg23_hardening_linux.md`.
- `docs/seguridad/seg24_ids_suricata.md`.
- `docs/seguridad/configuraciones/seg23/`.
- `docs/seguridad/configuraciones/seg24/`.
- `docs/seguridad/evidencias/issue_171/`.
- Commit y PR pendientes.

## DEC-053 — Análisis, corrección y revalidación de vulnerabilidades

**Fecha:** 03/12/2026.

**Responsable:** Valeria Bernal Salcedo.

**Área:** Seguridad en Sistemas de Cómputo y Programación en Python.

**Estado:** Implementado y validado localmente; pendiente de integración.

### Contexto

SEG-27 solicita ejecutar un análisis de vulnerabilidades mediante OWASP ZAP u otra herramienta adecuada.

SEG-28 requiere corregir los hallazgos aplicables y realizar una nueva evaluación, conservando evidencias y una comparación antes/después.

El sistema dispone de un laboratorio Docker endurecido mediante SEG-23, controles de autenticación, autorización, auditoría, criptografía y validación de entradas.

Durante el análisis inicial se identificaron cuatro hallazgos Bandit en el backend y diez categorías de alertas entre los análisis ZAP API y Swagger.

### Alternativas consideradas

1. Limitar la evaluación a Bandit y pip-audit.
2. Ejecutar análisis directamente sobre los servicios originales.
3. Deshabilitar Swagger para eliminar sus alertas.
4. Evaluar un laboratorio independiente, corregir los hallazgos aplicables y conservar Swagger con controles adicionales.
5. Modificar indiscriminadamente todos los patrones señalados por las herramientas.

### Decisión adoptada

Se seleccionó la cuarta alternativa.

Se reutilizó la infraestructura Docker interna de SEG-23 y SEG-24 con datos DEMO y sin conexiones a bases de datos reales.

Se ejecutaron Bandit, pip-audit, ZAP API Scan en modo seguro y ZAP Baseline Scan.

Se conservaron los reportes iniciales y se aplicaron las siguientes correcciones:

- Sustitución de tres aserciones por comprobaciones explícitas.
- Excepción específica PersistenciaNoConfigurada.
- Respuesta controlada HTTP 503 para conexiones requeridas no configuradas.
- Conservación del tratamiento genérico HTTP 500.
- Incorporación de X-Content-Type-Options: nosniff.
- Incorporación de X-Frame-Options: DENY.
- Control de almacenamiento en caché para respuestas específicas.
- Recursos Swagger locales mediante swagger-ui-dist 5.36.0.
- Política CSP con nonce generado por respuesta.
- Conservación de avisos de licencia.
- Inclusión de recursos estáticos en la instalación Python.
- Dieciocho pruebas automatizadas complementarias.

Se reconstruyó la imagen FastAPI y se repitieron los análisis con el mismo digest de ZAP.

### Justificación

El laboratorio independiente evita afectar las bases de datos, servicios originales y actividades de otras integrantes.

Las comprobaciones explícitas mejoran la robustez de la configuración.

Los encabezados HTTP y CSP fortalecen las respuestas evaluadas.

Los recursos Swagger locales reducen la dependencia de servicios externos y permiten mantener la documentación disponible durante las demostraciones.

La evaluación contextual de hallazgos evita modificaciones innecesarias y permite conservar riesgos residuales debidamente documentados.

### Validación

- Línea base de 632 pruebas automatizadas.
- Seis pruebas nuevas de configuración segura.
- Doce pruebas nuevas de respuestas seguras.
- 650 pruebas totales aprobadas.
- Cobertura inicial del 94.00 %.
- Cobertura final del 94.12 %.
- Ruff satisfactorio.
- Bandit backend: cuatro hallazgos iniciales y uno final.
- Eliminación de tres hallazgos B101.
- Conservación justificada de B311.
- Dos hallazgos bajos B404 y B603 en el script criptográfico.
- Ningún hallazgo medio o alto de Bandit.
- pip-audit sin vulnerabilidades conocidas en dependencias auditables.
- ZAP API: cuatro categorías iniciales y dos posteriores.
- ZAP Swagger: seis categorías iniciales y tres posteriores.
- Siete filas de alertas iniciales no observadas nuevamente.
- Dos categorías nuevas de alertas residuales.
- Sustitución de seis respuestas HTTP 500 por HTTP 503 controlado.
- Disponibilidad HTTP 200 de FastAPI, Swagger y JavaScript local.
- Conservación de las restricciones de hardening.
- Sin diferencias observadas en las listas de dependencias Python de las imágenes comparadas.

### Consecuencias positivas

- Se obtiene una evaluación reproducible de vulnerabilidades.
- Se corrigen hallazgos verificables sin ocultar advertencias.
- Se mejora el tratamiento de configuraciones incompletas.
- Se fortalecen las respuestas HTTP.
- Se conserva Swagger para desarrollo y defensa.
- Se incorporan pruebas de regresión.
- Se obtienen reportes antes/después.
- Se mantiene la arquitectura principal del sistema.

### Limitaciones y riesgos residuales

- El análisis ZAP es pasivo y no constituye una evaluación exhaustiva.
- No se evaluaron integralmente todas las operaciones autenticadas.
- Las pruebas reales se limitaron al laboratorio DEMO.
- Persisten seis respuestas HTTP 503 por servicios no configurados.
- Swagger conserva style-src unsafe-inline.
- Se mantiene como hallazgo residual la detección de marcas temporales en JavaScript.
- ReDoc no formó parte de la corrección específica.
- Los recursos Swagger deberán actualizarse periódicamente.
- Se conservan tres hallazgos bajos de Bandit contextualizados.
- pip-audit no cubre todos los paquetes del sistema operativo ni bibliotecas JavaScript.
- No se acredita ausencia absoluta de vulnerabilidades.
- La integración final con Flutter, PostgreSQL y el despliegue HTTPS requiere verificaciones adicionales.

### Trazabilidad

### Trazabilidad

- **Issue:** #173.
- **Rúbrica:** SEG-25.
- **Decisión técnica:** DEC-054.
- **Rama:** `feature/seg25-captura-trafico`.
- **Commit de implementación:** `dfa815a`.
- **Pull Request:** #182.
- **Commit de integración:** Pendiente.
**Documentación:**
- `docs/seguridad/seg27_analisis_vulnerabilidades.md`.
- `docs/seguridad/seg28_correccion_vulnerabilidades.md`.
**Evidencias:** `docs/seguridad/evidencias/issue_175/`.
**Bitácora IA:** `docs/bitacora_ia.md`.


## DEC-054 — Captura y análisis de tráfico mediante tcpdump en un laboratorio de red aislado

**Fecha:** 03/12/2026.
**Responsable:** Vanessa Carolina Torres Rojas.
**Materia:** Seguridad en Sistemas de Cómputo I.
**Rúbrica:** SEG-25 — Captura y análisis de tráfico de red.
**Issue:** #173.
**Estado:** Implementada y validada experimentalmente. Pendiente de integración en main y revisión independiente.

### Contexto

El proyecto Cafeterías UAA contempla comunicaciones entre clientes Flutter, servicios FastAPI, bases de datos PostgreSQL y MongoDB, así como mecanismos de administración, autenticación y protección de red.
Las actividades SEG-08, SEG-11, SEG-12 y SEG-13 permitieron comprobar mecanismos de comunicación cifrada, firewall, traducción de direcciones y listas de control de acceso.
Era necesario complementar dichas actividades mediante un procedimiento de captura y análisis de paquetes que permitiera observar el comportamiento de las comunicaciones, identificar protocolos y verificar diferencias entre flujos cifrados, no cifrados, autorizados y bloqueados.

### Alternativas consideradas

| Alternativa | Consideración |
|---|---|
| Wireshark en Windows | Facilita el análisis gráfico, pero requiere seleccionar cuidadosamente las interfaces para evitar capturar comunicaciones ajenas al laboratorio. |
| tcpdump en la interfaz principal de Ubuntu | Permite realizar capturas mediante terminal, pero podría incorporar tráfico no relacionado con las pruebas. |
| tcpdump dentro de namespaces aislados | Permite capturar tráfico controlado en interfaces específicas, aplicar filtros y generar archivos PCAP reproducibles. |
| Contadores nftables | Permiten identificar aceptación y descarte de paquetes, pero no sustituyen la observación y análisis de los paquetes capturados. |
| Registros de aplicaciones | Proporcionan información complementaria sobre eventos, pero no representan directamente los paquetes transmitidos por la red. |

### Decisión

Se decidió utilizar tcpdump dentro de un laboratorio de red aislado mediante namespaces, interfaces virtuales y un router experimental.
La captura se restringió a interfaces específicas y flujos IPv4 propios, utilizando contenido sintético y sin realizar capturas indiscriminadas sobre las interfaces principales de Windows o Ubuntu.
Se adoptaron los siguientes mecanismos:

- Captura de paquetes ICMP y TCP.
- Filtros BPF por dirección IP, puerto y protocolo.
- Análisis del establecimiento y cierre de conexiones TCP.
- Comparación de comunicaciones HTTP y HTTPS.
- Negociación TLS 1.3 con certificado experimental.
- Capturas simultáneas antes y después del filtrado mediante nftables.
- Correlación de paquetes observados con contadores de aceptación y descarte.
- Almacenamiento de capturas en formato PCAP.
- Verificación de integridad mediante SHA-256.
- Revisión del alcance de las direcciones capturadas.
- Recuperación y conservación de la infraestructura original.

### Entorno experimental

| Herramienta | Versión |
|---|---|
| Ubuntu WSL2 | Ubuntu 24.04.2 LTS |
| tcpdump | 4.99.4 |
| libpcap | 1.10.4 |
| OpenSSL | 3.0.13 |
| Python | 3.12.3 |
| curl | 8.5.0 |

### Topología experimental

| Componente | Namespace | Dirección IPv4 |
|---|---|---|
| Cliente | seg25-cliente | 10.225.1.2 |
| API | seg25-api | 10.225.2.2 |
| PostgreSQL sintético | seg25-pg | 10.225.3.2 |
| MongoDB sintético | seg25-mongo | 10.225.4.2 |
| Router | seg25-router | 10.225.1.1 a 10.225.4.1 |

El laboratorio estuvo compuesto por cinco namespaces, cuatro pares veth, ocho interfaces virtuales y cuatro segmentos IPv4.
El router experimental no contó con una ruta predeterminada hacia Internet.
Los servicios de PostgreSQL y MongoDB fueron representados mediante servidores HTTP sintéticos sobre los puertos TCP 5432 y 27017, respectivamente.

### Instalación de herramientas

Debido a problemas de conectividad externa de Ubuntu WSL2, se reutilizó el procedimiento de instalación alternativa empleado durante SEG-11.
Se descargaron cinco paquetes oficiales desde Windows:

- libnl-3-200.
- libnl-route-3-200.
- libibverbs1.
- libpcap0.8t64.
- tcpdump.

Se verificaron los hashes SHA-256 proporcionados por APT, se transfirieron los paquetes a Ubuntu y se realizó la instalación mediante dpkg.
La instalación no requirió modificar la configuración de red de WSL2 ni desinstalar herramientas utilizadas en actividades anteriores.

### Comparación HTTP y HTTPS

Se utilizó el mismo contenido sintético de 26 bytes para ambas comunicaciones:

`SEG25-DATO-SINTETICO-2026`

| Característica | Resultado |
|---|---|
| HTTP | Puerto TCP 80 |
| HTTPS | Puerto TCP 443 |
| Versión TLS negociada | TLS 1.3 |
| Suite criptográfica | TLS_AES_256_GCM_SHA384 |
| Intercambio de claves | X25519 |
| Firma negociada | RSASSA-PSS |
| Certificado experimental | RSA de 3072 bits |
| Identidad SAN | 10.225.2.2 |
| Validación del certificado | Correcta mediante --cacert |
| Respuestas HTTP | Código 200 |
| Integridad del contenido | 3/3 hashes SHA-256 coincidentes |

El hash SHA-256 del contenido original y de las respuestas HTTP y HTTPS fue:
`ab00cef5128e1cd3cd6ddc0d82a1fe01f5d3b14278a326eea73e0dccd4a9b3f1`

El contenido sintético se encontró en el archivo PCAP HTTP en la posición 954.
La búsqueda del mismo contenido en el archivo PCAP HTTPS no devolvió coincidencias.
La comparación se respaldó mediante la negociación TLS 1.3 y la validación del certificado experimental, sin desactivar la verificación del certificado.

Las claves privadas TLS permanecieron fuera del repositorio.

### Matriz de pruebas principales

| ID | Prueba | Resultado | Estado |
|---|---|---|---|
| CAP-01 | Captura ICMP | 8 paquetes | PASS |
| CAP-02 | Establecimiento y cierre TCP | 7 paquetes | PASS |
| CAP-03 | HTTP sin cifrado | Contenido sintético visible | PASS |
| CAP-04 | HTTPS con TLS 1.3 | Contenido sintético no encontrado en PCAP | PASS |
| CAP-05 | PostgreSQL sintético | 12 paquetes TCP | PASS |
| CAP-06 | MongoDB sintético | 12 paquetes TCP | PASS |
| CAP-07 | Filtrado por dirección IP | Resultados esperados | PASS |
| CAP-08 | Filtrado por protocolo y puerto | Resultados esperados | PASS |
| CAP-09 | Comunicación autorizada mediante ACL | 14 paquetes en entrada y 14 en salida | PASS |
| CAP-10 | Comunicación bloqueada mediante ACL | 3 paquetes en entrada y 0 en salida | PASS |
| CAP-11 | Lectura de archivos PCAP | 10/10 archivos legibles | PASS |
| CAP-12 | Integridad de capturas | 10/10 hashes verificados | PASS |
| CAP-13 | Recuperación | Conectividad experimental recuperada | PASS |
| CAP-14 | Conservación | Recursos originales evaluados conservados | PASS |

### Verificación de filtros

| ID | Filtro aplicado | Esperado | Obtenido |
|---|---|---:|---:|
| FIL-01 | ICMP | 8 | 8 |
| FIL-02 | IP de origen del cliente | 4 | 4 |
| FIL-03 | IP de origen de la API | 4 | 4 |
| FIL-04 | TCP en captura ICMP | 0 | 0 |
| FIL-05 | TCP puerto 80 | 7 | 7 |
| FIL-06 | Puerto 80 en HTTP | 12 | 12 |
| FIL-07 | Puerto 443 en HTTP | 0 | 0 |
| FIL-08 | Puerto 443 en HTTPS | 14 | 14 |
| FIL-09 | Puerto 80 en HTTPS | 0 | 0 |
| FIL-10 | TCP puerto 5432 | 12 | 12 |
| FIL-11 | TCP puerto 27017 | 12 | 12 |
| FIL-12 | Puerto 5432 en MongoDB | 0 | 0 |

**Resultado:** 12/12 verificaciones satisfactorias.

### Análisis de banderas TCP

La captura del establecimiento y cierre de una conexión TCP permitió identificar:

| Bandera | Cantidad |
|---|---:|
| SYN sin ACK | 1 |
| SYN-ACK | 1 |
| ACK sin otras banderas | 3 |
| FIN-ACK | 2 |
| RST | 0 |
| Total | 7 |

Se comprobó el establecimiento de conexión mediante three-way handshake y su cierre ordenado.

### Correlación con controles de seguridad

Se reutilizaron los principios de mínimo privilegio y denegación predeterminada establecidos en SEG-13.
Las ACL experimentales permitieron comunicaciones desde el cliente hacia la API y desde la API hacia los servicios de datos.
Se restringieron las conexiones directas desde el cliente hacia los servicios de datos.

#### CAP-09 — Comunicación autorizada

| Indicador | Resultado |
|---|---:|
| Paquetes observados en interfaz del cliente | 14 |
| Paquetes observados en interfaz de la API | 14 |
| Paquetes aceptados por nftables | 14 |
| Bytes aceptados | 3974 |
| Código de conexión | 0 |

#### CAP-10 — Comunicación bloqueada

| Indicador | Resultado |
|---|---:|
| Paquetes SYN observados en entrada | 3 |
| Paquetes observados en salida | 0 |
| Paquetes descartados por nftables | 3 |
| Bytes descartados | 180 |
| Código de conexión | 1 |

La ausencia de paquetes en la interfaz de salida se correlacionó con los contadores de nftables y el fallo de conexión.
El archivo PCAP de salida bloqueada contiene únicamente la cabecera del formato, con un tamaño de 24 bytes.
Las comunicaciones autorizadas HTTP, HTTPS, API hacia PostgreSQL sintético y API hacia MongoDB sintético permanecieron operativas.
La regla de bloqueo hacia MongoDB quedó definida, pero no se ejecutó una prueba negativa específica contra dicho servicio durante SEG-25.

### Inventario de capturas PCAP

| Archivo | Registros | Tamaño en bytes |
|---|---:|---:|
| cap01_icmp.pcap | 8 | 936 |
| cap02_tcp.pcap | 7 | 614 |
| cap03_http.pcap | 12 | 1308 |
| cap04_https.pcap | 14 | 4144 |
| cap05_postgresql.pcap | 12 | 1313 |
| cap06_mongodb.pcap | 12 | 1314 |
| cap09_permitido_entrada.pcap | 14 | 4418 |
| cap09_permitido_salida.pcap | 14 | 4418 |
| cap10_bloqueado_entrada.pcap | 3 | 294 |
| cap10_bloqueado_salida.pcap | 0 | 24 |
| Total | 96 | 18783 |

Los 96 registros incluyen observaciones del mismo tráfico en diferentes interfaces y no representan necesariamente 96 paquetes únicos.

### Integridad y privacidad

Se generaron dos manifiestos SHA-256:

- SHA256SUMS_inicial.txt: seis capturas originales.
- SHA256SUMS.txt: diez capturas finales.

Se verificó satisfactoriamente la integridad de los diez archivos PCAP antes y después de su transferencia al repositorio.
Se comprobaron cero paquetes fuera del rango IPv4 experimental en las diez capturas.
La revisión preliminar mediante búsqueda de patrones no encontró indicadores de credenciales, cookies, tokens o claves privadas.
Los datos utilizados fueron generados exclusivamente para el laboratorio.
La búsqueda de patrones no constituye por sí sola una garantía exhaustiva de ausencia de información sensible.

### Incidencias

#### INC-SEG25-01 — Fallo de descarga mediante APT

La resolución DNS funcionó, pero se observaron errores de conectividad IPv6 y tiempos de espera agotados en IPv4.
Se reutilizó el procedimiento de descarga de paquetes oficiales desde Windows, verificación SHA-256 e instalación mediante dpkg
**Estado:** Resuelta mediante instalación alternativa.
La causa raíz de los problemas de conectividad externa de WSL2 no fue determinada.

#### INC-SEG25-02 — Sobrescritura de captura TCP

Durante la captura HTTP se reutilizó accidentalmente el nombre cap02_tcp.pcap.
Se identificó el contenido HTTP, se renombró el archivo como cap03_http.pcap y se repitió exclusivamente la captura TCP.
Se conservaron las evidencias de la incidencia y su corrección.

**Estado:** Resuelta.

### Continuidad después de una pausa

El laboratorio permaneció operativo después de una pausa aproximada de ocho horas.

Se verificaron:

- Cinco namespaces conservados.
- Cuatro interfaces veth del router activas.
- Cuatro servicios experimentales operativos.
- Conservación de los PID originales.
- Vigencia del certificado experimental.
- Integridad de las seis capturas PCAP iniciales.

No fue necesario reconstruir el laboratorio.

### Recuperación y conservación

Después de finalizar las capturas se retiró exclusivamente la tabla experimental seg25_acl.
Se comprobó la recuperación de la conexión previamente bloqueada hacia PostgreSQL sintético, la conectividad hacia MongoDB sintético y la conservación de HTTPS.

Se detuvieron los cuatro servicios experimentales y se eliminaron los cinco namespaces.

| Recurso | Inicial | Final |
|---|---:|---:|
| Contenedores Docker | 16 | 16 |
| Contenedores activos | 1 | 1 |
| Redes Docker | 8 | 8 |
| Volúmenes Docker | 40 | 40 |
| Namespaces registrados | 0 | 0 |
| Interfaces principales Ubuntu | 2 | 2 |
| Reenvío IPv4 | 1 | 1 |
| Reglas nftables principales visibles | Ninguna | Ninguna |
| Réplica DAT-12 | Healthy | Healthy |
| SSH | Active | Active |
| Apache | Active | Active |
| Servicio nftables | Inactive | Inactive |
| tcpdump | No instalado | 4.99.4 |

Se decidió conservar tcpdump instalado para actividades posteriores de seguridad.
La conciliación acredita la conservación de los recursos y estados observados, no una auditoría exhaustiva de la integridad interna de todos los datos.

### Resultados consolidados

| Indicador | Resultado |
|---|---:|
| Namespaces experimentales | 5 |
| Pares veth | 4 |
| Interfaces virtuales | 8 |
| Segmentos IPv4 | 4 |
| Servicios experimentales | 4 |
| Respuestas ICMP iniciales | 18/18 |
| Pruebas principales | 14/14 |
| Pruebas de filtrado | 12/12 |
| Archivos PCAP | 10 |
| Registros de paquetes | 96 |
| Integridad PCAP | 10/10 |
| Paquetes fuera del rango experimental | 0 |
| Incidencias resueltas | 2/2 |
| Servicios experimentales detenidos | 4/4 |
| Namespaces eliminados | 5/5 |
| Evidencias PNG | 114 |
| Enlaces documentales válidos | 129/129 |
| Enlaces faltantes | 0 |

### Consecuencias y beneficios

- Disponibilidad de un procedimiento reproducible de captura de tráfico.
- Identificación de protocolos, direcciones IP y puertos.
- Verificación experimental de los beneficios de TLS.
- Comprobación de establecimiento y cierre de conexiones TCP.
- Correlación entre capturas y controles de filtrado.
- Obtención de archivos PCAP reutilizables para análisis posterior.
- Verificación de integridad mediante SHA-256.
- Reducción del riesgo de capturar tráfico ajeno.
- Conservación de la infraestructura original evaluada.
- Disponibilidad de tcpdump para verificaciones posteriores.
- Generación de antecedentes técnicos para SEG-18 y actividades de auditoría de red.

### Limitaciones y riesgos pendientes

- Las pruebas se realizaron en un laboratorio local aislado mediante Ubuntu WSL2.
- Los servicios PostgreSQL y MongoDB fueron representaciones sintéticas.
- No se analizaron los protocolos nativos de PostgreSQL y MongoDB.
- No se capturaron comunicaciones reales de usuarios del proyecto.
- No se realizó una auditoría exhaustiva de tráfico IPv6.
- No se efectuó una auditoría criptográfica integral.
- La ausencia del contenido sintético en el PCAP HTTPS no constituye por sí sola una demostración matemática de seguridad.
- No se realizó una prueba negativa específica contra MongoDB durante SEG-25.
- No se acredita seguridad integral de producción.
- No se implementó monitoreo permanente.
- No se verificó el registro persistente de eventos de red, correspondiente a una actividad distinta.
- La revisión independiente permanece pendiente.

### Archivos asociados

- Documento técnico: `docs/seguridad/seg25_captura_trafico.md`.
- Configuraciones: `docs/seguridad/configuraciones/seg25/`.
- Capturas PCAP: `docs/seguridad/configuraciones/seg25/capturas/`.
- Manifiestos SHA-256: `SHA256SUMS.txt` y `SHA256SUMS_inicial.txt`.
- Servidor experimental: `docs/seguridad/configuraciones/seg25/servidor_https.py`.
- Evidencias: `docs/seguridad/evidencias/issue_173/`.
- Bitácora IA: `docs/bitacora_ia.md`.

### Trazabilidad

- **Issue:** #173.
- **Rúbrica:** SEG-25.
- **Decisión técnica:** DEC-054.
- **Rama:** `feature/seg25-captura-trafico`.
- **Commit de implementación:** Pendiente.
- **Pull Request:** Pendiente.
- **Commit de integración:** Pendiente.

### Antecedentes

- SEG-08 — HTTPS/TLS, Issue #20.
- SEG-09 — SSH mediante llaves, Issue #24.
- SEG-10 — Túnel SSH, Issue #33.
- SEG-11 — Issue #160, PR #163 y DEC-048.
- SEG-12 — Issue #164, PR #168 y DEC-049.
- SEG-13 — Issue #169, PR #172 y DEC-050.
- SEG-26 — Descubrimiento autorizado de red, Issue #139.
- SEG-30 — Auditoría de contenedores Docker, Issue #55.

### Conclusión

Se adopta tcpdump como herramienta para captura y análisis controlado de tráfico de red dentro del entorno experimental del proyecto Cafeterías UAA.
Se obtuvieron 14/14 pruebas principales satisfactorias, 12/12 verificaciones de filtros y diez archivos PCAP cuya integridad fue verificada mediante SHA-256.
Se comprobó la diferencia entre comunicaciones HTTP y HTTPS, así como el comportamiento de paquetes autorizados y bloqueados mediante ACL.
La implementación satisface el requisito técnico de SEG-25 dentro del alcance experimental documentado y establece antecedentes para actividades posteriores de registro y auditoría de eventos de red.

## DEC-055 — Registro persistente y análisis de eventos de red mediante NFLOG, nftables y Python

**Fecha:** 03/12/2026.
**Responsable:** Vanessa Carolina Torres Rojas.
**Materia:** Seguridad en Sistemas de Cómputo I.
**Bloque:** 3.
**Rúbrica:** SEG-18 — Registro de eventos de red.
**Issue:** #183.
**Estado:** Implementada y validada experimentalmente; pendiente de integración en main y revisión independiente.

### Contexto

El proyecto Cafeterías UAA requiere mecanismos que permitan identificar, conservar y consultar eventos asociados con las comunicaciones entre clientes, servicios de aplicación y servicios de datos.
Las actividades SEG-11, SEG-12 y SEG-13 establecieron antecedentes de filtrado, traducción de direcciones y control de acceso. SEG-25 permitió verificar el comportamiento de los paquetes mediante capturas controladas.
SEG-18 complementa estas implementaciones mediante el registro estructurado de eventos asociados con reglas de aceptación y descarte, permitiendo su consulta posterior sin depender de que la infraestructura experimental permanezca activa.

### Alternativas consideradas

| Alternativa | Consideración |
|---|---|
| Registro tradicional del kernel | Disponible de manera condicionada por la configuración del kernel y los namespaces. |
| systemd-journald | Servicio activo, pero no garantiza por sí solo la recepción de eventos nftables desde namespaces aislados. |
| rsyslog | Disponible, aunque podría requerir modificaciones adicionales de configuración. |
| ulogd | Alternativa especializada para NFLOG; no se encontraba instalado. |
| Captura convencional mediante tcpdump | Permite observar paquetes, pero no identifica directamente la regla o acción del firewall. |
| NFLOG, tcpdump y Python | Permite recuperar metadatos de las reglas, conservar eventos y generar registros estructurados sin instalar dependencias adicionales. |

### Decisión

Se decidió utilizar NFLOG como mecanismo de registro de eventos generados por nftables, tcpdump como recolector y Python como herramienta de procesamiento, consulta y validación.
Se seleccionó el grupo NFLOG 18 y se mantuvo el parámetro global `nf_log_all_netns` en 0.
La implementación se realizó exclusivamente dentro de namespaces experimentales, utilizando datos sintéticos y evitando modificar las configuraciones generales de journald, rsyslog y el firewall del anfitrión.

### Entorno experimental

| Herramienta | Versión |
|---|---|
| Ubuntu WSL2 | 24.04.2 LTS |
| Kernel | 6.6.87.1-microsoft-standard-WSL2 |
| nftables | 1.0.9 |
| tcpdump | 4.99.4 |
| libpcap | 1.10.4 |
| Python | 3.12.3 |
| systemd | 255 |
| OpenSSL | 3.0.13 |

Se comprobó que el kernel contaba con `CONFIG_NETFILTER_NETLINK_LOG=y` y que tcpdump reconocía la interfaz NFLOG.
No fue necesario instalar paquetes adicionales.

### Topología experimental

| Componente | Namespace | Dirección IPv4 |
|---|---|---|
| Cliente | seg18-cliente | 10.218.1.2/24 |
| API | seg18-api | 10.218.2.2/24 |
| PostgreSQL sintético | seg18-pg | 10.218.3.2/24 |
| MongoDB sintético | seg18-mongo | 10.218.4.2/24 |
| Router | seg18-router | 10.218.1.1 a 10.218.4.1 |

El laboratorio utilizó cinco namespaces, cuatro pares veth, ocho interfaces virtuales y cuatro segmentos IPv4. El router experimental no tuvo una ruta predeterminada hacia Internet.
Se configuraron cinco servicios experimentales sobre los puertos TCP 80, 443, 5432, 27017 y 8080.
Los servicios de PostgreSQL y MongoDB fueron representados mediante servidores HTTP sintéticos sobre sus respectivos puertos TCP.

### Arquitectura de registro

El flujo de procesamiento adoptado fue:

1. Generación de tráfico experimental.
2. Evaluación mediante reglas nftables.
3. Generación de eventos con prefijos identificables.
4. Envío de eventos al grupo NFLOG 18.
5. Recolección mediante tcpdump.
6. Almacenamiento en archivos PCAP.
7. Interpretación de metadatos mediante Python.
8. Exportación de registros JSON y CSV.
9. Consulta, correlación y validación automatizada.
10. Conservación mediante manifiestos SHA-256.

Las reglas definitivas limitaron a 64 bytes la porción del paquete registrada mediante NFLOG. Esta medida reduce la exposición de contenido, pero no garantiza por sí sola la exclusión de datos sensibles.

### Categorías de registro

| Prefijo | Comunicación | Acción |
|---|---|---|
| SEG18_ALLOW_HTTP | Cliente hacia API TCP 80 | ACCEPT |
| SEG18_ALLOW_HTTPS | Cliente hacia API TCP 443 | ACCEPT |
| SEG18_ALLOW_PG | API hacia PostgreSQL sintético TCP 5432 | ACCEPT |
| SEG18_ALLOW_MONGO | API hacia MongoDB sintético TCP 27017 | ACCEPT |
| SEG18_DROP_PG | Cliente hacia PostgreSQL sintético TCP 5432 | DROP |
| SEG18_DROP_MONGO | Cliente hacia MongoDB sintético TCP 27017 | DROP |
| SEG18_DROP_DEFAULT | Comunicación IPv4 no autorizada | DROP |

Se registraron principalmente paquetes correspondientes a conexiones nuevas autorizadas y descartes seleccionados. Las conexiones establecidas y relacionadas fueron aceptadas mediante una regla independiente sin registro NFLOG.
La acción de cada evento se identificó mediante el prefijo asociado explícitamente con la regla nftables correspondiente.

### Validación preliminar

Se implementó una regla temporal para registrar solicitudes ICMP mediante NFLOG antes de configurar las ACL definitivas.
Se obtuvieron dos eventos ICMP, dos paquetes contabilizados por nftables, 168 bytes IP y cero pérdidas de captura reportadas por el kernel.
La captura preliminar permitió comprobar la recuperación de prefijos, direcciones IPv4, marcas temporales e índices de interfaces.
Posteriormente se retiró la tabla preliminar y se conservó el archivo PCAP.

### Registro definitivo

| Categoría | Eventos NFLOG | Paquetes nftables | Bytes IP |
|---|---:|---:|---:|
| SEG18_ALLOW_HTTP | 1 | 1 | 60 |
| SEG18_ALLOW_HTTPS | 1 | 1 | 60 |
| SEG18_ALLOW_PG | 1 | 1 | 60 |
| SEG18_ALLOW_MONGO | 1 | 1 | 60 |
| SEG18_DROP_PG | 3 | 3 | 180 |
| SEG18_DROP_MONGO | 3 | 3 | 180 |
| SEG18_DROP_DEFAULT | 3 | 3 | 180 |
| **Total** | **13** | **13** | **780** |

Se comprobaron cuatro comunicaciones autorizadas y tres intentos de conexión bloqueados.
Los nueve eventos DROP definitivos corresponden a tres intentos de conexión TCP, cada uno con un SYN inicial y dos retransmisiones.
Se obtuvieron cero pérdidas de captura reportadas por el kernel.
Otros 46 paquetes aceptados mediante la regla `established,related` no se registraron mediante NFLOG, de acuerdo con el alcance definido.

### Procesamiento de registros

Se desarrolló `analizar_nflog.py` utilizando exclusivamente la biblioteca estándar de Python.
El analizador interpreta archivos PCAP clásicos con formato de enlace NFLOG, sus atributos TLV y cabeceras IPv4. Recupera los metadatos y genera archivos JSON y CSV con los siguientes 16 campos:

| Campo | Descripción |
|---|---|
| id | Identificador dentro del conjunto de eventos |
| fecha_utc | Fecha y hora de captura expresadas en UTC |
| grupo_nflog | Grupo de registro NFLOG |
| evento | Prefijo asociado a la regla |
| accion | ACCEPT, DROP o PRUEBA |
| indice_entrada | Índice de interfaz de entrada |
| interfaz_entrada | Nombre de interfaz de entrada |
| indice_salida | Índice de interfaz de salida prevista |
| interfaz_salida_prevista | Nombre de interfaz de salida prevista |
| ip_origen | Dirección IPv4 de origen |
| ip_destino | Dirección IPv4 de destino |
| protocolo | Protocolo de red |
| puerto_origen | Puerto de origen, cuando corresponde |
| puerto_destino | Puerto de destino, cuando corresponde |
| banderas_tcp | Banderas TCP identificadas |
| bytes_ip | Longitud declarada del paquete IPv4 |

La interfaz de salida prevista en un evento DROP no implica que el paquete haya sido efectivamente reenviado.
Los índices de las interfaces se conservaron en `interfaces_router.json`, permitiendo interpretar los registros después de eliminar el laboratorio.

### Scripts incorporados

| Archivo | Función |
|---|---|
| analizar_nflog.py | Interpretar PCAP NFLOG y generar JSON y CSV. |
| consultar_eventos.py | Consultar eventos mediante filtros individuales y combinados. |
| verificar_contadores.py | Correlacionar eventos con contadores nftables. |
| verificar_formatos.py | Comprobar equivalencia entre JSON y CSV. |
| verificar_consultas.sh | Automatizar 24 consultas de validación. |
| servidor_https.py | Proporcionar el servicio HTTPS experimental. |

Los verificadores de contadores, formatos y consultas fueron adaptados para localizar los registros mediante rutas relativas a los scripts. Se comprobó su ejecución desde un directorio diferente y posteriormente desde el repositorio.
El servidor HTTPS conserva las rutas correspondientes al procedimiento experimental de recreación del laboratorio.

### Consultas automatizadas

Se implementaron filtros por acción, dirección IPv4 de origen y destino, puerto de destino, protocolo, interfaz de entrada, categoría e intervalo temporal.

| Grupo de consultas | Resultado |
|---|---:|
| Total de eventos | 1/1 |
| Clasificación ACCEPT y DROP | 2/2 |
| Direcciones IPv4 de origen y destino | 5/5 |
| Puertos de destino | 5/5 |
| Protocolos | 3/3 |
| Filtros combinados de acción y puerto | 3/3 |
| Interfaces de entrada | 2/2 |
| Categoría de evento | 1/1 |
| Intervalo temporal | 1/1 |
| Dirección sin coincidencias | 1/1 |
| **Total** | **24/24** |

También se obtuvieron 13/13 verificaciones de metadatos y alcance experimental, así como 2/2 verificaciones de equivalencia completa entre JSON y CSV de los conjuntos preliminar y definitivo.

### Persistencia y reproducibilidad

Se comprobó que los registros podían consultarse después de detener el recolector NFLOG.
Se reprocesaron las capturas preliminar y definitiva en directorios independientes, obteniendo cuatro archivos JSON y CSV idénticos a los originales mediante comparación de bytes.
Después de eliminar los cinco namespaces, se recuperaron nuevamente los nueve eventos DROP definitivos y se verificaron las siete correlaciones históricas con los contadores nftables.
La persistencia demostrada corresponde a archivos almacenados y consultables sin el laboratorio activo. No se realizó una prueba específica de reinicio del equipo.

### Correlación complementaria

Se generó un intento adicional de conexión no autorizada desde el cliente hacia PostgreSQL sintético, utilizando capturas simultáneas en la interfaz de entrada, la interfaz de salida prevista y el grupo NFLOG 18.

| Indicador | Resultado |
|---|---:|
| Paquetes observados en entrada | 3 |
| Paquetes observados en salida | 0 |
| Eventos NFLOG complementarios | 3 |
| Eventos JSON complementarios | 3 |
| Incremento del contador DROP | 3 |
| Incremento de bytes IP descartados | 180 |
| Pérdidas de captura por el kernel | 0 |
| Verificaciones automatizadas | 7/7 |

Los resultados confirmaron la correspondencia entre los intentos observados, los eventos de descarte y los contadores nftables.
El archivo PCAP de salida contiene únicamente la cabecera del formato, con un tamaño de 24 bytes.

### Inventario de capturas

| Archivo | Registros | Bytes |
|---|---:|---:|
| nflog_prueba.pcap | 2 | 472 |
| nflog_eventos.pcap | 13 | 2660 |
| nflog_complementario.pcap | 3 | 624 |
| complementario_entrada.pcap | 3 | 264 |
| complementario_salida.pcap | 0 | 24 |
| **Total** | **21** | **4044** |

Se obtuvieron 18 eventos NFLOG y tres observaciones Ethernet complementarias de los mismos paquetes descartados. Por lo tanto, los 21 registros PCAP no representan necesariamente 21 paquetes únicos.

### Integridad y privacidad

Se generaron dos manifiestos SHA-256: uno para cinco archivos PCAP y otro para diez archivos de registros estructurados y contadores.
Se comprobó la integridad de 15/15 archivos antes y después de su transferencia al repositorio.
La revisión de las capturas y registros no encontró coincidencias con los patrones de credenciales, cookies, tokens o claves privadas evaluados.
No se incorporaron claves privadas TLS ni registros generales de Ubuntu al repositorio.
La búsqueda de patrones constituye una revisión preliminar y no una auditoría exhaustiva de privacidad.

### Conservación de archivos mediante Git

Se incorporó un archivo `.gitattributes` específico de SEG-18 para conservar terminadores LF en scripts, configuraciones y archivos de texto, preservar los bytes originales de los CSV y tratar los PCAP como archivos binarios.
Se identificó que la regla general `*.csv` del repositorio impedía versionar los tres registros CSV experimentales.
Se incorporó un `.gitignore` local con excepciones específicas para los tres archivos, sin modificar las reglas generales del proyecto.
La verificación posterior identificó los 37 archivos técnicos y cero archivos ignorados dentro del directorio experimental.

### Incidencias

**INC-SEG18-01 — Proceso HTTPS residual durante la recuperación.**

La verificación preventiva detectó que el namespace `seg18-api` conservaba el proceso Python con PID 3273, correspondiente al servidor HTTPS.
El procedimiento de eliminación se interrumpió antes de retirar los namespaces. Se solicitó la interrupción del servidor mediante Ctrl+C y se comprobó nuevamente su estado.
El intento posterior de enviar SIGTERM devolvió `No such process`, indicando que el proceso ya había finalizado.
Se verificó la ausencia de procesos y puertos activos, y posteriormente se eliminaron satisfactoriamente los cinco namespaces.
No se atribuye la finalización del proceso a SIGTERM, debido a que este ya no existía al ejecutar el comando.

**Estado:** Resuelta.

### Recuperación de comunicaciones

| Comunicación | Antes de ACL | Con ACL | Después de ACL |
|---|---|---|---|
| Cliente hacia PostgreSQL sintético TCP 5432 | Permitida | Bloqueada | Recuperada |
| Cliente hacia MongoDB sintético TCP 27017 | Permitida | Bloqueada | Recuperada |
| Cliente hacia API TCP 8080 | Permitida | Bloqueada | Recuperada |

Se obtuvieron 3/3 verificaciones satisfactorias después de retirar exclusivamente la tabla nftables experimental.
Posteriormente se detuvieron los cinco servicios y se eliminaron los cinco namespaces.

### Conservación de infraestructura

| Recurso | Inicial | Final |
|---|---:|---:|
| Contenedores Docker | 16 | 16 |
| Contenedores activos | 1 | 1 |
| Redes Docker | 8 | 8 |
| Volúmenes Docker | 40 | 40 |
| Namespaces registrados | 0 | 0 |
| Interfaces principales Ubuntu | 2 | 2 |
| Reenvío IPv4 | 1 | 1 |
| nf_log_all_netns | 0 | 0 |
| Reglas nftables principales visibles | Ninguna | Ninguna |
| Réplica DAT-12 | Healthy | Healthy |
| systemd-journald | Active | Active |
| rsyslog | Active | Active |
| SSH | Active | Active |
| Apache | Active | Active |
| ulogd2 | Inactive | Inactive |
| Servicio nftables | Inactive | Inactive |

La conciliación confirma la conservación de los recursos y estados evaluados. No representa una auditoría exhaustiva del contenido interno de todos los volúmenes y bases de datos.

### Resultados consolidados

| Grupo de comprobaciones | Resultado |
|---|---:|
| Conectividad ICMP inicial | 9/9 |
| Conectividad TCP inicial | 7/7 |
| Comunicaciones autorizadas | 4/4 |
| Comunicaciones bloqueadas | 3/3 |
| Correlación de categorías | 7/7 |
| Consultas automatizadas | 24/24 |
| Equivalencia JSON/CSV | 2/2 |
| Validación de metadatos | 13/13 |
| Reproducibilidad | 4/4 |
| Correlación complementaria | 7/7 |
| Integridad de capturas | 5/5 |
| Integridad de registros | 10/10 |
| Recuperación de comunicaciones | 3/3 |
| **Total** | **98/98** |

El total corresponde a comprobaciones experimentales y automatizadas agrupadas, sin contabilizar las repeticiones de las mismas verificaciones. No representa 98 criterios independientes de la rúbrica docente.

| Indicador adicional | Resultado |
|---|---:|
| Eventos NFLOG | 18 |
| Campos por evento | 16 |
| Categorías definitivas | 7 |
| Archivos PCAP | 5 |
| Conjuntos JSON y CSV | 3 |
| Servicios experimentales detenidos | 5/5 |
| Namespaces eliminados | 5/5 |
| Incidencias resueltas | 1/1 |
| Paquetes adicionales instalados | 0 |
| Archivos técnicos | 37 |
| Evidencias PNG | 83 |
| Enlaces documentales válidos | 120/120 |
| Enlaces faltantes | 0 |

### Consecuencias y beneficios

- Registro controlado de comunicaciones autorizadas y bloqueadas.
- Identificación de eventos mediante prefijos asociados a reglas.
- Disponibilidad de registros estructurados en formatos JSON y CSV.
- Consultas históricas mediante filtros individuales y combinados.
- Correlación automatizada entre eventos NFLOG y contadores nftables.
- Reproducción de registros a partir de capturas originales.
- Conservación de metadatos después de eliminar la infraestructura experimental.
- Verificación de integridad mediante SHA-256.
- Reutilización de herramientas y procedimientos de actividades anteriores.
- Ausencia de nuevas dependencias externas y cambios globales de registro.

### Limitaciones

- La implementación se realizó en un laboratorio aislado mediante Ubuntu WSL2.
- Los servicios de datos fueron representaciones sintéticas de PostgreSQL y MongoDB.
- No se analizaron comunicaciones de usuarios reales.
- El analizador se limita al formato PCAP clásico con registros NFLOG IPv4 dentro del alcance evaluado.
- No se registraron todos los paquetes de conexiones establecidas ni todos los eventos posibles de seguridad.
- No se implementó monitoreo permanente, rotación automática de registros ni un SIEM de producción.
- No se verificó específicamente la persistencia después de reiniciar el equipo.
- Los manifiestos SHA-256 no constituyen por sí solos un mecanismo de protección contra modificaciones maliciosas.
- La revisión preliminar de privacidad no constituye una auditoría exhaustiva.
- La revisión independiente y la verificación posterior al versionamiento permanecen pendientes.

### Archivos asociados

- Documento técnico: `docs/seguridad/seg18_registro_eventos_red.md`.
- Configuraciones y scripts: `docs/seguridad/configuraciones/seg18/`.
- Capturas PCAP: `docs/seguridad/configuraciones/seg18/capturas/`.
- Registros estructurados: `docs/seguridad/configuraciones/seg18/registros/`.
- Resultados de pruebas: `docs/seguridad/configuraciones/seg18/pruebas/`.
- Evidencias: `docs/seguridad/evidencias/issue_183/`.
- Bitácora IA: `docs/bitacora_ia.md`.

### Trazabilidad

- **Issue:** #183.
- **Rúbrica:** SEG-18.
- **Bloque:** 3.
- **Decisión técnica:** DEC-055.
- **Rama:** `feature/seg18-registro-eventos-red`.
- **Commit de implementación:** `6110f73`.
- **Pull Request:** #186.
- **Commit de integración:** Pendiente.

### Antecedentes

- SEG-08 — HTTPS/TLS, Issue #20.
- SEG-11 — Firewall, Issue #160, PR #163 y DEC-048.
- SEG-12 — NAT, Issue #164, PR #168 y DEC-049.
- SEG-13 — ACL, Issue #169, PR #172 y DEC-050.
- SEG-25 — Captura y análisis de tráfico, Issue #173, PR #182 y DEC-054.

### Conclusión

Se adopta NFLOG junto con nftables, tcpdump y Python como mecanismo experimental de registro, procesamiento y consulta de eventos de red del proyecto Cafeterías UAA.
Se obtuvieron 98/98 comprobaciones satisfactorias, 18 eventos NFLOG, cinco archivos PCAP, tres conjuntos de registros JSON y CSV y 83 evidencias documentales.
Se verificaron la correspondencia entre eventos y contadores, la integridad de los archivos y la persistencia de los registros después de eliminar el laboratorio.
La implementación satisface los criterios experimentales definidos para SEG-18 dentro del alcance documentado, sin acreditar monitoreo permanente ni seguridad integral de producción.

## DEC-056 — Consolidación de mínimos privilegios y protección TLS de PostgreSQL

**Fecha:** 03/12/2026.

**Responsable:** Valeria Bernal Salcedo.

**Área:** Seguridad en Sistemas de Cómputo, Programación en Python e integración con Ingeniería de Datos.

**Estado:** Implementado y validado localmente; pendiente de integración.

### Contexto

SEG-16 requiere aplicar mínimos privilegios en las bases de datos.

SEG-31 solicita verificar el cifrado en tránsito y reposo, aprovechando los controles desarrollados en Ingeniería de Datos.

Los antecedentes DAT-24, DAT-25, DAT-26 y DAT-27 acreditan resultados experimentales de roles, TLS, cifrado en reposo y enmascaramiento.

Sin embargo, la auditoría del PostgreSQL local utilizado por FastAPI identificó dos diferencias:

- cafeterias_api disponía de SELECT sobre 17 tablas, incluyendo acceso innecesario a password_hash.
- Las nueve conexiones PostgreSQL del backend funcionaban sin TLS.

### Alternativas consideradas

1. Reutilizar únicamente la documentación de Ingeniería de Datos.
2. Reconfigurar completamente los usuarios y nodos distribuidos.
3. Aplicar correcciones específicas al entorno local y reutilizar los antecedentes existentes.

### Decisión adoptada

Se seleccionó la tercera alternativa.

Se implementaron scripts reproducibles de auditoría y corrección de privilegios.

Se retiraron once permisos SELECT innecesarios de cafeterias_api y se conservaron las seis tablas requeridas por el catálogo.

Se habilitó TLS en PostgreSQL local mediante una CA de laboratorio y un certificado de servidor.

Se incorporó compose.tls.yaml como configuración complementaria y opcional para FastAPI.

Se configuró verify-full, confianza explícita en la CA y rechazo de conexiones TCP sin TLS para las nueve cuentas técnicas.

Se verificó el cifrado BitLocker del disco donde se encuentra el directorio principal de PostgreSQL.

Se conservaron sin modificaciones los laboratorios distribuidos de Ingeniería de Datos.

### Validación

- 29 comprobaciones SQL aprobadas.
- Cero comprobaciones SQL fallidas.
- Una comprobación no verificada por ausencia local de cafeterias_analitica.
- Cinco pruebas reales de privilegios aprobadas.
- Reducción de 17 a 6 tablas accesibles por cafeterias_api.
- Denegación de acceso innecesario a hashes, pagos y pedidos.
- Conservación de los permisos necesarios de cafeterias_auth.
- Nueve conexiones PostgreSQL con identidad correcta.
- Nueve conexiones TLS 1.3 mediante verify-full.
- Nueve rechazos de conexiones sin TLS.
- Un rechazo por identidad incorrecta.
- 19 de 19 pruebas TLS aprobadas.
- BitLocker de la unidad C: cifrado al 100 % y protección activa.
- Cinco endpoints de catálogo operativos.
- Ruff satisfactorio.
- 650 pruebas Python aprobadas.
- Cobertura del 94.12 %.

### Regularización documental

Se recuperó el documento técnico SEG-24 y los 17 reportes originales de SEG-27 y SEG-28.

Se incorporó una excepción específica para el CSV de comparación ZAP.

No se repitieron los análisis de vulnerabilidades ni las pruebas IDS.

### Justificación

La separación de cuentas reduce el impacto potencial de una credencial técnica comprometida.

TLS protege las comunicaciones con PostgreSQL y verify-full permite validar la identidad del servidor.

La configuración complementaria de Docker evita imponer los certificados locales a las demás integrantes.

La reutilización de DAT-24 a DAT-27 evita duplicar trabajo y conserva la trazabilidad entre materias.

### Limitaciones y riesgos residuales

- Los controles nuevos corresponden al entorno PostgreSQL local.
- No se acredita TLS obligatorio en todos los nodos y motores de bases de datos.
- La cuenta PostgreSQL analítica permanece no verificada localmente.
- Las rutinas ordinarias con ejecución pública requieren revisión adicional.
- El certificado local tiene vigencia limitada y requiere renovación.
- No se conserva la llave privada de la CA.
- El cifrado de todos los volúmenes Docker y respaldos no fue comprobado.
- TLS de MongoDB permanece pendiente de validación integral.
- La aplicación de controles a la infraestructura distribuida definitiva requiere coordinación.
- La incidencia de configuración del cliente psql debe resolverse conservando verify-full.

### Trazabilidad

**Issue:** #181.

**Rama:** feature/seg16-seg31-seguridad-bd.

**Rúbrica:** SEG-16 y SEG-31, con referencias a SEG-30.

**Documentación:**

- docs/seguridad/seg16_minimos_privilegios.md.
- docs/seguridad/seg31_cifrado_bases_datos.md.
- docs/seguridad/seg24_ids_suricata.md.

**Evidencias:**

- docs/seguridad/evidencias/issue_181/.
- docs/seguridad/evidencias/issue_175/.

**Commit:** pendiente.

**Pull Request:** pendiente.

**GitHub Actions:** pendiente.

## DEC-057 — Medición del crecimiento de almacenamiento de fragmentos y réplicas mediante cargas sintéticas progresivas

### Información general

- **Fecha:** 03/12/2026.
- **Materia:** Ingeniería de Datos I.
- **Actividad:** DAT-21.
- **Responsable:** Vanessa Carolina Torres Rojas.
- **Issue:** #195.
- **Rama:** `feature/dat21-almacenamiento-crecimiento`.
- **Estado:** Implementada y validada experimentalmente.

### Contexto

El proyecto Cafeterías UAA cuenta con laboratorios experimentales PostgreSQL para fragmentación horizontal, replicación física, recuperación y monitoreo, así como una instancia MongoDB destinada al almacenamiento analítico.

En DAT-30 se comprobó la carga, distribución y replicación de 100 000 eventos sintéticos.

Sin embargo, resultaba necesario medir de manera progresiva el crecimiento del almacenamiento asociado a los fragmentos y réplicas, diferenciando los tamaños de las bases de datos, tablas, estructuras auxiliares e índices.

### Problema identificado

Una medición realizada exclusivamente al finalizar una carga no permite observar el comportamiento progresivo del almacenamiento ni distinguir adecuadamente la línea base del crecimiento producido por los registros.

Asimismo, reutilizar directamente las estructuras de DAT-30 podría comprometer los resultados históricos de actividades anteriores.

### Alternativas consideradas

#### Alternativa A — Medición única al finalizar la carga

Consiste en insertar todos los registros y registrar exclusivamente el tamaño final.

Ventajas:

- Menor cantidad de operaciones.
- Implementación sencilla.

Desventajas:

- No permite observar la evolución del almacenamiento.
- No proporciona una serie de mediciones intermedias.
- Limita el análisis comparativo entre nodos.

#### Alternativa B — Reutilización directa de las tablas DAT-30

Consiste en insertar registros adicionales en las estructuras experimentales utilizadas previamente.

Ventajas:

- Aprovechamiento inmediato de las tablas existentes.

Desventajas:

- Modificación de los conteos históricos.
- Dificultad para separar resultados de actividades diferentes.
- Riesgo de comprometer la reproducibilidad de DAT-30.

#### Alternativa C — Espacios independientes y cargas progresivas

Consiste en crear estructuras experimentales nuevas, reutilizando los contenedores y mecanismos de replicación existentes.

Ventajas:

- Conservación de resultados históricos.
- Disponibilidad de una línea base independiente.
- Medición progresiva por nodo.
- Reproducibilidad de los eventos.
- Comparación entre fragmentos, primario y réplica.
- Generación automatizada de métricas y gráficas.

Desventajas:

- Requiere almacenamiento adicional.
- Incrementa la cantidad de scripts y verificaciones.
- Requiere controlar la ejecución de cada etapa.

### Decisión adoptada

Se adoptó la alternativa C.

Se reutilizaron los laboratorios DAT-11 y DAT-17, junto con la instancia analítica MongoDB, mediante espacios de almacenamiento independientes.

En PostgreSQL se creó:

`dat21_lab.eventos_sinteticos`

En MongoDB se creó:

`cafeterias_dat21_lab.eventos_sinteticos`

### Justificación técnica

La creación de espacios experimentales independientes permite diferenciar los resultados DAT-21 de las actividades anteriores.

La generación determinista de eventos permite producir conjuntos equivalentes de registros en PostgreSQL y MongoDB.

La utilización de siete etapas de medición permite observar el crecimiento asociado a distintos volúmenes de datos.

| Medición | Registros acumulados |
|---|---:|
| M00 | 0 |
| M01 | 10 000 |
| M02 | 25 000 |
| M03 | 50 000 |
| M04 | 75 000 |
| M05 | 100 000 |
| M06 | 100 000 |

M06 permite comprobar el comportamiento posterior a la carga final sin realizar nuevas inserciones.

### Decisiones complementarias

- Registrar las métricas originales en bytes.
- Utilizar MiB únicamente como unidad de presentación.
- Diferenciar tamaño completo de base de datos y tamaño de relación experimental.
- Medir separadamente el almacenamiento de tablas, documentos e índices.
- Ejecutar las escrituras PostgreSQL exclusivamente en nodos habilitados.
- Verificar la sincronización antes de las mediciones posteriores a cada carga.
- No ocultar inserciones duplicadas mediante mecanismos de descarte automático.
- Conservar los archivos CSV y registros de ejecución.
- Generar gráficas reproducibles mediante Python y Matplotlib.
- Utilizar hashes para verificar el contenido almacenado.
- Normalizar los ocho campos de negocio para la conciliación entre motores.
- Mantener las capturas en una carpeta independiente y su relación en el documento técnico principal.

### Resultados PostgreSQL

| Indicador | Resultado |
|---|---:|
| Nodos evaluados | 6 |
| Mediciones | 42 |
| Operaciones de carga | 25 |
| Eventos sintéticos | 100 000 |
| Crecimiento N0 | 11 100 160 bytes |
| Crecimiento N1 | 3 637 248 bytes |
| Crecimiento N2 | 3 891 200 bytes |
| Crecimiento N3 | 3 604 480 bytes |
| Crecimiento primario | 11 100 160 bytes |
| Crecimiento réplica | 11 100 160 bytes |
| Diferencia de tamaño primario-réplica de la relación experimental | 0 bytes |
| Retraso WAL final | 0 bytes |
| Hashes de fragmentos coincidentes | 3/3 |

### Resultados MongoDB

| Indicador | Resultado |
|---|---:|
| Mediciones | 7 |
| Operaciones de carga | 5 |
| Documentos finales | 100 000 |
| Datos lógicos finales | 18 796 666 bytes |
| Almacenamiento final | 8 577 024 bytes |
| Crecimiento absoluto | 8 560 640 bytes |
| Índices | 3 |
| Duplicados | 0 |
| Validación interna | Satisfactoria |

### Conciliación entre motores

El hash canónico SHA-256 obtenido en PostgreSQL y MongoDB fue:

`bf989f38f88dd5a26d1ea74fa817923d787d2d90ea5563c2c283ba8c8610a81f`

La coincidencia permitió comprobar la equivalencia de los ocho campos de negocio correspondientes a los 100 000 eventos sintéticos.

### Consecuencias positivas

- Disponibilidad de una serie experimental de 49 mediciones.
- Conservación de los conteos históricos DAT-30.
- Identificación del crecimiento por fragmento.
- Comparación del almacenamiento primario-réplica.
- Disponibilidad de 14 archivos de resultados.
- Generación de siete gráficas.
- Verificación de la consistencia de los datos.
- Documentación respaldada mediante 65 evidencias.
- Reutilización de infraestructura previamente implementada.

### Riesgos y limitaciones

- Los laboratorios PostgreSQL de fragmentación y replicación son independientes.
- No existe una réplica física individual por cada fragmento.
- MongoDB opera en modo standalone.
- Las cargas son sintéticas y no representan tráfico de producción.
- La actividad no determina la capacidad máxima de almacenamiento.
- Los tamaños de las bases completas pueden incluir estructuras ajenas a DAT-21.
- Los mecanismos de almacenamiento de ambos motores son diferentes.
- Una interrupción durante la carga puede requerir conciliación antes de continuar.
- La igualdad de tamaños físicos no sustituye la verificación del contenido.

### Medidas de control

- Restricciones de fragmentación por campus.
- Identificadores únicos.
- Validaciones previas y posteriores a las cargas.
- Control de intervalos de inserción.
- Prevención de mediciones duplicadas.
- Verificación de sincronización WAL.
- Comparación de hashes.
- Validación interna MongoDB.
- Separación de estructuras experimentales.
- Conservación de métricas y evidencias.

### Trazabilidad

- **Issue:** #195.
- **Rama:** `feature/dat21-almacenamiento-crecimiento`.
- **Commit de implementación:** `af8b4e4`.
- **Pull Request:** #198, pendiente de integración.
- **Documento:** `docs/ingenieria/crecimiento_almacenamiento_dat21.md`.
- **PostgreSQL:** `database/postgresql/almacenamiento_dat21/`.
- **MongoDB:** `database/mongodb/almacenamiento_dat21/`.
- **Resultados:** `docs/ingenieria/resultados/dat21/`.
- **Evidencias:** `docs/ingenieria/evidencias_ingenieria/issue_195/`.
- **Bitácora IA:** `docs/bitacora_ia.md`.

### Conclusión

La decisión adoptada permitió medir el crecimiento de almacenamiento de los fragmentos y de la réplica PostgreSQL existente, complementando el análisis mediante MongoDB.

La ejecución experimental fue satisfactoria y permitió cumplir el objetivo técnico de DAT-21 dentro del alcance de la infraestructura disponible.

## DEC-058 — Consolidación experimental de la infraestructura distribuida PostgreSQL y MongoDB

### Información general

- **Fecha:** 03–04/12/2026.
- **Responsable:** Vanessa Carolina Torres Rojas.
- **Asignatura:** Ingeniería de Datos I.
- **Actividad:** INT-03.
- **Issue:** #204.
- **Estado:** Implementada y validada experimentalmente dentro del alcance documentado; integración distribuida con FastAPI pendiente.

### Contexto

Durante las entregas anteriores del Proyecto Integrador Cafeterías UAA se desarrollaron implementaciones individuales relacionadas con el modelo relacional, fragmentación, replicación, disponibilidad, recuperación, seguridad, almacenamiento y procesamiento analítico.

Varias implementaciones utilizaron laboratorios independientes, bases experimentales y conjuntos de datos sintéticos específicos.

Para la entrega final se identificó la necesidad de consolidar estos componentes, reutilizando la infraestructura existente y conservando los antecedentes experimentales previamente validados.

Adicionalmente, el esquema relacional evolucionó para incorporar funcionalidades relacionadas con pedidos, pagos simulados, cargos pendientes, administración de responsables y foros.

La consolidación debía considerar el modelo actualizado sin eliminar las bases históricas ni interferir con las implementaciones de Python y Flutter.

### Problema identificado

Los laboratorios previos permitían demostrar individualmente diferentes requisitos de Ingeniería de Datos, pero no constituían una infraestructura consolidada con el modelo relacional actualizado.

Se identificaron las siguientes necesidades:

- Instalar el modelo relacional actualizado en los nodos distribuidos.
- Conservar las bases y los volúmenes históricos.
- Mantener restricciones de fragmentación por campus.
- Verificar la replicación física sobre las bases de integración.
- Aplicar controles de autenticación y autorización.
- Proteger las conexiones mediante TLS.
- Verificar recuperación e integridad de datos.
- Reutilizar el componente analítico MongoDB.
- Conciliar los datos compartidos.
- Preparar las dependencias necesarias para la integración con Python.

### Alternativas consideradas

#### Alternativa A — Conservar exclusivamente los laboratorios independientes

Mantener cada implementación DAT sin incorporar el modelo actualizado a los nodos distribuidos.

Ventajas:

- Menor esfuerzo adicional.
- Conservación inmediata de las pruebas existentes.
- Menor riesgo de alterar los laboratorios.

Desventajas:

- Ausencia de una infraestructura común de integración.
- Dificultad para demostrar la compatibilidad del modelo actualizado.
- Dependencias de Python y Flutter sin resolver.

#### Alternativa B — Reconstruir completamente la infraestructura

Crear nuevos contenedores, redes, volúmenes y bases distribuidas desde cero.

Ventajas:

- Mayor independencia respecto de configuraciones históricas.
- Posibilidad de diseñar una infraestructura completamente nueva.

Desventajas:

- Mayor consumo de almacenamiento y tiempo.
- Duplicación de componentes existentes.
- Riesgo de inconsistencias respecto de las implementaciones anteriores.
- Necesidad de repetir numerosas pruebas.

#### Alternativa C — Reutilizar las instancias existentes mediante bases independientes

Conservar los contenedores PostgreSQL de DAT-11 y la réplica física DAT-12, creando nuevas bases de integración dentro de las instancias existentes.

Reutilizar también el contenedor MongoDB del componente analítico de Python.

Ventajas:

- Conservación de las bases históricas.
- Reutilización de la infraestructura previamente comprobada.
- Separación lógica entre experimentos anteriores e integración.
- Posibilidad de incorporar el modelo actualizado.
- Reducción de duplicación de recursos.

Desventajas:

- Los cambios de configuración PostgreSQL pueden afectar a toda la instancia.
- Dependencia de los contenedores y volúmenes existentes.
- Necesidad de comprobar compatibilidad entre configuraciones históricas y actuales.
- Persistencia de limitaciones relacionadas con disponibilidad y replicación.

### Decisión adoptada

Se seleccionó la alternativa C: reutilizar la infraestructura existente y crear bases independientes para INT-03.

Se decidió mantener N0 como nodo central de referencias y directorio de fragmentos, mientras que N1, N2 y N3 conservan la distribución de pedidos correspondiente a los tres campus.

Se mantuvo N1-R como réplica física asíncrona de N1.

MongoDB se reutilizó como componente analítico complementario, independiente de las transacciones PostgreSQL.

Esta decisión establece la arquitectura experimental de consolidación y no implica que el backend ya utilice automáticamente los nodos distribuidos.

### Arquitectura seleccionada

| Nodo | Responsabilidad | Base de integración | Puerto |
|---|---|---|---:|
| N0 | Referencias centrales y directorio de fragmentos | cafeterias_int_n0 | 5433 |
| N1 | Pedidos de Campus Central | cafeterias_int_n1 | 5434 |
| N2 | Pedidos de Posta Zootécnica | cafeterias_int_n2 | 5435 |
| N3 | Pedidos de Campus Sur | cafeterias_int_n3 | 5436 |
| N1-R | Réplica física de N1 | cafeterias_int_n1 | Interno |
| MongoDB | Eventos analíticos | cafeterias_uaa_analitica | 27018 |

### Decisiones complementarias de implementación

#### 1. Preservación de infraestructura

- Conservar contenedores, redes y volúmenes existentes.
- Crear bases independientes para INT-03.
- Generar respaldos preventivos antes de modificar estructuras.
- Almacenar respaldos y configuraciones sensibles fuera del repositorio.
- Evitar operaciones destructivas sobre las bases históricas.

#### 2. Modelo relacional y fragmentación

- Reutilizar el esquema relacional actualizado de veinte tablas.
- Incorporar funciones, procedimientos y triggers de cálculo de pedidos.
- Aplicar restricciones CHECK por campus.
- Impedir la creación de pedidos en N0.
- Mantener los detalles de pedido junto con su pedido correspondiente.
- Registrar seis fragmentos en el directorio de N0.

#### 3. Seguridad PostgreSQL

- Separar privilegios mediante cinco tipos de roles de servicio.
- Aplicar el principio de mínimo privilegio dentro del alcance evaluado.
- Mantener como NOLOGIN las cuentas que no requieren autenticación inmediata.
- Habilitar cinco cuentas representativas con SCRAM-SHA-256.
- Generar una autoridad certificadora local.
- Utilizar certificados individuales para las cinco instancias.
- Verificar conexiones mediante sslmode=verify-full.
- Restringir conexiones de servicio mediante pg_hba.conf.
- Exigir TLS para la cuenta de replicación dat12_replica.
- Conservar las credenciales y claves privadas fuera del control de versiones.

#### 4. Replicación y disponibilidad

- Conservar la replicación física asíncrona N1–N1-R.
- Cifrar la comunicación WAL.
- Comprobar la disponibilidad independiente de los fragmentos.
- Realizar una interrupción controlada de N2.
- Verificar la recuperación mediante reconstrucción global.
- Reutilizar los antecedentes de failover, partición de red y resincronización.

No se implementó failover automático dentro de INT-03.

#### 5. Componente analítico MongoDB

- Reutilizar MongoDB 8.0.38 en arquitectura standalone.
- Conservar el volumen persistente existente.
- Utilizar la colección eventos_consulta.
- Reutilizar el ETL de Python.
- Generar 100 000 eventos sintéticos con semilla 2026.
- Mantener el índice único de eventos.
- Verificar indicadores mediante Pandas.
- Generar gráficas mediante Matplotlib.
- Comprobar idempotencia y restauración.

#### 6. Sincronización de referencias

- Utilizar N0 como fuente central del menú.
- Comparar ocho tablas compartidas mediante conteos y huellas.
- Identificar diferencias correspondientes a marcas temporales.
- Propagar los registros de menú mediante INSERT ON CONFLICT DO UPDATE.
- Comprobar modificaciones y reversión de disponibilidad.
- Conservar los pedidos existentes durante la sincronización.

El mecanismo implementado es manual, unidireccional y limitado al menú.

#### 7. Coordinación con Python y Flutter

- Evitar modificaciones unilaterales de los módulos funcionales de otras integrantes.
- Documentar los requisitos adicionales de conexión y enrutamiento.
- Identificar los permisos necesarios para las funcionalidades actuales del backend.
- Coordinar la incorporación de Campus Sur al generador analítico.
- Mantener pendiente la validación conjunta de los flujos completos de aplicación.

### Resultados PostgreSQL

| Indicador | Resultado |
|---|---:|
| Respaldos preventivos | 5 |
| Archivos de configuración respaldados | 15 |
| Bases de integración | 4 |
| Instancias PostgreSQL evaluadas | 5 |
| Réplicas físicas utilizadas | 1 |
| Tablas iniciales del modelo | 20 |
| Fragmentos registrados | 6 |
| Pedidos sintéticos | 3 |
| Importe global | 401.00 |
| Pedidos duplicados | 0 |
| Pedidos fuera del fragmento | 0 |
| Totales incorrectos | 0 |
| Pruebas negativas de fragmentación | 5/5 |
| Verificaciones de autorización | 20/20 |
| Certificados individuales | 5/5 |
| Instancias con TLS | 5/5 |
| Conexiones autenticadas mediante SCRAM y TLS | 5/5 |
| Rechazos de autenticación evaluados | 4/4 |
| Retraso WAL observado | 0 bytes |
| Recuperación de N2 | Satisfactoria |
| Tablas conciliadas tras restauración | 20/20 |
| Registros restaurados | 23 |

### Resultados MongoDB

| Indicador | Resultado |
|---|---:|
| Eventos sintéticos almacenados | 100 000 |
| Identificadores duplicados | 0 |
| Índices | 3 |
| Comparaciones mediante Pandas | 3/3 |
| Gráficas generadas | 3 |
| Documentos nuevos durante segunda carga | 0 |
| Documentos existentes durante segunda carga | 100 000 |
| Documentos restaurados | 100 000 |
| Documentos fallidos | 0 |
| Tamaño del respaldo comprimido | 1 638 059 bytes |
| Integridad de datos restaurados | Coincidente |
| SHA-256 del respaldo externo | Coincidente |

### Resultados de sincronización

| Indicador | Resultado |
|---|---:|
| Tablas de referencia evaluadas | 8 |
| Coincidencia exacta inicial | 6/8 |
| Equivalencia funcional | 8/8 |
| Nodos con menú sincronizado | 5/5 |
| Propagación de disponibilidad | 5/5 |
| Reversión del cambio | 5/5 |
| Pedidos conservados | 3/3 |
| Importe posterior | 401.00 |

### Consideraciones sobre CAP

La infraestructura permite analizar compromisos entre consistencia, disponibilidad y tolerancia a particiones según las operaciones evaluadas.

Durante la interrupción controlada de N2, N1 y N3 conservaron disponibilidad independiente, mientras que los pedidos de N2 dejaron de estar disponibles temporalmente.

La replicación asíncrona puede presentar retrasos de reproducción.

La sincronización manual de referencias permite intervalos de divergencia temporal entre nodos.

Los antecedentes DAT-17 y DAT-18 complementan el análisis de particiones y recuperación.

No se establece una clasificación CP o AP absoluta para toda la infraestructura.

### Consecuencias positivas

- Incorporación del modelo relacional actualizado a los nodos distribuidos.
- Conservación de los antecedentes experimentales.
- Reutilización de infraestructura Docker.
- Disponibilidad de bases específicas de integración.
- Verificación de restricciones de fragmentación.
- Reconstrucción global de pedidos.
- Replicación física cifrada.
- Autenticación real de cuentas de servicio.
- Reducción de privilegios dentro del alcance evaluado.
- Comprobación de disponibilidad parcial.
- Verificación de respaldos y restauraciones.
- Reutilización del componente analítico Python–MongoDB.
- Comprobación de integridad e idempotencia.
- Sincronización controlada de menús.
- Disponibilidad de 23 scripts técnicos.
- Identificación explícita de dependencias pendientes.

### Riesgos y limitaciones

- Todas las instancias se ejecutan en un entorno académico local.
- Únicamente N1 dispone de réplica física.
- No existe failover automático.
- La replicación asíncrona no garantiza RPO cero.
- N0 constituye un punto central sin réplica propia.
- No existen transacciones distribuidas entre los nodos.
- La sincronización del menú es manual.
- Las transacciones de sincronización son independientes por destino.
- No se implementó resolución de conflictos concurrentes.
- No se implementó sincronización completa de usuarios y roles.
- Los permisos configurados no cubren todas las funcionalidades actuales del backend.
- MongoDB opera en modo standalone.
- La alimentación analítica utiliza datos sintéticos.
- El generador Python evaluado únicamente contempla dos campus.
- No se acredita alimentación automática desde los eventos reales de FastAPI.
- No se comprobó cifrado TLS de MongoDB en INT-03.
- No se verificó cifrado integral en reposo de los volúmenes de integración.
- No se restauraron independientemente los cinco respaldos PostgreSQL.
- Los respaldos lógicos no incluyen una recuperación integral de todos los roles globales.
- No se acredita recuperación completa de todas las instancias.
- No se comprobó integración distribuida de FastAPI.
- No se validaron los flujos completos de Flutter sobre esta infraestructura.
- La revisión independiente permanece pendiente.

### Medidas de control

- Separación de bases históricas y bases de integración.
- Respaldos preventivos y verificación SHA-256.
- Conservación de configuraciones originales.
- Restricciones de fragmentación.
- Identificadores deterministas para datos de prueba.
- Verificaciones positivas y negativas.
- Principio de mínimo privilegio.
- Autenticación SCRAM-SHA-256.
- Validación de identidad mediante TLS.
- Restricciones específicas de pg_hba.conf.
- Protección de claves privadas.
- Monitoreo puntual de replicación.
- Conciliación mediante conteos y huellas.
- Verificación de índices.
- Restauraciones en bases independientes.
- Propagación y reversión controlada de cambios.
- Reutilización de antecedentes experimentales.
- Registro explícito de limitaciones.
- Coordinación entre responsables de las asignaturas.

### Actividades pendientes de integración

1. Definir conexiones del backend hacia los cuatro nodos PostgreSQL.
2. Implementar enrutamiento de pedidos por campus.
3. Resolver consultas e historiales globales.
4. Conciliar permisos adicionales de registro, responsables, foros e indicadores.
5. Definir la gestión distribuida de usuarios y roles.
6. Definir la distribución de pagos y cargos pendientes.
7. Establecer el tratamiento distribuido de foros.
8. Integrar la administración de menús con su sincronización.
9. Incorporar Campus Sur al generador sintético de Python.
10. Validar FastAPI contra la infraestructura distribuida.
11. Realizar pruebas completas desde Flutter.
12. Completar la revisión independiente de la infraestructura.


### Trazabilidad

- **Issue:** #204.
- **Actividad:** INT-03.
- **Decisión:** DEC-058.
- **Rama:** `feature/int03-consolidacion-ingenieria`.
- **Commit de infraestructura:** `6f4eeb6`.
- **Commit de seguridad, MongoDB y sincronización:** `6d7bae6`.
- **Commit de incorporación de main:** `01c9caf`.
- **Commit documental:** `607fee3`.
- **Commit de evidencias y consolidación documental:** `fab682c`.
- **Pull Request:** [#212](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/212).
- **Comprobaciones de GitHub:** 2/2 satisfactorias.
- **Conflictos con main:** Ninguno.
- **Integración en main:** Pendiente de merge.
- **Scripts técnicos:** 23.
- **Evidencias PNG:** 182.
- **Identificadores de verificación:** P01–P98.
- **Documento técnico:** `docs/ingenieria/consolidacion_ingenieria_int03.md`.
- **Guía técnica:** `database/integracion_int03/README.md`.
- **Scripts PostgreSQL:** `database/integracion_int03/postgresql/`.
- **Scripts MongoDB:** `database/integracion_int03/mongodb/`.
- **Scripts de pruebas:** `database/integracion_int03/pruebas/`.
- **Evidencias:** `docs/ingenieria/evidencias_ingenieria/issue_204/`.
- **Bitácora IA:** `docs/bitacora_ia.md`.
- **Antecedentes:** Actividades DAT desarrolladas durante las entregas anteriores.
- **Revisión independiente:** Pendiente.
- **Integración distribuida con FastAPI:** Pendiente de coordinación con la responsable de Python.
- **Fecha de actualización:** 04/12/2026.



La ejecución utilizó identificadores de verificación hasta P98.
Se recibieron, clasificaron y renombraron 182 evidencias PNG originales, sin duplicados exactos ni archivos descartados.
Las imágenes se organizaron en once bloques experimentales y se incorporaron al repositorio mediante una numeración definitiva consecutiva del 001 al 182.
La clasificación de evidencias se encuentra documentada en el apartado 31 del documento técnico de INT-03.
[Evidencias experimentales del Issue #204](ingenieria/evidencias_ingenieria/issue_204/).


### Conclusión

La decisión adoptada permitió consolidar experimentalmente los componentes PostgreSQL y MongoDB, incorporando el modelo actualizado a la infraestructura distribuida y reutilizando las implementaciones anteriores de Ingeniería de Datos.

Los resultados acreditan fragmentación, reconstrucción lógica, replicación física cifrada, disponibilidad parcial, controles de seguridad, restauración, alimentación analítica y sincronización manual de menús dentro del alcance evaluado.

La infraestructura constituye una base técnica para la integración posterior con Python y Flutter.

La consolidación experimental se considera satisfactoria, sin declarar todavía la finalización de la integración distribuida completa del Proyecto Integrador Cafeterías UAA.

## DEC-059 — Integración de FastAPI con la arquitectura distribuida PostgreSQL mediante enrutamiento por campus

**Fecha:** 04/12/2026.

**Responsable de implementación y validación:** Vanessa Carolina Torres Rojas.

**Actividad:** INT-04.

**Issue:** #215.

**Estado:** Implementada y validada experimentalmente; pendiente de integración en main y revisión independiente.

### Contexto

La actividad INT-03, correspondiente al Issue #204 y DEC-058, permitió consolidar la infraestructura distribuida PostgreSQL y MongoDB del Proyecto Integrador Cafeterías UAA.

La infraestructura relacional dispone de un nodo central N0, tres nodos correspondientes a los campus universitarios y una réplica física de N1.

Sin embargo, el backend Python/FastAPI utilizaba originalmente una configuración PostgreSQL basada en una única instancia, por lo que era necesario adaptar sus conexiones y repositorios para utilizar los fragmentos distribuidos sin eliminar los modos de funcionamiento anteriores.

### Problema identificado

La utilización de una sola conexión PostgreSQL no permite aprovechar directamente la distribución física de los pedidos por campus.

Era necesario resolver:

- La localización del fragmento correspondiente a cada establecimiento.
- La separación de conexiones según nodo y responsabilidad.
- La creación de pedidos en el fragmento correcto.
- La reconstrucción global del historial del usuario.
- La localización y consulta individual de pedidos.
- La actualización de estados en el nodo correspondiente.
- La sincronización de las referencias necesarias para las operaciones.
- La autorización por rol y establecimiento.
- La obtención de indicadores por campus.
- La conservación de los modos anteriores del backend.

### Alternativas consideradas

#### Alternativa A — Mantener una única instancia PostgreSQL

Conservar el funcionamiento original del backend.

Esta alternativa reduce la complejidad de configuración, pero no permite demostrar la integración efectiva de FastAPI con los fragmentos PostgreSQL implementados previamente.

#### Alternativa B — Centralizar todos los pedidos en N0

Utilizar el nodo central como almacenamiento de todas las operaciones transaccionales.

Esta alternativa contradice la fragmentación horizontal por campus definida en Ingeniería de Datos y elimina la distribución física de los pedidos.

#### Alternativa C — Enrutamiento distribuido desde FastAPI

Utilizar N0 como referencia central y directorio de fragmentos, dirigir las operaciones transaccionales hacia N1, N2 o N3 y reconstruir las consultas globales desde los repositorios del backend.

Esta alternativa permite reutilizar los componentes existentes y conservar los contratos REST utilizados por las aplicaciones cliente.

### Decisión adoptada

Se seleccionó la alternativa C.

Se incorporó el modo de configuración `postgres_distribuido` mediante la variable `CATALOGO_DATA_SOURCE`, conservando los modos `demo` y `postgres`.

La resolución del destino de los pedidos utiliza los metadatos de distribución disponibles en N0 y el campus asociado al establecimiento.

Las operaciones transaccionales se ejecutan en el fragmento correspondiente mediante conexiones diferenciadas.

### Distribución de responsabilidades

| Nodo | Puerto local | Base de datos | Responsabilidad |
|---|---:|---|---|
| N0 | 5433 | cafeterias_int_n0 | Catálogo central, autenticación, registro, referencias, responsables, foros y directorio de fragmentos |
| N1 | 5434 | cafeterias_int_n1 | Pedidos de Campus Central |
| N2 | 5435 | cafeterias_int_n2 | Pedidos de Posta Zootécnica |
| N3 | 5436 | cafeterias_int_n3 | Pedidos de Campus Sur |
| N1-R | Sin publicación al host | Réplica física de N1 | Replicación física previamente configurada |

La aplicación no dirige automáticamente operaciones hacia N1-R.

### Arquitectura de integración

```mermaid
flowchart TD
    A[Aplicaciones cliente] --> B[FastAPI]
    B --> C[Dependencias y repositorios distribuidos]
    C --> D[N0 - Catálogo y directorio]
    C --> E[N1 - Campus Central]
    C --> F[N2 - Posta Zootécnica]
    C --> G[N3 - Campus Sur]
    E -. Replicación física .-> H[N1-R]
```

### Implementación técnica

Se adaptaron los siguientes componentes:

- `backend/.env.example`.
- `backend/src/cafeterias_api/dependencies.py`.
- `backend/src/cafeterias_api/repositories/pedidos.py`.
- `backend/src/cafeterias_api/routers/health.py`.
- `backend/src/cafeterias_api/repositories/conexiones_distribuidas.py`.
- `backend/src/cafeterias_api/repositories/administracion_distribuida.py`.
- `backend/src/cafeterias_api/repositories/sincronizacion_distribuida.py`.
- `backend/scripts/verificar_conexiones_int04.py`.

Se prepararon siete scripts complementarios para configurar permisos y autenticación PostgreSQL:

1. `01_permisos_n0.sql`.
2. `02_permisos_fragmentos.sql`.
3. `03_registro_usuarios_n0.sql`.
4. `04_responsables_n0.sql`.
5. `05_foros_n0.sql`.
6. `06_publicaciones_foros_n0.sql`.
7. `07_configurar_hba.ps1`.

Los scripts se encuentran en `database/integracion_int04/postgresql/`.

### Seguridad de las conexiones

Se reutilizó la infraestructura TLS establecida durante INT-03.

Se configuraron conexiones diferenciadas para catálogo, autenticación, escritura, registro, responsables, foros, pedidos, indicadores y sincronización.

Las medidas aplicadas incluyen:

- Autenticación SCRAM-SHA-256.
- Conexiones PostgreSQL mediante TLS.
- Validación de identidad del servidor mediante `verify-full`.
- Separación de cuentas técnicas según responsabilidad.
- Restricciones mediante `pg_hba.conf`.
- Conservación del principio de mínimo privilegio.
- Protección de las contraseñas mediante variables de entorno privadas.
- Utilización de JWT para autenticación de usuarios.
- Exclusión de archivos `.env` privados del repositorio.

Las conexiones evaluadas negociaron TLS 1.3 mediante `TLS_AES_256_GCM_SHA384`.

### Sincronización de referencias

N0 se conserva como origen central de las referencias utilizadas por el backend.

Los repositorios distribuidos preparan las referencias necesarias para realizar operaciones en los fragmentos correspondientes.

Se comprobó experimentalmente la propagación de un usuario registrado mediante FastAPI hacia N1, N2 y N3 durante la creación de pedidos.

La sincronización de referencias no constituye una transacción distribuida global ni garantiza convergencia inmediata de todas las tablas ante modificaciones concurrentes.

### Enrutamiento y reconstrucción de pedidos

La creación de pedidos se realiza en el fragmento correspondiente al campus del establecimiento.

Las consultas globales recuperan los pedidos de los fragmentos N1, N2 y N3 y consolidan los resultados desde el backend.

La consulta individual permite localizar un pedido sin requerir que el cliente conozca su ubicación física.

Las actualizaciones administrativas se dirigen al nodo que contiene el pedido.

Se conservaron los mecanismos existentes de cálculo de importes, validaciones y registro del historial de estados.

### Resultados de conectividad

| Nodo | Conexiones satisfactorias |
|---|---:|
| N0 | 8/8 |
| N1 | 4/4 |
| N2 | 4/4 |
| N3 | 4/4 |
| Total | 20/20 |

Las veinte conexiones utilizaron TLS 1.3.

No se registraron conexiones fallidas en la ejecución final del verificador.

### Resultados de pedidos distribuidos

| Campus | Nodo | Cantidad de pedidos INT-04 | Importe |
|---|---|---:|---:|
| Campus Central | N1 | 1 | 71.00 |
| Posta Zootécnica | N2 | 1 | 100.00 |
| Campus Sur | N3 | 1 | 90.00 |
| Nodo central | N0 | 0 | 0.00 |
| Total | | 3 | 261.00 |

Se verificó la correspondencia entre los identificadores, importes y campus devueltos por FastAPI y los registros almacenados físicamente en PostgreSQL.

Se reconstruyeron los tres pedidos mediante el endpoint de historial global.

También se recuperaron los detalles individuales, cantidades, precios unitarios, subtotales, comentarios e historial inicial.

### Validación de usuarios y roles

Se utilizaron tres cuentas sintéticas:

- Usuario general.
- Administrador general.
- Administrador de establecimiento asignado exclusivamente a Campus Central.

Las cuentas fueron registradas mediante FastAPI.

Los permisos administrativos de prueba se prepararon mediante SQL controlado en N0. Esta preparación no acredita por sí misma el funcionamiento distribuido de los endpoints de asignación y revocación de responsables.

### Matriz de autorización

| Operación | Usuario general | Administrador general | Gestor de Campus Central |
|---|---|---|---|
| Consultar pedidos N1 | 403 | 200 | 200 |
| Consultar indicadores N1 | 403 | 200 | 200 |
| Consultar pedidos N2 | 403 | 200 | 403 |
| Consultar indicadores N2 | 403 | 200 | 403 |
| Consultar pedidos N3 | 403 | 200 | 403 |
| Consultar indicadores N3 | 403 | 200 | 403 |

Se obtuvieron 18/18 resultados coincidentes con los permisos esperados.

### Actualización distribuida de estados

Se utilizaron los tres pedidos creados durante INT-04.

El administrador general realizó la transición:

`PENDIENTE → ACEPTADO`

| Verificación | Resultado |
|---|---:|
| Actualizaciones autorizadas | 3/3 |
| Persistencia en el fragmento correspondiente | 3/3 |
| Conservación de importes | 3/3 |
| Historial con ambos estados | 3/3 |
| Consulta posterior desde el cliente | 3/3 |
| Actualizaciones no autorizadas rechazadas | 3/3 |

Los intentos del usuario general de modificar los estados fueron rechazados mediante HTTP 403.

### Indicadores administrativos

Se consultaron los indicadores de los tres establecimientos mediante la API.

Cada establecimiento presentó dos pedidos durante el periodo evaluado: uno correspondiente a INT-03 y otro correspondiente a INT-04.

Se verificó la autorización diferenciada para consultar estos indicadores.

No se acreditó la generación de productos más vendidos con pedidos entregados, debido a que los pedidos evaluados permanecieron en estados anteriores a ENTREGADO.

### Estado y disponibilidad del backend

Se adaptaron los endpoints `/health` y `/ready` para reconocer el modo distribuido.

La comprobación final reportó:

- `/health`: estado ok, modo postgresql_distribuido y persistencia configurada.
- `/ready`: estado listo, modo postgresql_distribuido y PostgreSQL disponible.

El endpoint `/ready` verifica una conexión representativa de cada nodo primario.

El script de conexiones complementa esta comprobación mediante la validación de las veinte conexiones técnicas.

### Pruebas de regresión

| Indicador | Resultado |
|---|---:|
| Pruebas ejecutadas | 683 |
| Pruebas aprobadas | 683 |
| Pruebas fallidas | 0 |
| Advertencias | 1 |
| Tiempo de ejecución | 23.21 segundos |

La advertencia corresponde a la deprecación relacionada con httpx y Starlette TestClient.

No se modificaron las dependencias del proyecto exclusivamente para eliminar esta advertencia.

### Compatibilidad de configuración

| Modo evaluado | Código HTTP | Resultado |
|---|---:|---|
| demo | 200 | Reconocido |
| postgres | 200 | Reconocido |
| postgres_distribuido | 200 | Reconocido |

La comprobación acredita el reconocimiento de los tres modos mediante `/health`.

No acredita una nueva ejecución funcional completa contra la instancia PostgreSQL original.

### Incidencias identificadas y resueltas

| Incidencia | Descripción | Resolución |
|---|---|---|
| INC-INT04-01 | Fallos iniciales de autenticación PostgreSQL | Configuración de credenciales y habilitación de las cuentas requeridas |
| INC-INT04-02 | Fallo de autenticación de cafeterias_sync en N2 | Restablecimiento de la contraseña y actualización de la configuración privada |
| INC-INT04-03 | Dependencia python-multipart ausente | Instalación en el entorno virtual local |
| INC-INT04-04 | Modo distribuido no reconocido por health y ready | Adaptación de los endpoints |
| INC-INT04-05 | Secreto JWT de longitud insuficiente | Generación local de un secreto de 64 caracteres y reinicio controlado de FastAPI |

Las credenciales reales y los secretos generados no se incluyen en la documentación ni en el repositorio.

### Consecuencias positivas

- Integración efectiva de FastAPI con los cuatro nodos PostgreSQL primarios.
- Reutilización de la infraestructura desarrollada en Ingeniería de Datos.
- Conservación de la fragmentación horizontal por campus.
- Enrutamiento de operaciones desde la capa de repositorios.
- Reconstrucción global del historial de pedidos.
- Sincronización automática de referencias necesarias para las operaciones evaluadas.
- Actualización distribuida de estados.
- Conservación de importes e historial.
- Autorización diferenciada por rol y establecimiento.
- Disponibilidad de indicadores administrativos.
- Conservación de los contratos REST existentes.
- Conservación de los tres modos de configuración.
- Ausencia de fallos en las 683 pruebas de regresión ejecutadas.

### Riesgos y limitaciones

- N0 continúa siendo un punto central de dependencia.
- No se implementó failover automático desde FastAPI.
- Únicamente N1 dispone de una réplica física.
- No existen transacciones distribuidas globales entre los nodos.
- La sincronización utiliza transacciones independientes.
- No se verificó exhaustivamente la resolución de conflictos concurrentes.
- No se acredita consistencia fuerte permanente de todas las referencias.
- Las consultas globales pueden verse afectadas por la indisponibilidad de un fragmento.
- No se ejecutaron pruebas específicas de interrupción de nodos desde FastAPI durante INT-04.
- No se verificaron todos los endpoints de administración de productos, foros y responsables en modo distribuido.
- No se comprobó exhaustivamente la propagación de revocaciones de permisos.
- No se realizó una nueva prueba funcional completa del PostgreSQL original.
- No se evaluó nuevamente la integración con MongoDB.
- No se realizó la validación extremo a extremo desde Flutter sobre esta configuración.
- FastAPI se ejecutó localmente mediante Uvicorn.
- El cifrado PostgreSQL no implica que el transporte HTTP entre el cliente y FastAPI esté cifrado.
- La infraestructura corresponde a un laboratorio académico local.
- La revisión independiente y las comprobaciones de CI del PR permanecen pendientes.

### Medidas de control

- Utilización de datos exclusivamente sintéticos.
- Separación de configuraciones locales y distribuidas.
- Protección de credenciales y secretos.
- Reutilización de certificados y validación TLS.
- Separación de cuentas técnicas.
- Validaciones positivas y negativas de autorización.
- Verificación de ubicación física mediante consultas SQL.
- Conciliación de importes entre API y PostgreSQL.
- Conservación de los registros anteriores de INT-03.
- Pruebas automatizadas de regresión.
- Registro de incidencias y limitaciones.
- Clasificación y revisión preliminar de evidencias.
- Revisión por las integrantes responsables de Python y Flutter antes de la integración definitiva.

### Evidencias

Se recibieron 52 capturas originales, de las cuales se seleccionaron 50 para incorporarlas al repositorio.

Las capturas 15 y 17 fueron excluidas debido a su contenido de configuración privada.

Se identificaron dos evidencias complementarias correspondientes a las pruebas de regresión y compatibilidad de configuración.

La incorporación definitiva de estas dos capturas deberá verificarse antes del cierre documental.

[Evidencias experimentales de INT-04](integracion/evidencias/int04/).

### Trazabilidad

- **Actividad:** INT-04.
- **Issue:** #215.
- **Decisión:** DEC-059.
- **Antecedente principal:** INT-03, Issue #204, PR #212 y DEC-058.
- **Rama:** `feature/int04-integracion-postgresql-distribuido`.
- **Archivos técnicos nuevos o modificados:** 15.
- **Conexiones PostgreSQL verificadas:** 20/20.
- **Pedidos distribuidos creados:** 3.
- **Importe conciliado:** 261.00.
- **Comprobaciones administrativas:** 18/18.
- **Pruebas Python aprobadas:** 683.
- **Evidencias PNG incorporadas:** 50 confirmadas.
- **Evidencias complementarias:** 2 pendientes de confirmación.
- **Documento técnico:** `docs/integracion/integracion_postgresql_distribuido_int04.md`.
- **Guía de reproducción:** `database/integracion_int04/postgresql/README.md`.
- **Scripts PostgreSQL:** `database/integracion_int04/postgresql/`.
- **Evidencias:** `docs/integracion/evidencias/int04/`.
- **Bitácora IA:** `docs/bitacora_ia.md`.
- **Commit:** Pendiente.
- **Pull Request:** #223.
- **Integración en main:** Pendiente.
- **Revisión independiente:** Pendiente.

### Conclusión

La decisión adoptada permitió integrar experimentalmente el backend Python/FastAPI con la arquitectura distribuida PostgreSQL consolidada durante INT-03.

Los resultados acreditan conectividad cifrada, enrutamiento por campus, creación distribuida de pedidos, reconstrucción global, sincronización de usuarios, autorización diferenciada, consulta de indicadores y actualización de estados dentro del alcance evaluado.

Las 683 pruebas de regresión aprobadas respaldan la conservación de las funcionalidades existentes cubiertas por dichas pruebas.

INT-04 constituye un avance satisfactorio en la integración de Ingeniería de Datos, Python y Seguridad, sin declarar todavía la finalización de la integración completa con Flutter y MongoDB ni la disponibilidad de una infraestructura de producción.

### Actualización de validación complementaria

Se incorporaron los cambios recientes de main y se resolvió el conflicto de la bitácora IA conservando las aportaciones del equipo.

Resultados adicionales:

- 709 pruebas de regresión aprobadas antes de las correcciones de Ruff.
- Análisis estático Ruff sin errores.
- Sincronización automática de precios y disponibilidad desde N0 hacia N1.
- Pedido de $79.00 correctamente calculado y almacenado.
- Rechazo de productos no disponibles mediante HTTP 409.
- Idempotencia comprobada mediante tres solicitudes consecutivas y comparación de cantidades de registros.
- Restauración del precio y disponibilidad originales.
- Inventario actualizado a 60 evidencias PNG.

Se mantienen las limitaciones relativas a recuperación ante indisponibilidad, reintentos automáticos, conciliación de fallos parciales y pruebas específicas de enrutamiento inválido.

La validación realizada respalda el funcionamiento de la integración distribuida dentro de los escenarios comprobados.

## DEC-060 — Carga integral y enriquecimiento de datos sintéticos sobre PostgreSQL distribuido

### Información general

- **Fecha:** 04–05/12/2026.
- **Responsable:** Vanessa Carolina Torres Rojas (@carii-tr).
- **Actividad:** INT-06.
- **Issue:** #226.
- **Materia principal:** Ingeniería de Datos I.
- **Materias relacionadas:** Programación en Python, Programación de Dispositivos Móviles y Seguridad en Sistemas de Cómputo.
- **Rama:** `feature/int06-carga-datos-demostracion`.
- **Estado:** Implementada y validada dentro del alcance comprobado; pendiente de integración en main.
- **Antecedentes:** DEC-058, DEC-059, INT-03, INT-04 y PR #225.

### Contexto

La infraestructura distribuida de PostgreSQL desarrollada durante las actividades de Ingeniería de Datos y consolidada mediante INT-03 fue integrada con FastAPI durante INT-04.

Sin embargo, las bases de datos contenían principalmente información experimental utilizada para comprobar funcionalidades específicas.

La demostración final requería un catálogo universitario suficientemente representativo, cuentas de los diferentes perfiles, pedidos históricos, publicaciones e indicadores que permitieran visualizar y operar las funcionalidades integradas.

También se estableció que las cuatro materias utilizarían el equipo local de la responsable de Ingeniería de Datos como entorno principal de demostración.

### Problema

Se identificó la necesidad de poblar el entorno distribuido sin:

- Eliminar los registros experimentales existentes.
- Modificar innecesariamente el modelo relacional.
- Alterar las restricciones de integridad y fragmentación.
- Introducir información personal real.
- Realizar operaciones financieras reales.
- Afectar las configuraciones de conexión establecidas.
- Introducir escrituras directas en la réplica física.
- Depender de cargas manuales difíciles de reproducir.

### Alternativas consideradas

#### Alternativa A — Conservar únicamente los registros experimentales

Utilizar los registros existentes para demostrar las funcionalidades del proyecto.

Esta alternativa evita cargas adicionales, pero proporciona una representación limitada del catálogo, historial, administración y actividad de los foros.

#### Alternativa B — Generar una base independiente de demostración

Crear una nueva base de datos centralizada con información sintética.

Esta alternativa facilita el aislamiento de los datos experimentales, pero no permite demostrar directamente la arquitectura distribuida consolidada durante INT-03 e INT-04.

También requiere configuraciones adicionales y puede generar diferencias respecto al entorno de integración.

#### Alternativa C — Carga sintética reproducible sobre la infraestructura distribuida existente

Incorporar información sintética mediante scripts independientes, conservando las relaciones y configuraciones existentes.

Esta alternativa permite verificar la fragmentación, sincronización de referencias, replicación física y comunicación con FastAPI y Flutter sobre el mismo entorno utilizado para la integración.

### Decisión adoptada

Se seleccionó la alternativa C.

Se decidió implementar una carga sintética organizada por etapas sobre N0, N1, N2 y N3.

La réplica física N1-R recibe las modificaciones exclusivamente mediante el mecanismo de replicación de PostgreSQL.

Los registros sintéticos se generan mediante identificadores reproducibles, mecanismos de validación y comprobaciones posteriores a la carga.

Se conserva N0 como origen central de las referencias y se mantiene la distribución transaccional por campus.

### Organización de la implementación

| Etapa | Actividad |
|---|---|
| P0 | Preparación y respaldos iniciales |
| P1 | Carga de catálogo e imágenes |
| P2 | Usuarios, roles y gestores |
| P3 | Pedidos y registros transaccionales |
| P4 | Foros y publicaciones |
| P5 | Verificación integral y sincronización |
| P6 | Validación mediante FastAPI |
| P7 | Validación mediante Flutter |
| P8 | Enriquecimiento del catálogo |
| P9 | Respaldos finales |

### Distribución de responsabilidades

| Nodo | Responsabilidad |
|---|---|
| N0 | Referencias centrales, autenticación, autorización y publicaciones |
| N1 | Transacciones de Campus Central |
| N2 | Transacciones de Posta Zootécnica |
| N3 | Transacciones de Campus Sur |
| N1-R | Réplica física de N1 |

No se modificó la arquitectura de enrutamiento establecida mediante DEC-059.

### Implementación técnica

Se incorporaron siete scripts independientes:

1. `01_catalogo.sql`.
2. `02_cargar_usuarios.py`.
3. `03_cargar_pedidos.py`.
4. `04_cargar_foros.py`.
5. `05_verificar_integracion.py`.
6. `06_sincronizar_referencias.py`.
7. `07_mejorar_catalogo.py`.

Los archivos se encuentran en:

`database/integracion_int06/`

También se realizaron modificaciones puntuales en el backend para admitir cinco imágenes PNG de demostración, incluirlas como recursos del paquete y declarar la dependencia python-dotenv.

No se introdujeron modificaciones funcionales en el código de Flutter durante INT-06.

### Criterios de generación

- Datos exclusivamente sintéticos.
- Correos de demostración bajo el dominio reservado `example.invalid`.
- Identificadores reproducibles.
- Conservación de referencias experimentales necesarias.
- Un gestor válido por establecimiento.
- Un administrador general.
- Pedidos distribuidos según el campus del establecimiento.
- Métodos de pago efectivo y tarjeta simulada.
- Historial de pedidos coherente con los estados generados.
- Publicaciones almacenadas exclusivamente en N0.
- Imágenes base correspondientes a tipos de productos.
- Descripciones, ingredientes y alérgenos identificados como información ficticia.
- Ausencia de operaciones financieras reales.

### Resultados del catálogo

| Elemento | Cantidad |
|---|---:|
| Campus | 3 |
| Cafeterías | 8 |
| Establecimientos | 34 |
| Categorías | 22 |
| Productos | 602 |
| Opciones de menú | 706 |

### Resultados de usuarios y roles

| Elemento | Cantidad |
|---|---:|
| Usuarios totales | 299 |
| Clientes sintéticos generados | 260 |
| Gestores | 34 |
| Administrador general | 1 |
| Asignaciones de roles | 331 |
| Asignaciones a establecimientos | 34 |

Las cantidades de usuarios incluyen registros experimentales previos.

Los roles pueden coexistir dentro de una misma cuenta.

### Resultados transaccionales

| Registro | N1 | N2 | N3 | Total |
|---|---:|---:|---:|---:|
| Pedidos | 2300 | 350 | 350 | 3000 |
| Detalles | 5784 | 879 | 890 | 7553 |
| Historial | 10709 | 1625 | 1605 | 13939 |
| Pagos simulados | 2300 | 350 | 350 | 3000 |
| Cargos pendientes | 99 | 10 | 11 | 120 |

El importe acumulado de los pedidos sintéticos fue de $498,059.50 MXN.

N0 permaneció sin pedidos.

Los importes no representan ventas ni ingresos reales.

### Resultados de publicaciones

| Elemento | Cantidad |
|---|---:|
| Foros de establecimientos | 34 |
| Foro general | 1 |
| Preguntas | 200 |
| Respuestas | 350 |

Las publicaciones permanecen centralizadas en N0.

### Sincronización de referencias

Durante la validación se identificaron diferencias en asignaciones de roles y fechas de registro correspondientes a cuentas experimentales.

Se decidió utilizar N0 como referencia central para resolver estas discrepancias.

Se conservaron los identificadores, contraseñas, pedidos y registros históricos existentes.

La sincronización se incorporó a un script independiente que permite reproducir las correcciones sin modificar referencias ajenas a su alcance.

La equivalencia evaluada excluye los campos que pueden diferir intencionalmente entre nodos, como hashes de autenticación, fechas de asignación y UUID locales de foros.

No se garantiza consistencia fuerte permanente ni atomicidad global entre los cuatro nodos.

### Enriquecimiento del catálogo

Durante la validación visual se identificó la necesidad de mejorar las descripciones, ingredientes y alérgenos inicialmente genéricos.

Se decidió enriquecer los 602 productos mediante un script complementario que modifica exclusivamente estos campos.

Se conservaron:

- Identificadores.
- Nombres.
- Categorías.
- Imágenes.
- Precios.
- Disponibilidad.
- Pedidos y registros transaccionales.

Las recetas incorporadas son ficticias y no están verificadas para consumo real.

No se incorporaron valores nutrimentales cuantitativos porque el modelo utilizado no cuenta con campos específicos para ellos.

### Validación de integridad

Se comprobaron satisfactoriamente:

- Cantidades de registros.
- Equivalencia de referencias comparadas.
- Distribución de pedidos por campus.
- Conciliación de importes.
- Correspondencia de productos y establecimientos.
- Coherencia de estados e historial.
- Coherencia de pagos y cargos pendientes.
- Ámbito y fechas de las publicaciones.
- Cobertura global de las 20 tablas del modelo relacional.
- Comparación de las 20 tablas entre N1 y N1-R.
- Ausencia de duplicados tras repetir las cargas de pedidos y publicaciones.

El resultado final del verificador fue:

```text
RESULTADO: P5 VERIFICACION DE LECTURA COMPLETADA SIN ERRORES
```

### Validación mediante FastAPI

Se comprobó:

- Disponibilidad del modo PostgreSQL distribuido.
- Recuperación de los tres campus y su catálogo.
- Recuperación de las 706 opciones de menú.
- Servicio HTTP de las cinco imágenes PNG.
- Autenticación de los tres tipos de usuarios.
- Consulta del historial y detalle de pedidos.
- Recuperación de las 550 publicaciones.
- Consulta de indicadores administrativos.
- Rechazo de un cliente no autorizado mediante HTTP 403.
- Codificación UTF-8 del perfil evaluado.

Se aprobaron 17 pruebas automatizadas relacionadas con imágenes, sin fallos y con una advertencia de deprecación.

La incorporación de python-dotenv permitió reproducir el arranque utilizando la configuración privada del entorno.

### Validación mediante Flutter

Se comprobaron los principales flujos visuales del catálogo, autenticación, pedidos, foros, administración e indicadores.

Se registró un pedido adicional desde Flutter con las siguientes características:

| Campo | Valor |
|---|---|
| Identificador | ca6f4bf7-7b8c-4992-ae17-936dabe37465 |
| Establecimiento | Jugos Naturales Sol |
| Producto | Agua mineral 600 ml |
| Cantidad | 1 |
| Total | $22.00 MXN |
| Método de pago | EFECTIVO |
| Estado inicial | PENDIENTE |
| Fragmento | N1 |

Se comprobó la persistencia del encabezado, detalle e historial en N1 y su presencia en N1-R.

El pedido adicional se conservó como evidencia del flujo de integración.

```mermaid
flowchart TD
    F[Flutter] --> A[FastAPI]
    A --> N1[PostgreSQL N1]
    N1 --> NR[Réplica física N1-R]
```

### Respaldos y conservación

Se generaron respaldos de los cuatro nodos principales antes y después de la carga.

Los respaldos finales presentaron un tamaño acumulado de 1816150 bytes.

Se comprobó la lectura de sus índices mediante `pg_restore -l` y se generaron hashes SHA-256.

Los respaldos permanecen fuera del repositorio debido a su contenido interno y de autenticación.

La comprobación realizada no constituye una prueba completa de restauración.

### Consecuencias positivas

- Catálogo universitario representativo para la demostración.
- Reutilización de la infraestructura distribuida existente.
- Conservación de la fragmentación transaccional.
- Disponibilidad de cuentas para los tres perfiles de usuario.
- Existencia de pedidos históricos y publicaciones.
- Disponibilidad de información para indicadores administrativos.
- Validación funcional de la comunicación entre Flutter, FastAPI y PostgreSQL.
- Conservación de identificadores, precios y relaciones durante el enriquecimiento del catálogo.
- Replicación física de los datos evaluados.
- Scripts independientes para reproducir las actividades.
- Respaldos finales disponibles en el equipo de demostración.
- Documentación de resultados, incidencias y limitaciones.

### Riesgos y limitaciones

- Los scripts requieren la infraestructura previamente configurada de INT-04.
- La reconstrucción completa desde un entorno vacío no fue ejecutada.
- Las cargas utilizan transacciones independientes por nodo.
- No se comprobó la idempotencia completa de catálogo y usuarios.
- Los escenarios de liquidación y anulación de cargos no fueron ejecutados.
- No se realizó una restauración completa de los respaldos finales.
- No se respaldaron los roles globales de PostgreSQL durante esta etapa.
- Las recetas y los alérgenos son información ficticia no apta para decisiones alimentarias reales.
- No se incorporaron valores nutrimentales cuantitativos.
- La imagen en el detalle de producto presenta una incidencia visual pendiente de revisión.
- No existe evidencia visual específica de navegación interior en los otros dos campus, aunque sus catálogos fueron comprobados mediante FastAPI.
- La autenticación y el rechazo HTTP 403 comprobados no constituyen una validación integral de Seguridad.
- No se verificaron exhaustivamente todas las operaciones administrativas.
- La automatización del arranque y recuperación de las cuatro materias permanece pendiente.
- La revisión independiente y las comprobaciones de CI del PR permanecen pendientes.

### Medidas de control

- Respaldos iniciales y finales.
- Identificadores reproducibles.
- Verificaciones previas y posteriores a la carga.
- Conservación de referencias experimentales.
- Sincronización controlada desde N0.
- Validaciones de integridad y conciliación.
- Comprobación de replicación física.
- Pruebas funcionales positivas y negativas.
- Protección de contraseñas mediante hashes Argon2id.
- Exclusión de configuraciones privadas y respaldos del repositorio.
- Exclusión preventiva de capturas de introducción de contraseñas.
- Identificación expresa de información sintética.
- Documentación de incidencias y limitaciones.
- Solicitud de revisión a las responsables de Python y Flutter antes de la integración definitiva.

### Evidencias

Se recibieron 114 capturas originales en el paquete definitivo.

Se conservaron 109 capturas PNG correspondientes a las etapas P0–P9 y se excluyeron cinco capturas de diálogos de autenticación.

Se comprobó mediante SHA-256 la ausencia de duplicados exactos entre las evidencias incorporadas.

La revisión visual no constituye una auditoría exhaustiva de secretos.

[Consultar índice de evidencias de INT-06](integracion/evidencias/int06/INDICE_EVIDENCIAS.md).

### Trazabilidad

- **Actividad:** INT-06.
- **Issue:** #226.
- **Decisión:** DEC-060.
- **Responsable:** @carii-tr.
- **Rama:** `feature/int06-carga-datos-demostracion`.
- **Antecedentes:** INT-03, INT-04, DEC-058, DEC-059, PR #212, PR #223 y PR #225.
- **Scripts de implementación:** 7.
- **Productos:** 602.
- **Usuarios totales:** 299.
- **Pedidos sintéticos:** 3000.
- **Publicaciones sintéticas:** 550.
- **Pruebas automatizadas de imágenes:** 17/17 satisfactorias.
- **Pedido adicional registrado desde Flutter:** 1.
- **Tablas del modelo pobladas globalmente:** 20.
- **Tablas comparadas entre N1 y N1-R:** 20.
- **Respaldos finales:** 4.
- **Evidencias PNG:** 109.
- **Documento técnico:** `docs/integracion/carga_datos_demostracion_int06.md`.
- **Guía de reproducción:** `database/integracion_int06/README.md`.
- **Scripts:** `database/integracion_int06/`.
- **Evidencias:** `docs/integracion/evidencias/int06/`.
- **Bitácora de IA:** `docs/bitacora_ia.md`.
- **Commits principales:** `e3b75c1`, `bc967b7`, `5db3c73`, `39e6892` y `c7b1327`.
- **Pull Request:** #236.
- **Revisores asignados:** @valerroska y @vabersal05.
- **Integración en main:** Pendiente de merge del PR #236.

### Actividades posteriores

Se decidió separar la carga de datos sintéticos de la automatización del arranque del proyecto.
La preparación de scripts para iniciar, verificar, detener y recuperar la infraestructura completa se gestionará mediante una integración independiente.
Los siguientes issues de integración podrán actualizar dichos scripts conforme se incorporen servicios, dependencias y configuraciones.
También deberá verificarse la integración completa de Seguridad con Ingeniería de Datos, Python y Flutter.
La demostración final se realizará desde el equipo local designado, procurando conservar los datos y configuraciones comprobados.

### Conclusión

La decisión adoptada permitió preparar un conjunto de datos sintéticos representativo sobre la infraestructura PostgreSQL distribuida existente.
Los resultados respaldan la integridad de la carga, la fragmentación por campus, la sincronización de referencias, la replicación física y los principales flujos de integración mediante FastAPI y Flutter.
La implementación de INT-06 se considera satisfactoria dentro del alcance comprobado, sin declarar como ejecutadas las pruebas complementarias pendientes ni la integración completa de las cuatro materias.

## Actualización de cierre Python — 05/12/2026

Seguimiento de DEC-036, DEC-044 y DEC-059 (sin crear una decisión nueva): se conserva la analítica documental sintética independiente de las transacciones, el volumen nombrado para imágenes y la distinción entre verificación local y distribuida. La evidencia del 05/12/2026 acredita 100 000 eventos contrastados con pandas, HTTP 200 de una imagen antes y después de recrear la API y 718 pruebas sobre main `b134dc0`. No se amplía el alcance ni se modifican nodos. El equipo debe confirmar cualquier cambio futuro de diseño. Referencia: [cierre final Python](python/cierre_final_python.md), Issue #210.

## DEC-062 — Integración transversal de Seguridad en el entorno distribuido

- **Fecha:** 05/12/2026.
- **Responsable:** Vanessa Carolina Torres Rojas.
- **Actividad:** INT-08.
- **Issue:** #242.
- **Estado:** Implementación integrada en main; conciliación con INT-07 realizada y arranque seguro validado localmente.
- **Antecedentes:** DEC-058, DEC-059, DEC-060 e INT-07 (DEC-061).

### Decisión

Adoptar una arquitectura de exposición local restringida, conexiones TLS verificadas, autenticación SSH mediante llaves Ed25519 y reutilización no destructiva de la infraestructura distribuida.
Mantener una instancia SSH independiente, un túnel con destinos restringidos, un puente autorizado entre WSL2 y FastAPI y MongoDB con requireTLS, conservando los volúmenes y datos existentes.

### Alternativas descartadas

- Exponer indiscriminadamente los servicios en todas las interfaces.
- Desactivar TLS para resolver incompatibilidades.
- Eliminar volúmenes o repetir cargas sintéticas.
- Sustituir configuraciones privadas existentes sin verificación.

### Resultados

- 24/24 comprobaciones de permisos SQL satisfactorias.
- Comunicación HTTPS entre Flutter Web y FastAPI.
- Replicación PostgreSQL mediante TLS.
- MongoDB requireTLS con 100 000 eventos analíticos conservados.
- Autenticación SSH y restricciones de túnel comprobadas.
- Auditoría de eventos y captura de tráfico real.
- Suricata 7.0.17: una alerta esperada y cero alertas del control negativo.
- 13/13 scripts iniciales sin errores de sintaxis.
- Compilación Python y Ruff satisfactorios.
- Validación integral local: 12/12 controles satisfactorios.
- 14 scripts y 42 evidencias PNG incorporadas.

### Consecuencias y limitaciones

Se requiere gestionar certificados locales, configuraciones privadas y cambios de direccionamiento WSL2.

Los clientes históricos de MongoDB pueden requerir adaptación a TLS. El arranque seguro definitivo deberá exigir la CA correspondiente.

La validación no acredita monitoreo IDS continuo, NFLOG integrado, bloqueo desde dispositivos externos, restauración del respaldo generado ni el ciclo automatizado de INT-07.

### Trazabilidad

- Rama: feature/int08-integracion-seguridad.
- Documento: docs/integracion/integracion_seguridad_int08.md.
- Scripts: scripts/integracion/int08/.
- Evidencias: docs/integracion/evidencias/int08/.
- Pull Request: pendiente de creación.
- Revisores previstos: @vabersal05 y @valerroska.

## DEC-061 — Automatización no destructiva del arranque integrado y modalidades de FastAPI

- **Fecha:** 2026-12-05.
- **Responsable(s):** Valeria Bernal Salcedo; coordinación de validación con Vanessa Carolina Torres Rojas.
- **Estado:** Propuesta implementada; pruebas locales satisfactorias; aceptación del equipo y validación distribuida pendientes.

### Contexto

INT-03, INT-04 e INT-06 dejaron infraestructura PostgreSQL distribuida, MongoDB y datos sintéticos preparados en el equipo de demostración.

Se requiere operar ese entorno sin volver a inicializarlo. El equipo Python posee un entorno local distinto y Docker FastAPI comprobado.

### Alternativas consideradas

1. **Arranque manual independiente de cada servicio:** flexible, pero propenso a omisiones, selección de modo incorrecto y duplicación de procesos.

2. **Compose único que cree o reconstruya toda la infraestructura:** facilita instalaciones nuevas, pero puede interferir con volúmenes, configuraciones y bases existentes; no corresponde al arranque habitual de la demostración.

3. **Scripts de operación sobre infraestructura previamente preparada:** incorpora diagnóstico, registro de identidad y dos modalidades de FastAPI. Conserva los recursos y separa preparación de operación, a cambio de mantener comprobaciones y coordinación del entorno.

### Decisión tomada

Implementar la tercera alternativa, utilizando scripts de operación sobre la infraestructura previamente preparada.

Se establecen las siguientes condiciones:

- Uvicorn permanece como opción predeterminada (puerto 8000).
- Docker distribuido es opcional (puerto 8002) y reutiliza la red existente con nombres internos de los nodos y TLS `verify-full`.
- Flutter utiliza `URL_API` y el puerto 8081.
- La configuración privada Docker se deriva de `.env.int04` sin modificarlo y sin publicar secretos.
- Las imágenes se montan desde el directorio existente del entorno de demostración, manteniendo independiente el volumen del Docker local.
- Los contenedores de datos existentes se inician por identidad, sin recrearlos.
- La API Docker dedicada puede crearse sin recreación automática.
- La detención conserva los recursos preexistentes y exige el cierre ordenado de aplicaciones locales y la ausencia de clientes externos.

### Justificación con datos del sistema

La infraestructura existente está conformada por:

- Cuatro nodos primarios PostgreSQL.
- Una réplica física.
- MongoDB.
- 20 conexiones técnicas de INT-04 más el alias central.

### Resultados de validación

El laboratorio local permitió comprobar:

- 5/5 recursos PNG.
- Respuesta HTTP 200 para una imagen WebP antes y después de la recreación.
- Conexión autenticada a MongoDB.
- Sintaxis correcta de siete scripts PowerShell.
- Cancelación segura con código de salida 1.
- Detención sin registro con código de salida 0.
- Validación estructural satisfactoria de Compose distribuido.
- Pruebas ficticias satisfactorias del generador de configuración.
- Python CI satisfactorio para el commit `b0b3fbf`.

No se ha acreditado el arranque distribuido completo.

### Consecuencias y beneficios

- Reducción del número de pasos manuales.
- Conservación de la infraestructura previamente poblada.
- Separación entre la preparación inicial y la operación habitual del entorno.

### Riesgos y limitaciones

- La operación depende de contenedores, volúmenes, autoridades certificadoras (CA), rutas y credenciales existentes.
- El mecanismo no instala un entorno vacío.
- El montaje compartido de imágenes y la red requieren comprobación efectiva en el equipo de demostración.
- Un estado pendiente o una configuración incompatible exige conciliación manual.
- El registro local no protege frente a cambios externos.
- Los tiempos de espera no interrumpen necesariamente llamadas bloqueadas.
- El mecanismo no implementa failover, restauración automática ni los controles transversales de INT-08.

### Medidas de control

- Verificaciones previas (preflight) antes de iniciar.
- Comprobación de montajes e identidad de los recursos.
- Utilización de consultas de lectura.
- Conservación de los mecanismos TLS y SCRAM existentes.
- Hardening de la API Docker.
- Exclusión de secretos del repositorio.
- No detener recursos ajenos.
- No ejecutar cargas, migraciones, promociones ni limpieza de volúmenes.
- Conservar el respaldo existente.
- Coordinar las pruebas positivas de detención.

### Trazabilidad

- **Actividad:** INT-07.
- **Issue:** #240.
- **Decisión:** DEC-061.
- **Pull Request:** #243 (abierto).
- **Rama:** `feature/int07-arranque-proyecto`.
- **Commits principales:** `116dd10`, `151dbdd`, `9369756` y `b0b3fbf`.
- **Documento técnico:** [Informe INT-07](integracion/arranque_proyecto_int07.md).
- **Guía de ejecución:** [README de arranque](../scripts/arranque/README.md).
- **Decisiones relacionadas:** DEC-058, DEC-059 y DEC-060.
- **Actividad relacionada:** INT-08, Issue #242.