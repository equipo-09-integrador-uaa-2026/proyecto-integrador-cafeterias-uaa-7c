# SEG-03, SEG-04, SEG-32 y GEN-29: Riesgos de confidencialidad e integridad y marco legal

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA

**Materia:** Seguridad en Sistemas de Cómputo I

**Entrega:** Segunda (18/11/2026); actualización para la entrega final (04/12/2026)

**Responsable de la actividad:** Valeria Paola Chávez Flores

**Issues:** #52 (análisis original) y #221 (actualización)

**Estado:** Análisis actualizado con los controles implementados después de la segunda entrega; revisión del equipo solicitada en el PR de la actualización.

## 1. Alcance y método

Se analizan los riesgos de **confidencialidad (C)** e **integridad (I)** de los activos identificados en el inventario SEG-01 (`docs/seguridad/seg01_inventario_activos.md`). La disponibilidad (D) se analiza en SEG-05 y los riesgos por uso de IA en SEG-06.

Se usa la misma escala del inventario: **A = Alta, M = Media, B = Baja**. Cada riesgo se evalúa con:

- **Probabilidad:** qué tan posible es que ocurra con los controles actuales.
- **Impacto:** qué tan grave sería el daño si ocurre.

El **nivel de riesgo** combina ambos:

| Probabilidad \ Impacto | B | M | A |
|---|---|---|---|
| **B** | B | B | M |
| **M** | B | M | A |
| **A** | M | A | A |

Se evalúan por separado porque un riesgo muy grave puede ser poco probable si ya tiene controles, y uno poco grave puede ocurrir con frecuencia; separar ambos criterios permite decidir qué atender primero. El **impacto** se basa en la clasificación C/I que SEG-01 asignó a los activos afectados, y la **probabilidad** en el estado actual de los controles: un control pendiente aumenta la probabilidad y uno implementado la reduce.

Al igual que el inventario, la evaluación considera el sistema integrado previsto. Actualmente el proyecto solo utiliza datos sintéticos.

**Actualización del 04/12/2026:** se revisaron los estados de los controles con base en las actividades de Seguridad y Programación en Python posteriores a la segunda entrega (SEG-08, SEG-09, SEG-10, SEG-11, SEG-14, SEG-15 y SEG-29) y en el código de registro de pedidos de la API. Cuando un control quedó implementado y validado, se redujo la probabilidad y, en consecuencia, el nivel del riesgo. Las validaciones se realizaron en entornos locales de desarrollo; el despliegue en el entorno compartido no forma parte de esta evaluación.

## 2. SEG-03: Matriz de confidencialidad

| ID | Riesgo | Activos (SEG-01) | Probabilidad | Impacto | Nivel | Controles | Estado del control |
|---|---|---|---|---|---|---|---|
| C-01 | Exposición de nombre, correo, pedidos o historial a personas no autorizadas | ACT-02, ACT-03, ACT-14 | B | A | M | Autenticación con JWT, roles, mínima recolección de datos, acceso solo a registros propios | Implementado y validado localmente (SEG-14, SEG-15) |
| C-02 | Robo de contraseñas | ACT-03, ACT-14 | B | A | M | Contraseñas guardadas como hash Argon2id; límite de intentos de inicio de sesión; datos de prueba ficticios | Implementado (SEG-14) |
| C-03 | Intercepción del tráfico entre la app y la API | ACT-01, ACT-02 | M | A | A | HTTPS con TLS | Validado en local y en Flutter Web con la API (SEG-08); pendiente en Android, Windows y el entorno compartido |
| C-04 | Acceso remoto inseguro a servidores y nodos | ACT-04, ACT-05, ACT-08, ACT-11 | M | A | A | SSH solo con llaves; túnel SSH; firewall y ACL | SSH y túnel probados (SEG-09, SEG-10); firewall validado en laboratorio (SEG-11); pendiente aplicarlo en los nodos definitivos |
| C-05 | Publicación de secretos en el repositorio | ACT-07, ACT-08 | B | A | M | `.gitignore`, `.env.example`, revisión del historial | Política documentada y revisión realizada (SEG-22) |
| C-06 | Un responsable consulta datos de otro establecimiento | ACT-02, ACT-14 | B | A | M | Autorización por establecimiento validada en la API | Implementado y validado localmente (SEG-15) |
| C-07 | Compartir datos o secretos con herramientas de IA | ACT-08, ACT-14 | B | A | M | Carta de acuerdo de IA; datos sintéticos | Ver análisis detallado en SEG-06 |

