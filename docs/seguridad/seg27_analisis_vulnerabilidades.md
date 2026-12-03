# SEG-27 — Análisis de vulnerabilidades

## 1. Información general

| Campo | Descripción |
|---|---|
| Proyecto | Sistema multiplataforma de cafeterías universitarias de la UAA |
| Materia | Seguridad en Sistemas de Cómputo |
| Identificador | SEG-27 |
| Categoría | Pruebas de seguridad |
| Actividad | Ejecutar análisis de vulnerabilidades |
| Evidencia requerida | Reporte de hallazgos |
| Responsable | Valeria Bernal Salcedo |
| Fecha | 03/12/2026 |
| Issue | #175 |
| Rama | `feature/seg27-seg28-vulnerabilidades` |
| Decisión técnica | DEC-053 |

## 2. Objetivo

Identificar posibles vulnerabilidades y configuraciones inseguras del sistema Cafeterías UAA mediante herramientas de análisis estático, análisis dinámico HTTP y auditoría de dependencias.

Se busca establecer una línea base de seguridad que permita seleccionar correcciones aplicables y comprobar posteriormente su efectividad mediante SEG-28.

## 3. Alcance y autorización

Las evaluaciones se realizaron exclusivamente sobre infraestructura local del proyecto y datos sintéticos.

Se reutilizó el laboratorio independiente implementado durante SEG-23 y SEG-24.

No se realizaron evaluaciones contra infraestructura institucional de la UAA, sistemas de terceros ni servicios con datos personales reales.

Se utilizó una instancia FastAPI en modo demostración, sin conexiones a bases de datos reales.

El contenedor FastAPI original no fue utilizado como objetivo del análisis.

## 4. Antecedentes

| Requisito | Control relacionado |
|---|---|
| SEG-14 | Autenticación segura y limitación de intentos |
| SEG-15 | Autorización por rol y establecimiento |
| SEG-17 | Auditoría de eventos de seguridad |
| SEG-19 | Almacenamiento de contraseñas mediante Argon2id |
| SEG-22 | Gestión de secretos |
| SEG-23 | Endurecimiento Linux y Docker |
| SEG-24 | Detección mediante Suricata |
| SEG-29 | Validación contra inyección SQL y NoSQL |
| SEG-30 | Auditoría de contenedores y puertos |

Los resultados anteriores constituyen antecedentes, pero no sustituyen el análisis de vulnerabilidades específico de SEG-27.

## 5. Herramientas utilizadas

| Herramienta | Finalidad |
|---|---|
| OWASP ZAP | Análisis dinámico y pasivo de respuestas HTTP |
| Bandit | Análisis estático de seguridad en Python |
| pip-audit | Identificación de vulnerabilidades conocidas en dependencias Python |
| pytest | Verificación de comportamiento y regresiones |
| Coverage | Medición de cobertura automatizada |
| Ruff | Verificación de calidad del código |
| Docker | Aislamiento de la infraestructura evaluada |

## 6. Infraestructura de laboratorio

| Recurso | Configuración |
|---|---|
| Anfitrión | Windows con Docker Desktop |
| Imagen inicial | `cafeterias-seg23-api:local` |
| Contenedor objetivo durante el análisis | `seg23-24-api` |
| Red Docker | `seg23-24-net` |
| Tipo de red | Interna |
| Puerto FastAPI | TCP 8000 interno |
| Puertos publicados | Ninguno |
| Fuente de datos | DEMO |
| Persistencia PostgreSQL | No configurada |
| Usuario del contenedor | 10001:10001 |

Se conservaron las medidas de hardening de SEG-23:

- Sistema de archivos raíz de solo lectura.
- Eliminación de capacidades Linux adicionales.
- Restricción de nuevos privilegios.
- Límite de 128 procesos.
- Límite de memoria de 512 MiB.
- Directorios temporales autorizados.
- Ausencia de exposición directa de puertos al anfitrión.

OWASP ZAP se ejecutó mediante un contenedor conectado a la misma red interna.

