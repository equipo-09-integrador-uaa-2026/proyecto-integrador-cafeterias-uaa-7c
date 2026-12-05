# Cierre técnico y documental — Seguridad en Sistemas de Cómputo I

**Proyecto:** Cafeterías Universitarias UAA · 7.º semestre · Agosto–diciembre de 2026
**Corte:** 05/12/2026 · `main` en `0da7333d6c68d6af1420a734643034e34a72f346`
**Estado:** consolidación de implementaciones y evidencias existentes; revisión humana y validación transversal INT-08 pendientes.

## 1. Objetivo y alcance

Consolidar los controles desarrollados durante las entregas del proyecto, relacionarlos con los siete requisitos de Seguridad del apartado IV.d de los Lineamientos y declarar sus limitaciones. El sistema es un prototipo académico con datos sintéticos; no es un servicio institucional de producción. El cierre de un Issue no equivale a una certificación de seguridad. Se distingue entre código integrado, laboratorio validado y control aplicado al entorno final. Los resultados se recuperan de documentos y registros existentes; no se presentan como pruebas nuevas.

## 2. Arquitectura y activos

La aplicación Flutter (Android, Windows y web) utiliza FastAPI para autenticación, catálogo, pedidos, administración y foros. PostgreSQL distribuido tiene N0 para referencias centrales, identidad y foros; N1–N3 para transacciones por campus; N1-R como réplica física asíncrona de N1. MongoDB contiene eventos sintéticos para análisis Python/pandas/Matplotlib; no constituye una captura automática de eventos de la aplicación. SQLite corresponde al almacenamiento local de Flutter. GitHub conserva código, pruebas y trazabilidad; GitHub Pages publica la versión de demostración, no acredita por sí sola acceso a una base remota.

```mermaid
flowchart TD
    F[Flutter móvil / escritorio / web] -->|HTTP local de integración; HTTPS probado en laboratorio| A[FastAPI]
    A -->|JWT y autorización por rol / establecimiento| A
    A -->|TLS PostgreSQL verificado en INT-04| N0[(N0 referencias e identidad)]
    A --> N1[(N1 Central)]
    A --> N2[(N2 Posta Zootécnica)]
    A --> N3[(N3 Sur)]
    N1 -->|Replicación asíncrona| R[(N1-R)]
    P[Python analítica] --> M[(MongoDB)]
    F --> S[(SQLite local)]
```

Inventario de referencia: [SEG-01](seg01_inventario_activos.md). Complementos propuestos para ratificación por el equipo (no sustituyen los identificadores ACT existentes):

| Activo incorporado o actualizado | C | I | D | Justificación |
|---|---|---|---|---|
| Identidad, JWT, roles y asignaciones | Alta | Alta | Alta | Suplantación, exposición y pérdida de acceso |
| N0 y fragmentos N1–N3 | Alta | Alta | Alta | Identidad, catálogo y transacciones |
| N1-R y respaldos | Alta | Alta | Alta | Recuperación e integridad de pedidos |
| MongoDB analítico | Media | Alta | Media | Indicadores; no bloquea por sí mismo el catálogo transaccional |
| SQLite y archivos locales de Flutter | Según contenido | Alta | Media | Persistencia y experiencia del usuario; no asumir cifrado local |
| Volumen de imágenes y recursos PNG | Baja | Alta | Media | Imágenes públicas de catálogo; continuidad y contenido correcto |
| Archivos privados, CA, llaves y secretos | Alta | Alta | Alta | Identidad, acceso y comunicaciones |
| Bitácoras y evidencias | Alta según contenido | Alta | Media | Trazabilidad y detección; excluir credenciales y datos personales |

## 3. Amenazas, vulnerabilidades y riesgos CIA

Las matrices de confidencialidad e integridad, el método de evaluación y el marco legal están en [SEG-32](seg32_riesgos_cia_marco_legal.md), actualizado por PR #222. El documento distingue duplicidad de productos dentro de un pedido de duplicidad por reintentos HTTP (I-04); I-07 conserva riesgo Alto por replicación asíncrona pese a las pruebas de promoción manual y resincronización DAT-16, DAT-18 y DAT-33. C-03 y C-04 conservan riesgo Alto hasta la aplicación de comunicaciones y red protegidas en el entorno definitivo. Las revisiones de las integrantes se registraron en la tabla 6.2.