### Justificación

- **C-01:** ACT-14 tiene confidencialidad Alta en SEG-01, por lo que su exposición tendría impacto Alto. La API ya exige autenticación con JWT (SEG-14), consulta los permisos vigentes en PostgreSQL y solo devuelve a cada usuario sus propios pedidos; SEG-15 comprobó estos controles con pruebas automatizadas y solicitudes reales. Por eso la probabilidad baja de Media a Baja.
- **C-02:** El impacto es Alto porque una contraseña robada permitiría suplantar cuentas. La probabilidad es Baja porque se guarda solo el hash Argon2id, el inicio de sesión limita los intentos y los scripts de prueba usan valores ficticios.
- **C-03:** Sin cifrado, cualquier persona en la misma red podría leer credenciales y pedidos. HTTPS ya se validó en local y la app Flutter Web consumió la API por HTTPS sin desactivar la validación del certificado (SEG-08, sección 11.6). La probabilidad se mantiene en Media porque falta la prueba en Android, en Windows y en el entorno compartido.
- **C-04:** Las credenciales y llaves (ACT-08) tienen confidencialidad Alta. SSH con llaves y el túnel ya se probaron, y SEG-11 validó una política de firewall de denegación por defecto en un laboratorio aislado. La probabilidad se mantiene en Media porque la política todavía no se aplica en los nodos definitivos.
- **C-05:** La revisión de SEG-22 no encontró secretos en el repositorio ni en su historial, y el `.gitignore` los excluye, por lo que la probabilidad es Baja. El impacto sigue siendo Alto porque un secreto publicado comprometería otros activos.
- **C-06:** SEG-15 validó que un responsable recibe HTTP 403 al operar sobre un establecimiento que no tiene asignado, y que los permisos se revisan otra vez dentro de la transacción. Los pedidos contienen datos personales de clientes, por lo que el impacto sigue siendo Alto, pero la probabilidad baja a Baja.
- **C-07:** La carta de acuerdo prohíbe compartir secretos y datos reales con IA, y el desarrollo usa datos sintéticos, por lo que la probabilidad es Baja. El análisis detallado está en SEG-06.

## 3. SEG-04: Matriz de integridad

| ID | Riesgo | Activos (SEG-01) | Probabilidad | Impacto | Nivel | Controles | Estado del control |
|---|---|---|---|---|---|---|---|
| I-01 | Un responsable modifica productos o precios de otro establecimiento | ACT-02, ACT-03 | B | A | M | Autorización por establecimiento en la API; pruebas de acceso indebido | Implementado y validado localmente (SEG-15) |
| I-02 | Precios inválidos o alterados | ACT-01, ACT-02, ACT-03 | B | M | B | Validación en Flutter y en la API; precios en centavos | Implementado en prototipos (FL-16; validaciones de Python) |
| I-03 | Disponibilidad desactualizada al hacer un pedido | ACT-02, ACT-04, ACT-05 | B | M | B | La API revalida la disponibilidad antes de registrar el pedido | Implementado en la API (registro de pedidos con transacción SERIALIZABLE) |
| I-04 | Pedido duplicado o alterado, o con productos de varios establecimientos | ACT-01, ACT-02, ACT-03, ACT-14 | M | M | M | Regla de un establecimiento por pedido; transacciones; función y trigger de total; protección contra el registro doble del mismo pedido | Implementado en Flutter y en la API para productos repetidos, productos de otro establecimiento y precios; protección contra el registro doble no acreditada |
| I-05 | Inyección SQL o datos maliciosos en formularios y foros | ACT-02, ACT-03 | B | A | M | Entradas validadas, consultas parametrizadas, moderación | Consultas parametrizadas y validación de entradas validadas (SEG-29); moderación de foros no evaluada |
| I-06 | Código o configuración incorrecta sugerida por IA | ACT-07, ACT-10, ACT-12 | M | M | M | Revisión, pruebas automatizadas, auditoría de dependencias, bitácora de IA | Ver análisis detallado en SEG-06 |
| I-07 | Datos inconsistentes por replicación asíncrona o por promover una réplica atrasada | ACT-04, ACT-05 | M | A | A | Postura CAP de consistencia en escrituras críticas; promoción controlada | Promoción manual y resincronización probadas (DAT-16, DAT-18, DAT-33); sin failover automático y con replicación asíncrona |