### 6.1. Imagen OWASP ZAP

Se utilizó la imagen oficial identificada mediante el siguiente digest:

    ghcr.io/zaproxy/zaproxy@sha256:d0fa70b1d435b883ed66ab97f8b50a5406dc75e9fbaeef80a8884293c8f9437c

Se conservó la misma referencia para los análisis anteriores y posteriores a las correcciones.

## 7. Metodología

El análisis se organizó en las siguientes etapas:

1. Verificar la línea base del backend.
2. Ejecutar análisis estático con Bandit.
3. Ejecutar auditoría de dependencias con pip-audit.
4. Preparar FastAPI en modo DEMO.
5. Ejecutar ZAP API Scan mediante la definición OpenAPI.
6. Ejecutar ZAP Baseline Scan sobre Swagger.
7. Conservar reportes originales.
8. Identificar y clasificar los hallazgos.
9. Seleccionar correcciones aplicables.
10. Revalidar los resultados mediante SEG-28.

El análisis API utilizó la opción `-S`, correspondiente al modo seguro sin escaneo activo.

Por tanto, las comprobaciones realizadas no constituyen una prueba exhaustiva de penetración ni acreditan la ejecución de todos los ataques activos contemplados por ZAP.

## 8. Línea base del backend

| Indicador | Resultado inicial |
|---|---:|
| Pruebas automatizadas aprobadas | 632 |
| Fallos | 0 |
| Cobertura general | 94.00 % |
| Cobertura mínima requerida | 60 % |
| Hallazgos Bandit del backend | 4 |

## 9. Análisis estático inicial con Bandit

Se evaluó el código fuente de `cafeterias_api`.

### 9.1. Resultados iniciales del backend

| Indicador | Resultado |
|---|---:|
| Líneas analizadas | 6180 |
| Hallazgos altos | 0 |
| Hallazgos medios | 0 |
| Hallazgos bajos | 4 |
| Exclusiones mediante #nosec | 0 |

### 9.2. Hallazgos

| ID | Archivo | Severidad | Cantidad | Descripción |
|---|---|---|---:|---|
| B101 | `dependencies.py` | Baja | 3 | Uso de assert para comprobaciones defensivas de configuración |
| B311 | `etl/generador_sintetico.py` | Baja | 1 | Uso de un generador pseudoaleatorio |

Las tres aserciones se encuentran en las funciones de creación de servicios de catálogo, organización y categorías.

El uso de assert puede resultar inadecuado para comprobaciones que deben conservarse al ejecutar Python con optimizaciones.

El hallazgo B311 corresponde a `random.Random(semilla)`, utilizado en la generación reproducible de datos sintéticos.

### 9.3. Script criptográfico

Se evaluó adicionalmente:

`backend/scripts/demostrar_criptografia.py`

| ID | Severidad | Descripción |
|---|---|---|
| B404 | Baja | Importación de subprocess |
| B603 | Baja | Ejecución de un subproceso sin shell explícita |

El script utiliza subprocess para ejecutar la demostración de auditoría SEG-17.

Estos hallazgos requieren evaluación contextual y no representan automáticamente vulnerabilidades explotables.

## 10. Auditoría inicial de dependencias

Se ejecutó pip-audit sobre el entorno virtual Python.

Resultado:

    No known vulnerabilities found

No se identificaron vulnerabilidades conocidas en las dependencias auditables durante la ejecución.

El paquete interno `cafeterias-uaa-api`, versión 0.1.0, no pudo auditarse mediante PyPI porque no está publicado en dicho repositorio.

La auditoría no comprende automáticamente todos los paquetes del sistema operativo, imágenes Docker ni bibliotecas JavaScript.

## 11. Análisis dinámico inicial de la API

Se utilizó ZAP API Scan con la definición OpenAPI disponible en:

    http://seg23-24-api:8000/openapi.json

Se importaron 44 URLs.

### 11.1. Hallazgos iniciales

