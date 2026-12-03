# SEG-24 — Sistema de detección de intrusiones mediante Suricata

## 1. Información general

| Campo | Descripción |
|---|---|
| Proyecto | Cafeterías Universitarias UAA |
| Materia | Seguridad en Sistemas de Cómputo |
| Requisito | SEG-24 |
| Responsable | Valeria Bernal Salcedo |
| Fecha de validación | 03/12/2026 |
| Issue | #171 |
| Pull Request | #174 |
| Decisión | DEC-052 |
| Estado | Implementado, validado experimentalmente e integrado |

## 2. Objetivo

Instalar y configurar un sistema de detección de intrusiones capaz de inspeccionar tráfico propio del proyecto e identificar patrones de prueba mediante reglas reproducibles.

## 3. Alcance

Se utilizó una infraestructura independiente con datos DEMO, sin conexiones a bases de datos reales y sin intervenir sobre servicios institucionales o de terceros.

La evaluación corresponde a un laboratorio local y no acredita vigilancia integral de la infraestructura distribuida definitiva.

## 4. Herramienta seleccionada

Se seleccionó Suricata 7.0.3 como sistema IDS.

La herramienta permite inspeccionar tráfico de red, evaluar firmas y generar registros de alertas.

El sensor se utilizó para detección y no como mecanismo IPS de bloqueo automático.

## 5. Infraestructura

- Docker Desktop.
- Red interna `seg23-24-net`.
- Contenedor FastAPI `seg23-24-api`.
- Contenedor IDS `seg23-24-ids`.
- Interfaz de captura eth0.
- Servicio HTTP interno en TCP 8000.
- Datos sintéticos.

Se conservaron las medidas de hardening del contenedor FastAPI implementadas durante SEG-23.

## 6. Configuración

Los archivos originales se conservan en:

- `docs/seguridad/configuraciones/seg24/Dockerfile`.
- `docs/seguridad/configuraciones/seg24/cafeterias.rules`.

Se configuraron dos firmas sintéticas:

| ID | Firma |
|---|---|
| 1000024 | CUAA SEG24 marcador HTTP de prueba |
| 1000025 | CUAA SEG24 agente HTTP de prueba |

Las firmas permiten identificar patrones controlados de prueba. No constituyen un catálogo exhaustivo de ataques.

## 7. Metodología de validación

1. Preparar la red de laboratorio.
2. Iniciar FastAPI en modo DEMO.
3. Construir el entorno Suricata.
4. Validar la configuración y carga de reglas.
5. Generar solicitudes HTTP de prueba.
6. Capturar tráfico propio.
7. Analizar la captura en modo offline.
8. Verificar las firmas detectadas.
9. Ejecutar una prueba de detección en vivo.
10. Comprobar la disponibilidad de FastAPI.
11. Conservar resultados y detener los recursos experimentales.

## 8. Resultados obtenidos

| Indicador | Resultado |
|---|---|
| Versión Suricata | 7.0.3 |
| Reglas cargadas | 2 |
| Paquetes procesados offline | 36 |
| Bytes procesados offline | 3324 |
| Alertas offline | 2 |
| Alertas en vivo | 2 |
| FastAPI | Disponible |
| Ruff | Aprobado |
| Suite Python durante la actividad | 632 pruebas aprobadas |
| Cobertura durante la actividad | 94.00 % |

Las alertas originales se conservan en `alertas_seg24.json`.

La acción allowed registrada por Suricata es consistente con el funcionamiento del laboratorio como IDS: se observa y registra el tráfico, sin bloquearlo automáticamente.

## 9. Evidencias

Directorio: `docs/seguridad/evidencias/issue_171/`.

- `13_instalacion_suricata.png`.
- `14_validacion_reglas_ids.png`.
- `15_trafico_pruebas_ids.png`.
- `16_alertas_suricata.png`.
- `17_alertas_json.png`.
- `18_ids_deteccion_en_vivo.png`.
- `19_limpieza_laboratorio.png`.
- `20_verificaciones_backend.png`.
- `alertas_seg24.json`.

## 10. Limitaciones

- La inspección se limita al tráfico visible desde la interfaz del sensor.
- Se utilizaron dos firmas sintéticas.
- No se acredita inspección de todos los nodos del proyecto.
- No se implementó prevención automática IPS.
- No se realizó una evaluación exhaustiva de ataques ni de falsos positivos.
- No se acredita inspección del contenido de comunicaciones cifradas.
- Las pruebas no constituyen un despliegue institucional definitivo.

## 11. Conclusión

Se instaló y configuró Suricata como IDS y se obtuvieron alertas satisfactorias durante pruebas offline y en vivo realizadas sobre infraestructura propia.

Las configuraciones, capturas y alertas originales respaldan el cumplimiento de SEG-24 dentro del alcance experimental establecido.

## 12. Trazabilidad

- Issue #171, cerrado.
- PR #174, integrado en main.
- DEC-052.
- Configuraciones SEG-24.
- Evidencias del Issue #171.
- Documento complementario `seg23_hardening_linux.md`.

Nota de consolidación: este documento recupera la descripción técnica del trabajo previamente integrado. No corresponde a una nueva ejecución de las pruebas.