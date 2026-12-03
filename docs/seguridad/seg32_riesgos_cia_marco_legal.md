# SEG-03, SEG-04, SEG-32 y GEN-29: Riesgos de confidencialidad e integridad y marco legal

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA
**Materia:** Seguridad en Sistemas de Cómputo I
**Entrega:** Segunda (18/11/2026)
**Responsable de la actividad:** Valeria Paola Chávez Flores
**Issue:** #52
**Estado:** Análisis preliminar revisado parcialmente por el equipo; pendiente de consolidación final y validación conjunta.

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

## 2. SEG-03: Matriz de confidencialidad

| ID | Riesgo | Activos (SEG-01) | Probabilidad | Impacto | Nivel | Controles | Estado del control |
|---|---|---|---|---|---|---|---|
| C-01 | Exposición de nombre, correo, pedidos o historial a personas no autorizadas | ACT-02, ACT-03, ACT-14 | M | A | A | Roles, mínima recolección de datos, acceso solo a registros propios | Pendiente (SEG-14, SEG-15) |
| C-02 | Robo de contraseñas | ACT-03, ACT-14 | B | A | M | Contraseñas guardadas como hash; datos de prueba ficticios | Esquema implementado (`contraseña_hash`) |
| C-03 | Intercepción del tráfico entre la app y la API | ACT-01, ACT-02 | M | A | A | HTTPS con TLS | Prueba local realizada; integración pendiente (SEG-08) |
| C-04 | Acceso remoto inseguro a servidores y nodos | ACT-04, ACT-05, ACT-08, ACT-11 | M | A | A | SSH solo con llaves; túnel SSH; firewall y ACL | SSH y túnel probados en laboratorio (SEG-09, SEG-10); firewall y ACL pendientes |
| C-05 | Publicación de secretos en el repositorio | ACT-07, ACT-08 | B | A | M | `.gitignore`, `.env.example`, revisión del historial | Política documentada y revisión realizada (SEG-22) |
| C-06 | Un responsable consulta datos de otro establecimiento | ACT-02, ACT-14 | M | A | A | Autorización por establecimiento validada en la API | Pendiente (SEG-15) |
| C-07 | Compartir datos o secretos con herramientas de IA | ACT-08, ACT-14 | B | A | M | Carta de acuerdo de IA; datos sintéticos | Ver análisis detallado en SEG-06 |

### Justificación

- **C-01:** ACT-14 tiene confidencialidad Alta en SEG-01, por lo que su exposición tendría impacto Alto. La probabilidad es Media porque los roles y la autenticación todavía no están implementados en la API, aunque por ahora no existen datos reales.
- **C-02:** El impacto es Alto porque una contraseña robada permitiría suplantar cuentas. La probabilidad es Baja porque el esquema guarda solo el hash y los scripts de prueba usan valores ficticios.
- **C-03:** Sin cifrado, cualquier persona en la misma red podría leer credenciales y pedidos. HTTPS ya se probó localmente, pero aún no se integra con Flutter, por lo que la probabilidad sigue siendo Media.
- **C-04:** Las credenciales y llaves (ACT-08) tienen confidencialidad Alta. SSH con llaves y el túnel ya se probaron, pero el firewall y las ACL están pendientes, lo que mantiene la probabilidad en Media.
- **C-05:** La revisión de SEG-22 no encontró secretos en el repositorio ni en su historial, y el `.gitignore` los excluye, por lo que la probabilidad es Baja. El impacto sigue siendo Alto porque un secreto publicado comprometería otros activos.
- **C-06:** La regla de que los permisos de un establecimiento no dan acceso a otro aún no se valida en la API. Los pedidos contienen datos personales de clientes, por lo que el impacto es Alto.
- **C-07:** La carta de acuerdo prohíbe compartir secretos y datos reales con IA, y el desarrollo usa datos sintéticos, por lo que la probabilidad es Baja. El análisis detallado está en SEG-06.

## 3. SEG-04: Matriz de integridad