Complemento propuesto de disponibilidad y catálogo de amenazas (evaluación cualitativa para revisión humana; no se atribuye a mediciones de frecuencia):

| Riesgo | Amenaza / vulnerabilidad | Probabilidad | Impacto | Nivel propuesto | Control y evidencia | Riesgo residual |
|---|---|---|---|---|---|---|
| D-01 | Caída de primario o pérdida de red | Media | Alta | Alto | DAT-16/18/33, INT-03/04, `/ready` | Sin failover automático; pérdida potencial por replicación asíncrona |
| D-02 | Caída de N0 o fragmento; consultas globales incompletas | Media | Alta | Alto | Fragmentación, verificación de conectividad, postura CAP | Dependencia de nodos; no declarar disponibilidad global permanente |
| D-03 | Pérdida de datos por borrado accidental o fallo de disco | Media | Alta | Alto | DAT-22, respaldos INT-06 y restauraciones experimentales INT-03 | Restauración completa INT-06 y respaldos globales de roles pendientes |
| D-04 | Saturación de API o intentos masivos de login | Media | Media | Medio | SEG-14, límites Docker y `/health` | Limitador en memoria; no sustituye protección DDoS |
| D-05 | Falla de MongoDB | Media | Media | Medio | Repositorio PyMongo, volúmenes y respaldos | Analítica indisponible; sin garantía de disponibilidad continua |
| D-06 | Pérdida de recursos locales o configuración errónea | Media | Media | Medio | Volúmenes de imágenes, configuraciones privadas y README | Recuperación de todo el entorno aún no ensayada; INT-07/08 |
| D-07 | Código o dependencia vulnerable sugerida por IA | Media | Media | Medio | SEG-06, revisión humana, pruebas y CI | Riesgo residual de cambios no detectados |

La matriz es un complemento de SEG-02/05/07, sujeto a validación humana del método y clasificación antes de presentarlo como evaluación definitiva. No se sustituye la matriz de SEG-32 ni se reducen automáticamente riesgos por cierre de Issues.

## 4. Correspondencia con los lineamientos IV.d

| Requisito | Evidencia principal | Estado al corte |
|---|---|---|
| 1. Riesgos CIA, activos, vulnerabilidades, amenazas, defensa e IA | SEG-01, SEG-06, SEG-32 y complemento de sección 3 | Documentado; complemento requiere revisión |
| 2. HTTPS, SSH solo con llaves y túnel/VPN | SEG-08/09/10; Issues #20, #24, #33 | Laboratorios comprobados; INT-08 pendiente |
| 3. Firewall, NAT, ACL, puertos, autenticación y autorización | SEG-11–16, SEG-30 | Implementaciones y pruebas existentes; configuración definitiva INT-08 |
| 4. Bitácoras de red y accesos | SEG-17/18 | Implementadas en los alcances documentados |
| 5. Hash seguro, cifrado simétrico y firma asimétrica | SEG-19/20/21/22 | Argon2id, AES-256-GCM y Ed25519 validados; reporte sintético, no toda la BD |
| 6. Hardening Linux, IDS, análisis de tráfico | SEG-23/24/25 | Laboratorios comprobados; cobertura de monitoreo final pendiente |
| 7. Hackeo ético, descubrimiento y corrección | SEG-26/27/28 | Pruebas autorizadas Nmap/ZAP y correcciones; riesgos residuales documentados |
| Integración: validación SQL y NoSQL; contenedores y secretos | SEG-29/30/31, Issue #210, INT-04 | Implementado dentro de los alcances verificados; INT-07/08 y ensayo pendientes |

## 5. Inventario de evidencias técnicas y trazabilidad