### Justificación

- **I-01:** La API y la base de datos tienen integridad Alta en SEG-01. SEG-15 validó que un responsable no puede crear, editar ni cambiar el precio o la disponibilidad de productos de otro establecimiento, y que un producto compartido no puede editarse de forma global. Por eso la probabilidad baja a Baja.
- **I-02:** Flutter y la API ya validan el formato y el rango del precio, y los precios se manejan en centavos para evitar errores de redondeo, por lo que la probabilidad es Baja. El impacto es Medio porque el pago se realiza en el mostrador, donde puede corregirse un precio mal publicado.
- **I-03:** Al registrar un pedido, la API vuelve a consultar la disponibilidad de cada producto dentro de la misma transacción SERIALIZABLE y rechaza el pedido si alguno ya no está disponible (`backend/src/cafeterias_api/repositories/pedidos.py`). La probabilidad baja a Baja. El impacto sigue siendo Medio porque el sistema no realiza cobros.
- **I-04:** Este riesgo incluye dos situaciones distintas. La primera, un pedido con productos repetidos, de otro establecimiento o con precios alterados, ya está controlada: además del carrito de Flutter, la API rechaza pedidos vacíos, productos duplicados dentro del mismo pedido y productos que no pertenecen al establecimiento, y toma el precio del menú en la base de datos en lugar del que envía el cliente; el total se calcula con la función y el trigger de PostgreSQL. La segunda, que el mismo pedido se registre dos veces por un doble envío o un reintento de conexión, no se comprobó: las transacciones aseguran que cada pedido se guarde completo, pero no impiden que dos solicitudes iguales creen dos pedidos. Por eso la probabilidad se mantiene en Media. El impacto es Medio porque el sistema no realiza cobros y el establecimiento puede cancelar un pedido repetido.
- **I-05:** Una inyección podría alterar o borrar datos de la base de datos, cuya integridad es Alta. SEG-29 comprobó con pruebas negativas que la API usa consultas parametrizadas y rechaza estructuras inesperadas, sin cambios en el catálogo. La probabilidad baja a Baja; la moderación del contenido de los foros no se evaluó en esa actividad.
- **I-06:** Las pruebas automatizadas, Ruff, Bandit, pip-audit y la revisión de cambios reducen el riesgo, pero el código sugerido por IA puede contener errores difíciles de detectar. El análisis detallado está en SEG-06.
- **I-07:** La replicación de N1 a N1-R es asíncrona: si N1 falla antes de copiar un pedido recién confirmado y se promueve N1-R, ese pedido podría perderse. Por eso DEC-009 prioriza la consistencia en escrituras críticas. DAT-16, DAT-18 y DAT-33 ya probaron la promoción manual de la réplica y la resincronización de los nodos, pero no hay failover automático y la replicación asíncrona no garantiza que no se pierdan datos. Por eso la probabilidad se mantiene en Media y el riesgo en Alto. El impacto es Alto porque afecta pedidos ya confirmados.

## 4. Marco legal

Normas revisadas para el proyecto. La vigencia de las leyes de protección de datos personales se verificó el 04/12/2026 en las fuentes citadas en las referencias.