| ID | Riesgo | Activos (SEG-01) | Probabilidad | Impacto | Nivel | Controles | Estado del control |
|---|---|---|---|---|---|---|---|
| I-01 | Un responsable modifica productos o precios de otro establecimiento | ACT-02, ACT-03 | M | A | A | Autorización por establecimiento en la API; pruebas de acceso indebido | Pendiente (SEG-15) |
| I-02 | Precios inválidos o alterados | ACT-01, ACT-02, ACT-03 | B | M | B | Validación en Flutter y en la API; precios en centavos | Implementado en prototipos (FL-16; validaciones de Python) |
| I-03 | Disponibilidad desactualizada al hacer un pedido | ACT-02, ACT-04, ACT-05 | M | M | M | La API revalida la disponibilidad antes de registrar el pedido | Pendiente (integración API) |
| I-04 | Pedido duplicado o alterado, o con productos de varios establecimientos | ACT-01, ACT-02, ACT-03, ACT-14 | M | M | M | Regla de un establecimiento por pedido; transacciones; función y trigger de total | Regla implementada en Flutter; validación en API pendiente |
| I-05 | Inyección SQL o datos maliciosos en formularios y foros | ACT-02, ACT-03 | M | A | A | Entradas validadas, consultas parametrizadas, moderación | Parcial (validaciones de formularios) |
| I-06 | Código o configuración incorrecta sugerida por IA | ACT-07, ACT-10, ACT-12 | M | M | M | Revisión, pruebas automatizadas, auditoría de dependencias, bitácora de IA | Ver análisis detallado en SEG-06 |
| I-07 | Datos inconsistentes por replicación asíncrona o por promover una réplica atrasada | ACT-04, ACT-05 | M | A | A | Postura CAP de consistencia en escrituras críticas; promoción controlada | Replicación experimental N1 → N1-R (DEC-017); promoción pendiente |

### Justificación

- **I-01:** La API y la base de datos tienen integridad Alta en SEG-01. Sin autorización por establecimiento, un responsable podría cambiar precios o disponibilidad de otro negocio. Se mantiene en probabilidad Media mientras SEG-15 esté pendiente.
- **I-02:** Flutter y la API ya validan el formato y el rango del precio, y los precios se manejan en centavos para evitar errores de redondeo, por lo que la probabilidad es Baja. El impacto es Medio porque el pago se realiza en el mostrador, donde puede corregirse un precio mal publicado.
- **I-03:** Las consultas pueden leerse desde réplicas con consistencia eventual y la revalidación en la API aún no existe. El impacto es Medio porque el establecimiento puede rechazar el pedido al recibirlo y el sistema no realiza cobros.
- **I-04:** El carrito de Flutter ya impide mezclar establecimientos, pero una petición enviada directamente a la API podría saltarse esa regla; por eso también debe validarse en la API. El total se calcula con la función y el trigger de PostgreSQL. El impacto es Medio porque no hay cobros en línea.
- **I-05:** Una inyección podría alterar o borrar datos de la base de datos, cuya integridad es Alta. Los formularios ya validan entradas, pero las consultas parametrizadas y la moderación de foros todavía deben comprobarse en la integración.
- **I-06:** Las pruebas automatizadas, Ruff, Bandit, pip-audit y la revisión de cambios reducen el riesgo, pero el código sugerido por IA puede contener errores difíciles de detectar. El análisis detallado está en SEG-06.
- **I-07:** La replicación de N1 a N1-R es asíncrona: si N1 falla antes de copiar un pedido recién confirmado y se promueve N1-R, ese pedido podría perderse. Por eso DEC-009 prioriza la consistencia en escrituras críticas. El impacto es Alto porque afecta pedidos ya confirmados.

## 4. Marco legal

Normas revisadas para el proyecto. Las conclusiones requieren validación del equipo.