| Control | Documento | Issue / PR de referencia | Alcance |
|---|---|---|---|
| SEG-01 | [Activos](seg01_inventario_activos.md) | #56 | Inventario inicial; complemento en sección 2 |
| SEG-06 | [Riesgos IA](seg06_riesgos_ia.md) | #18 | Riesgos y medidas de tratamiento; no compartir secretos |
| SEG-08 | [HTTPS/TLS](seg08_https_tls.md) | #20, PR #158 | FastAPI y Flutter Web; Windows registrado en comentario #20 |
| SEG-09 | [SSH](seg09_ssh_llaves.md) | #24, PR #154 | 9/9 etapas, 3/3 negativas, 72 evidencias; laboratorio |
| SEG-10 | [Túnel SSH](seg10_tunel_ssh.md) | #33, PR #159 | 8/8 etapas, 5/5 HTTP, 2/2 negativas, SHA-256 coincidente, 40 evidencias; laboratorio |
| SEG-11 | [Firewall](seg11_firewall.md) | #160 | nftables; laboratorio |
| SEG-12 | [NAT](seg12_nat_topologia.md) | #164 | Topología y traducción experimental |
| SEG-13 | [ACL](seg13_acl_servicios_nodos.md) | #169 | Restricciones entre servicios en laboratorio |
| SEG-14 | [Autenticación](seg14_autenticacion.md) | #145 | Argon2id, JWT, límite de login; pruebas |
| SEG-15 | [Autorización](seg15_autorizacion.md) | #152 | Roles y aislamiento por establecimiento |
| SEG-16 | [Mínimos privilegios](seg16_minimos_privilegios.md) | #181 | Cuentas técnicas y permisos SQL; INT-08 revisará nuevos permisos |
| SEG-17 | [Auditoría API](seg17_bitacoras_api.md) | #108 | Accesos y operaciones críticas |
| SEG-18 | [Eventos de red](seg18_registro_eventos_red.md) | #183 | NFLOG, nftables y Python |
| SEG-19/20/21 | [Criptografía](seg19_seg20_seg21_criptografia.md) | #162 | Argon2id, AES-256-GCM y firma Ed25519 |
| SEG-22 | [Secretos](seg22_secretos.md) | #48, #162 | Configuración privada y exclusión de secretos |
| SEG-23 | [Hardening Linux](seg23_hardening_linux.md) | #171 | Servidor y contenedor de laboratorio |
| SEG-24 | [IDS Suricata](seg24_ids_suricata.md) | #171 | Alertas offline y en vivo de laboratorio |
| SEG-25 | [Captura de tráfico](seg25_captura_trafico.md) | #173 | tcpdump en entorno autorizado |
| SEG-26 | [Descubrimiento](seg26_descubrimiento_red.md) | #139 | Nmap en infraestructura propia |
| SEG-27 | [Vulnerabilidades](seg27_analisis_vulnerabilidades.md) | #175 | OWASP ZAP y análisis estático |
| SEG-28 | [Correcciones](seg28_correccion_vulnerabilidades.md) | #175 | Encabezados, errores, Swagger y revalidación; CSP residual |
| SEG-29 | [Inyección](seg29_inyeccion_sql_nosql.md) | #166 | Validación de entradas y consultas parametrizadas |
| SEG-30 | [Auditoría Docker](seg30_auditoria_contenedores.md) | #55 | Contenedores y exposición de puertos |
| SEG-31 | [Cifrado de BD](seg31_cifrado_bases_datos.md) | #181 | 9/9 TLS local, 19/19 restricciones; INT-04 20 conexiones, LUKS2 experimental |
| SEG-03/04/32 | [Matrices y marco legal](seg32_riesgos_cia_marco_legal.md) | #52, #221, PR #222 | Revisión del equipo y riesgos residuales |

Los identificadores SEG-02/05/07 se abordan mediante el complemento de riesgos; la correspondencia exacta de SEG-33/34 debe cotejarse con la lista de cotejo original antes de declarar cumplimiento individual de esos códigos. Esta tabla funciona como índice de evidencias sin duplicar archivos ni capturas.

## 6. Resultados transversales recientes