| Norma | Qué regula | Activos relacionados | Aplicación al proyecto |
|---|---|---|---|
| Ley Federal de Protección de Datos Personales en Posesión de los Particulares (DOF 20/03/2025; última reforma DOF 14/11/2025) | Tratamiento de datos personales por particulares: aviso de privacidad, consentimiento y derechos de las personas titulares. La autoridad es la Secretaría Anticorrupción y Buen Gobierno, que sustituyó al INAI. | ACT-03, ACT-14 | El sistema trataría datos personales (nombre, correo, historial de pedidos y preguntas en foros). Actualmente no aplica en la práctica porque solo se usan datos sintéticos. Si el equipo operara el sistema con personas reales, sería responsable de esos datos y debería contar con aviso de privacidad, obtener el consentimiento, atender los derechos de las personas titulares y aplicar medidas de seguridad. |
| Ley General de Protección de Datos Personales en Posesión de Sujetos Obligados (DOF 20/03/2025; última reforma DOF 14/11/2025) | Tratamiento de datos personales por autoridades y organismos públicos. | ACT-03, ACT-14 | No aplica en esta etapa, porque el proyecto no es un despliegue institucional de la UAA. Sería relevante si la universidad, como institución pública, adoptara el sistema. |
| Ley de Protección de Datos Personales en Posesión de los Sujetos Obligados del Estado de Aguascalientes (POE 16/06/2025; última reforma 12/01/2026) | Tratamiento de datos personales por los sujetos obligados del estado, conforme a la Ley General. | ACT-03, ACT-14 | No aplica en esta etapa por la misma razón. Si la UAA adoptara el sistema, debería revisarse junto con la Ley General. |
| Código Penal Federal, artículos 211 bis 1 a 211 bis 7 | Acceso ilícito a sistemas y equipos de informática. | ACT-02, ACT-04, ACT-05, ACT-13 | Justifica que las pruebas de seguridad se limiten a la infraestructura del equipo y con autorización de cada integrante, incluidos los equipos personales (ACT-13). No deben realizarse pruebas sobre sistemas de la UAA ni de terceros. Las actividades SEG-11, SEG-15 y SEG-29 respetaron esta regla al trabajar en laboratorios locales. |
| Ley Federal del Derecho de Autor | Protección de programas de cómputo y uso de licencias. | ACT-01, ACT-02, ACT-07 | El código del proyecto es obra del equipo. Las herramientas principales usan licencias de código abierto que permiten su uso académico: Flutter (BSD-3-Clause), Python (PSF License), FastAPI (MIT) y PostgreSQL (PostgreSQL License). Deben conservarse los avisos de licencia de las dependencias, como el de la fuente Fraunces (OFL) incluida en la app. |

## 5. Conclusiones

Después de la actualización, los riesgos de nivel Alto se reducen a tres: C-03, C-04 e I-07. Los tres tienen controles probados en local o en laboratorio, pero dependen del entorno compartido: falta probar HTTPS desde Android, Windows y el servidor definitivo (C-03), aplicar el firewall en los nodos reales (C-04) y, aunque la promoción manual de réplicas ya se probó (DAT-16, DAT-18 y DAT-33), la replicación asíncrona todavía puede perder pedidos recién confirmados y no hay failover automático (I-07).

El control de acceso, que en la segunda entrega era la prioridad, ya está implementado y validado: la autenticación (SEG-14) y la autorización por establecimiento (SEG-15) bajaron C-01, C-06 e I-01 a nivel Medio, y su impacto sigue siendo Alto porque protegen datos personales y precios. Las pruebas de inyección (SEG-29) bajaron I-05 a Medio, y la revalidación de disponibilidad en la API bajó I-03 a nivel Bajo. I-04 se mantiene en Medio: la API ya rechaza productos repetidos, productos de otro establecimiento y precios alterados, pero no se comprobó una protección contra el registro doble del mismo pedido. Los riesgos de secretos (C-05) y de precios inválidos (I-02) mantienen sus controles verificados.

En el aspecto legal, el uso exclusivo de datos sintéticos permite desarrollar y probar el sistema sin tratar datos personales reales. Si el sistema se utilizara con personas reales, el equipo debería publicar un aviso de privacidad, obtener el consentimiento y atender los derechos de las personas titulares conforme a la LFPDPPP; si lo adoptara la UAA, aplicarían la Ley General y la ley estatal de Aguascalientes. Las pruebas de seguridad se limitan a infraestructura propia y autorizada, y las herramientas utilizadas cuentan con licencias que permiten su uso académico.