| Norma | Qué regula | Activos relacionados | Aplicación al proyecto |
|---|---|---|---|
| Ley Federal de Protección de Datos Personales en Posesión de los Particulares (DOF 20/03/2025) | Tratamiento de datos personales por particulares: aviso de privacidad, consentimiento y derechos de las personas titulares. La autoridad es la Secretaría Anticorrupción y Buen Gobierno, que sustituyó al INAI. | ACT-03, ACT-14 | El sistema trataría datos personales (nombre, correo, historial de pedidos y preguntas en foros). Actualmente no aplica en la práctica porque solo se usan datos sintéticos. Si el equipo operara el sistema con personas reales, sería responsable de esos datos y debería contar con aviso de privacidad, obtener el consentimiento, atender los derechos de las personas titulares y aplicar medidas de seguridad. |
| Ley General de Protección de Datos Personales en Posesión de Sujetos Obligados (2025) | Tratamiento de datos personales por autoridades y organismos públicos. | ACT-03, ACT-14 | No aplica en esta etapa, porque el proyecto no es un despliegue institucional de la UAA. Sería relevante si la universidad, como institución pública, adoptara el sistema; en ese caso también debería revisarse la legislación estatal correspondiente. |
| Código Penal Federal, artículos 211 bis 1 a 211 bis 7 | Acceso ilícito a sistemas y equipos de informática. | ACT-02, ACT-04, ACT-05, ACT-13 | Justifica que las pruebas de seguridad se limiten a la infraestructura del equipo y con autorización de cada integrante, incluidos los equipos personales (ACT-13). No deben realizarse pruebas sobre sistemas de la UAA ni de terceros. |
| Ley Federal del Derecho de Autor | Protección de programas de cómputo y uso de licencias. | ACT-01, ACT-02, ACT-07 | El código del proyecto es obra del equipo. Las herramientas principales usan licencias de código abierto que permiten su uso académico: Flutter (BSD-3-Clause), Python (PSF License), FastAPI (MIT) y PostgreSQL (PostgreSQL License). Deben conservarse los avisos de licencia de las dependencias. |

## 5. Conclusiones

Los riesgos de nivel Alto se concentran en tres frentes. Primero, el control de acceso: C-01, C-06 e I-01 dependen de que la API implemente autenticación y autorización por establecimiento (SEG-14 y SEG-15), por lo que estas actividades son la prioridad para reducir riesgos. Segundo, las comunicaciones: C-03 y C-04 ya tienen controles probados en laboratorio (TLS, SSH con llaves y túnel), pero falta integrarlos y completar el firewall y las ACL. Tercero, los datos: I-05 requiere comprobar las consultas parametrizadas en la integración, e I-07 requiere definir una promoción controlada de réplicas que no pierda pedidos confirmados. En cambio, los riesgos de secretos (C-05) y de precios inválidos (I-02) ya tienen controles implementados y verificados.

En el aspecto legal, el uso exclusivo de datos sintéticos permite desarrollar y probar el sistema sin tratar datos personales reales. Si el sistema se utilizara con personas reales, el equipo debería publicar un aviso de privacidad, obtener el consentimiento y atender los derechos de las personas titulares conforme a la LFPDPPP. Las pruebas de seguridad se limitan a infraestructura propia y autorizada, y las herramientas utilizadas cuentan con licencias que permiten su uso académico.

## 6. Revisión del equipo

| Integrante | Revisó | Fecha | Comentarios |
|---|---|---|---|
| Valeria Bernal Salcedo | Sí | 03/12/2026 | Se acepta la metodología y el análisis preliminar de confidencialidad e integridad como base para la consolidación final. Se requiere actualizar los estados de controles, riesgos residuales y referencias técnicas conforme a las implementaciones posteriores de Seguridad e Ingeniería de Datos, así como ratificar la vigencia y aplicabilidad del marco legal. |
| Valeria Paola Chávez Flores | Sí | 18/11/2026 | |
| Vanessa Carolina Torres Rojas | Pendiente | | |

## Referencias

- Inventario de activos SEG-01: `docs/seguridad/seg01_inventario_activos.md`
- Riesgos por uso de IA SEG-06: `docs/seguridad/seg06_riesgos_ia.md`
- Registro de decisiones (DEC-009, DEC-015, DEC-017): `docs/registro_decisiones.md`
- Ley Federal de Protección de Datos Personales en Posesión de los Particulares, DOF 20/03/2025: https://www.diputados.gob.mx/LeyesBiblio/pdf/LFPDPPP.pdf
- Código Penal Federal, Título Noveno, Capítulo II: https://www.diputados.gob.mx/LeyesBiblio/pdf/CPF.pdf
- Documento de la primera entrega del equipo, sección 8.