| ID | Hallazgo | Severidad | Instancias |
|---|---|---|---:|
| 100000 | A Server Error response code was returned by the server | Baja | 6 |
| 90022 | Application Error Disclosure | Baja | 6 |
| 10021 | X-Content-Type-Options Header Missing | Baja | 4 |
| 100000 | A Client Error response code was returned by the server | Informativa | 20 |

Se registraron cuatro categorías de alertas en el análisis inicial de la API.

No se reportaron alertas de severidad alta o media en este análisis.

### 11.2. Interpretación

Las respuestas HTTP 500 se relacionan con operaciones que requieren componentes de persistencia no configurados en el laboratorio DEMO.

La alerta Application Error Disclosure requiere revisar el contenido de las respuestas y distinguir entre un error genérico y una exposición efectiva de información interna.

La ausencia de X-Content-Type-Options representa una oportunidad de fortalecer las respuestas HTTP.

Las respuestas HTTP 4xx deben interpretarse considerando los mecanismos legítimos de autenticación, autorización, validación y enrutamiento.

## 12. Análisis dinámico inicial de Swagger

Se utilizó ZAP Baseline Scan sobre:

    http://seg23-24-api:8000/docs

Se analizaron cinco URLs.

### 12.1. Hallazgos iniciales

| ID | Hallazgo | Severidad | Instancias |
|---|---|---|---:|
| 10038 | Content Security Policy Header Not Set | Media | 1 |
| 10020 | Missing Anti-clickjacking Header | Media | 1 |
| 90003 | Sub Resource Integrity Attribute Missing | Media | 2 |
| 10017 | Cross-Domain JavaScript Source File Inclusion | Baja | 1 |
| 10021 | X-Content-Type-Options Header Missing | Baja | 1 |
| 10109 | Modern Web Application | Informativa | 1 |

Se identificaron seis categorías de alertas en el análisis web.

### 12.2. Interpretación

La documentación Swagger original utiliza recursos externos y no dispone de una política CSP específica.

Los hallazgos relacionados con framing, CSP, JavaScript externo y encabezados HTTP se seleccionaron como oportunidades de mejora.

El hallazgo Modern Web Application es informativo y no constituye por sí mismo una vulnerabilidad.

## 13. Resumen inicial

| Análisis | Categorías o hallazgos reportados |
|---|---:|
| ZAP API | 4 categorías |
| ZAP Swagger | 6 categorías |
| Bandit backend | 4 hallazgos |
| Bandit script criptográfico | 2 hallazgos |
| pip-audit | 0 vulnerabilidades conocidas en dependencias auditables |

Las categorías ZAP, sus instancias y los hallazgos Bandit corresponden a métricas diferentes y no deben sumarse como si fueran vulnerabilidades independientes.

## 14. Plan de tratamiento

| Hallazgo | Tratamiento seleccionado |
|---|---|
| B101 | Sustituir assert por comprobaciones explícitas |
| B311 | Justificar uso no criptográfico |
| B404 y B603 | Revisar ejecución controlada del script |
| HTTP 500 por configuración incompleta | Incorporar respuesta controlada HTTP 503 |
| Application Error Disclosure | Revisar exposición y revalidar |
| X-Content-Type-Options | Incorporar nosniff |
| Anti-clickjacking | Incorporar X-Frame-Options: DENY |
| CSP ausente | Implementar una política específica para Swagger |
| JavaScript externo y SRI | Alojar los recursos de Swagger localmente |
| HTTP 4xx | Analizar como respuestas esperadas del servicio |
| Modern Web Application | Conservar como información |

Las correcciones y su revalidación se documentan en:

`docs/seguridad/seg28_correccion_vulnerabilidades.md`

## 15. Procedimiento reproducible

Desde `backend`, con el entorno virtual activado:

    python -m ruff check src tests scripts

    python -m pytest -q

    python -m bandit -r src/cafeterias_api -f json -o generated/seg27/bandit_antes.json

    python -m bandit scripts/demostrar_criptografia.py -f json -o generated/seg27/bandit_criptografia_antes.json

    python -m pip_audit -f json -o generated/seg27/pip_audit_antes.json