## 6. Revisión del equipo

### 6.1. Revisión de la versión original (segunda entrega)

| Integrante | Revisó | Fecha | Comentarios |
|---|---|---|---|
| Valeria Bernal Salcedo | Sí | 03/12/2026 | Se acepta la metodología y el análisis preliminar de confidencialidad e integridad como base para la consolidación final. Se requiere actualizar los estados de controles, riesgos residuales y referencias técnicas conforme a las implementaciones posteriores de Seguridad e Ingeniería de Datos, así como ratificar la vigencia y aplicabilidad del marco legal. |
| Valeria Paola Chávez Flores | Sí | 18/11/2026 | Análisis original. |

**Nota:** la versión original preveía una validación conjunta de todo el equipo. Después de la segunda entrega, el equipo acordó que cada integrante se encargaría de las actividades de su materia, por lo que esa validación conjunta no se realizó.

### 6.2. Revisión de la actualización (entrega final, #221)

Esta actualización atiende los comentarios de la revisión del 03/12/2026. La revisión se solicita en el PR correspondiente.

| Integrante | Revisó | Fecha | Observaciones | Atención |
|---|---|---|---|---|
| Valeria Paola Chávez Flores | Sí | 04/12/2026 | Actualización de estados de controles, niveles de riesgo, conclusiones y marco legal. | — |
| Valeria Bernal Salcedo | Sí | 04/12/2026 y 05/12/2026 | Primera revisión: distinguir en I-04 los productos repetidos dentro de un pedido del registro doble de un mismo pedido. Segunda revisión: actualizar I-07 con las pruebas de DAT-16, DAT-18 y DAT-33 sin bajar su nivel, y agregar la reforma del 14/11/2025 de la Ley General. | Se separaron ambos casos en I-04 y se mantuvo en Medio. Se actualizaron el estado y la justificación de I-07, que se mantiene en Alto, y se agregó la reforma en el marco legal. También se ajustaron las conclusiones. |
| Vanessa Carolina Torres Rojas | Sí | 05/12/2026 | Coincidió en actualizar I-07 con DAT-16, DAT-18 y DAT-33 sin cambiar su nivel Alto; sin observaciones adicionales. | Se atendió junto con la segunda revisión de Valeria Bernal. |

## Referencias

- Inventario de activos SEG-01: `docs/seguridad/seg01_inventario_activos.md`
- Riesgos por uso de IA SEG-06: `docs/seguridad/seg06_riesgos_ia.md`
- HTTPS/TLS SEG-08: `docs/seguridad/seg08_https_tls.md`
- Firewall SEG-11: `docs/seguridad/seg11_firewall.md`
- Autenticación SEG-14: `docs/seguridad/seg14_autenticacion.md`
- Autorización SEG-15: `docs/seguridad/seg15_autorizacion.md`
- Inyección SQL y NoSQL SEG-29: `docs/seguridad/seg29_inyeccion_sql_nosql.md`
- Registro de pedidos en la API: `backend/src/cafeterias_api/repositories/pedidos.py`
- Registro de decisiones (DEC-009, DEC-015, DEC-017): `docs/registro_decisiones.md`
- Ley Federal de Protección de Datos Personales en Posesión de los Particulares: https://www.diputados.gob.mx/LeyesBiblio/pdf/LFPDPPP.pdf
- Ley General de Protección de Datos Personales en Posesión de Sujetos Obligados: https://www.diputados.gob.mx/LeyesBiblio/pdf/LGPDPPSO.pdf
- Ley de Protección de Datos Personales en Posesión de los Sujetos Obligados del Estado de Aguascalientes (texto con última reforma del 12/01/2026): https://redcandidatas.ieeags.mx/media/Legislacion/61/61LeydeProtecci%C3%B3ndeDatosPersonalesenPosesi%C3%B3ndeSujetosObligadosAgs12-01-2026.pdf
- Código Penal Federal, Título Noveno, Capítulo II: https://www.diputados.gob.mx/LeyesBiblio/pdf/CPF.pdf
- Documento de la primera entrega del equipo, sección 8.