- Python: `b134dc0`, 718 pruebas locales aprobadas, 90.53 % de cobertura, Ruff correcto, Bandit sin hallazgos medios/altos (uno bajo registrado), pip-audit sin vulnerabilidades conocidas en paquetes auditados; paquete propio no auditable en PyPI. Docker healthy y misma imagen WebP recuperada con HTTP 200 antes y después de recrear el contenedor. MongoDB: 100 000 eventos contrastados con pandas. Véase [cierre Python](../python/cierre_final_python.md).
- INT-04 (PR #223): 20 conexiones PostgreSQL con TLS verificadas, autenticación, autorización y enrutamiento distribuidos comprobados. `/ready` verifica N0 y tres conexiones de pedidos en modo distribuido, no todos los roles ni MongoDB.
- INT-06 (PR #236, integrado): 3 campus, 8 cafeterías, 34 establecimientos, 602 productos y 3000 pedidos sintéticos cargados; pedido adicional desde Flutter persistido en N1 y observado en N1-R. CI de revisión: 721 pruebas y 91.07 % de cobertura; no confundir con ejecución local de Python. Véase [INT-06](../integracion/carga_datos_demostracion_int06.md).
- SEG-08: Web por HTTPS con PostgreSQL local; Windows por HTTPS en modo demo, con certificado confiado temporalmente y retirado al concluir (comentario de la responsable en #20). Android y entorno definitivo no acreditados.

## 7. Marco legal y uso responsable de IA

Se conserva el análisis actualizado en SEG-32 y sus fuentes legislativas. No se tratarán datos personales reales en la demostración. Las implicaciones de un despliegue institucional o comercial deberán reevaluarse con las responsabilidades del operador, avisos de privacidad, medidas de seguridad y licencias correspondientes. Las pruebas de seguridad se limitan a equipos y servicios propios o autorizados. No se incluyen credenciales, llaves privadas, JWT ni respaldos en el repositorio o en prompts. La IA ayuda a organizar y revisar; las decisiones y comprobaciones deben ratificarse por las integrantes. La bitácora y el registro de decisiones existentes conservan la trazabilidad.

## 8. Acuerdo de cierre y transferencia a INT-08

El equipo acordó cerrar #24 y #33 por su alcance experimental y trasladar las comprobaciones de nodos definitivos a INT-08 (@carii-tr). Al corte consultado ambos Issues aún estaban abiertos; los comentarios de cierre deben registrarse por la responsable. No existe revisión independiente registrada en PR #154 ni #159; registrar revisión posterior real y no simular aprobación. Añadir referencia al Issue de INT-08 cuando se cree.

| Pendiente | Responsable / actividad | Criterio de cierre |
|---|---|---|
| Arranque, verificación y detención controlada | INT-07 | Entorno poblado conservado, servicios comprobados, sin procesos duplicados |
| HTTPS de Android y entorno compartido | INT-08 / Flutter | Comunicación real con identidad TLS válida, sin omitir validación |
| SSH y túnel entre nodos; firewall, NAT, ACL | INT-08 | Topología acordada, acceso protegido y comprobaciones positivas/negativas autorizadas |
| Mínimos privilegios de nuevos campos de pedidos | INT-08 | N1–N3 autorizados; no correo ni hash; endpoint real |
| TLS MongoDB y cifrado en reposo definitivo | INT-08 / Ingeniería de Datos | Verificación explícita según configuración acordada; no extrapolar LUKS2 experimental |
| Monitoreo y logs del entorno integrado | INT-08 | Alcance de captura/alertas y conservación documentados |
| Revisión de matrices complementarias y evidencias | Equipo | Revisión humana, correcciones y trazabilidad |
| Ensayo de las cuatro materias | Equipo | Comprobación de flujos representativos y limitaciones |

## 9. Demostración y revisión final

Para la defensa, seleccionar una evidencia representativa por requisito IV.d: matrices CIA, HTTPS/SSH/túnel, reglas de red y roles, auditoría, cifrado y firma, IDS/tráfico y corrección ZAP. Usar los procedimientos reproducibles de cada documento vinculado, sin repetir laboratorios sobre infraestructura definitiva ni abrir puertos innecesarios. Para la entrega final, incorporar el resultado real de INT-08, identificar el commit final y documentar las limitaciones restantes. No declarar 100 % de cumplimiento hasta esa conciliación.

## 10. Conclusión

El proyecto dispone de controles de seguridad de aplicación, criptografía, comunicaciones, red, auditoría y evaluación de vulnerabilidades implementados y respaldados por pruebas dentro de los alcances descritos. La seguridad del entorno integrado requiere consolidar esos controles sin perder los datos ni las configuraciones existentes. INT-07 e INT-08 separan la operación reproducible y la protección transversal del entorno final.