Para reproducir el análisis dinámico se requiere iniciar el contenedor inicial del laboratorio SEG-23, verificar el modo DEMO y conectar exclusivamente el contenedor ZAP a la red interna.

### API Scan

    zap-api-scan.py -t http://seg23-24-api:8000/openapi.json -f openapi -S -r zap_api_antes.html -J zap_api_antes.json

### Baseline Scan

    zap-baseline.py -t http://seg23-24-api:8000/docs -m 1 -r zap_web_antes.html -J zap_web_antes.json

Estos comandos se ejecutan dentro del contenedor oficial de ZAP, utilizando un directorio de reportes montado en `/zap/wrk`.

La ejecución debe realizarse exclusivamente sobre infraestructura autorizada y con datos sintéticos.

## 16. Evidencias

Directorio:

`docs/seguridad/evidencias/issue_175/`

| Archivo | Contenido |
|---|---|
| `01_zap_api_antes.png` | Resumen inicial API |
| `02_zap_web_antes.png` | Resumen inicial Swagger |
| `06_comparacion_bandit_1.png` | Resultados estáticos antes/después |
| `06_comparacion_bandit_2.png` | Resultados estáticos antes/después |
| `bandit_antes.json` | Reporte inicial backend |
| `bandit_criptografia_antes.json` | Reporte inicial script |
| `pip_audit_antes.json` | Auditoría inicial de dependencias |
| `zap_api_antes.html` | Reporte HTML inicial API |
| `zap_api_antes.json` | Reporte estructurado inicial API |
| `zap_web_antes.html` | Reporte HTML inicial Swagger |
| `zap_web_antes.json` | Reporte estructurado inicial Swagger |
| `dependencias_docker_antes.txt` | Dependencias de la imagen inicial |

## 17. Limitaciones

- El análisis ZAP se realizó en modo pasivo.
- No se ejecutó un escaneo activo exhaustivo.
- La API se evaluó en modo DEMO, sin persistencia PostgreSQL real.
- No se evaluaron todos los escenarios autenticados.
- No se analizaron directamente las aplicaciones Flutter ni los nodos distribuidos.
- Bandit identifica patrones de riesgo y requiere interpretación contextual.
- pip-audit se limita a dependencias auditables.
- Los resultados corresponden a las versiones evaluadas durante la ejecución.
- No se garantiza ausencia absoluta de vulnerabilidades.
- El laboratorio utiliza HTTP interno y no constituye una evaluación integral del despliegue HTTPS definitivo.

## 18. Conclusión

Se estableció una línea base de seguridad mediante análisis estático, dinámico y auditoría de dependencias.

Se identificaron hallazgos concretos y se definió un plan de tratamiento para aquellos aplicables al proyecto.

Los reportes originales permiten reproducir la evaluación y comparar los resultados posteriores, satisfaciendo el objetivo de SEG-27 dentro del alcance establecido.

## 19. Trazabilidad

- Issue: #175.
- Rama: `feature/seg27-seg28-vulnerabilidades`.
- Decisión técnica: DEC-053.
- Revalidación: `docs/seguridad/seg28_correccion_vulnerabilidades.md`.
- Evidencias: `docs/seguridad/evidencias/issue_175/`.
- Estado: validado localmente; pendiente de integración.

## Regularización de evidencias — Issue #181

Durante la consolidación de Seguridad se recuperaron los 17 reportes originales de Bandit, pip-audit, OWASP ZAP, la comparación CSV y las listas de dependencias Docker correspondientes a la evaluación del Issue #175.

Se incorporó una excepción específica para el archivo comparacion_zap.csv en .gitignore.

La recuperación corresponde a archivos conservados de las ejecuciones originales y no a una nueva ejecución de los análisis.

Los resultados técnicos previamente documentados se mantienen.

Esta regularización complementa las capturas y documentación integradas mediante el PR #176.