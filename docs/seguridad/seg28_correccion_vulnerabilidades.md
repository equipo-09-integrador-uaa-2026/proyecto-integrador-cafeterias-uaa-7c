# SEG-28 — Corrección y revalidación de vulnerabilidades

## 1. Información general

| Campo | Descripción |
|---|---|
| Proyecto | Sistema multiplataforma de cafeterías universitarias de la UAA |
| Materia | Seguridad en Sistemas de Cómputo |
| Identificador | SEG-28 |
| Categoría | Pruebas de seguridad |
| Actividad | Corregir y revalidar vulnerabilidades |
| Evidencia requerida | Tabla antes/después y evidencias |
| Responsable | Valeria Bernal Salcedo |
| Fecha | 03/12/2026 |
| Issue | #175 |
| Rama | `feature/seg27-seg28-vulnerabilidades` |
| Decisión técnica | DEC-053 |

## 2. Objetivo

Corregir los hallazgos aplicables identificados durante SEG-27, conservar el funcionamiento legítimo del sistema y verificar nuevamente los controles mediante análisis estático, análisis dinámico y pruebas automatizadas.

## 3. Criterios de tratamiento

Los hallazgos se clasificaron considerando:

- Severidad.
- Confianza de la herramienta.
- Aplicabilidad al proyecto.
- Contexto de ejecución.
- Impacto sobre confidencialidad, integridad y disponibilidad.
- Compatibilidad con Flutter y los servicios existentes.
- Posibilidad de verificar las correcciones.
- Riesgo residual.

No se modificaron las reglas de análisis para ocultar resultados ni se incorporaron exclusiones #nosec.

## 4. Corrección de hallazgos B101

### 4.1. Situación inicial

Bandit identificó tres comprobaciones realizadas mediante assert en:

`backend/src/cafeterias_api/dependencies.py`

Funciones relacionadas:

- `crear_servicio_catalogo`.
- `crear_servicio_organizacion`.
- `crear_servicio_categorias`.

Implementación anterior:

    assert dsn is not None

Las aserciones pueden eliminarse cuando Python se ejecuta con optimizaciones.

### 4.2. Corrección

Se sustituyeron las aserciones por comprobaciones explícitas de configuración.

La versión final utiliza la excepción específica `PersistenciaNoConfigurada`, derivada de RuntimeError, para representar conexiones requeridas que no se encuentran configuradas.

Las comprobaciones permanecen activas independientemente del modo de optimización de Python.

El cambio fortalece la robustez del backend. No implica que se hubiera demostrado una vulneración previa de autenticación o autorización mediante las aserciones originales.

### 4.3. Pruebas

Se incorporó:

`backend/tests/test_seg28_configuracion_segura.py`

| Grupo | Casos |
|---|---:|
| Ausencia de DATABASE_URL | 3 |
| Configuración inconsistente simulada | 3 |
| Total | 6 |

Las seis pruebas fueron aprobadas.

Después de esta corrección, la suite alcanzó 638 pruebas aprobadas y una cobertura general del 94.05 %.

Los tres hallazgos B101 dejaron de aparecer en Bandit.

## 5. Tratamiento de errores de persistencia

### 5.1. Situación inicial

El laboratorio FastAPI funciona en modo DEMO sin conexiones reales a PostgreSQL.

Algunas operaciones requieren conexiones de persistencia para autenticación, registro, administración de pedidos y foros.

Durante el análisis inicial se registraron seis respuestas HTTP 500.

### 5.2. Implementación

Se incorporó:

`backend/src/cafeterias_api/security/respuestas.py`

El módulo define la excepción `PersistenciaNoConfigurada` y registra un manejador específico de FastAPI.

Cuando una conexión necesaria no está configurada, se devuelve:

    HTTP 503 Service Unavailable

    {"detail":"Servicio temporalmente no disponible"}

La respuesta incorpora Cache-Control: no-store.

Los detalles internos de configuración no se incluyen deliberadamente en el cuerpo de la respuesta.

Se conserva el registro de eventos de seguridad mediante los mecanismos de auditoría existentes.

### 5.3. Errores inesperados

Se mantiene la respuesta HTTP 500 para errores inesperados:

    {"detail":"Error interno del servidor"}

Se incorporan encabezados de seguridad y control de almacenamiento en caché al manejador general.

No se convierten errores del servidor en respuestas HTTP 200 para evitar alertas de las herramientas.

### 5.4. Resultado

ZAP continuó observando seis respuestas de la familia HTTP 5xx, ahora clasificadas como HTTP 503.

La alerta Application Error Disclosure pasó de seis instancias a cero.

El resultado acredita una mejora del tratamiento de los errores evaluados, no una disponibilidad completa de todos los servicios en modo DEMO.

## 6. Encabezados HTTP de seguridad

Se incorporaron mediante middleware:

| Encabezado | Valor | Finalidad |
|---|---|---|
| X-Content-Type-Options | nosniff | Restringir la interpretación alternativa de tipos MIME |
| X-Frame-Options | DENY | Impedir la representación del contenido dentro de marcos |
| Cache-Control | no-store | Evitar almacenamiento de respuestas específicas de error y documentación |

Los dos primeros encabezados se incorporan a las respuestas gestionadas por el middleware.

El manejador de errores inesperados conserva explícitamente los mismos controles.

Cache-Control: no-store se aplica a las respuestas específicas configuradas, no indiscriminadamente a todos los recursos del backend.

## 7. Fortalecimiento de Swagger

### 7.1. Situación inicial

La documentación Swagger automática utilizaba recursos alojados externamente.

El análisis inicial identificó ausencia de CSP, ausencia de protección anti-clickjacking, ausencia de atributos SRI y carga de JavaScript de otro dominio.

### 7.2. Decisión

Se decidió conservar Swagger debido a su utilidad durante el desarrollo, pruebas y defensa académica.

En lugar de deshabilitar la documentación, se incorporaron recursos locales y una política de seguridad específica.

### 7.3. Recursos locales

Se utilizó el paquete `swagger-ui-dist`, versión 5.36.0.

Los recursos se alojan en:

`backend/src/cafeterias_api/static/swagger/`

Se incorporan los archivos JavaScript, CSS, favicon y avisos de licencia correspondientes al paquete distribuido.

El procedimiento de descarga contempla una comprobación de integridad SHA-512 frente a los metadatos del paquete.

Se actualizó `backend/pyproject.toml` para incluir los recursos mediante setuptools package-data.

### 7.4. Configuración

Se incorporó:

`backend/src/cafeterias_api/security/documentacion.py`

La documentación personalizada conserva:

- Ruta `/docs`.
- Definición `/openapi.json`.
- Recursos estáticos locales.
- Redirección OAuth2 de Swagger.
- Autorización de Swagger sin persistencia entre recargas.

Se deshabilita exclusivamente la ruta Swagger automática para registrar su versión personalizada.

La ruta ReDoc permanece disponible y no forma parte de la corrección específica realizada sobre Swagger.

### 7.5. Content Security Policy

La política incorpora las siguientes directivas:

| Directiva | Configuración |
|---|---|
| default-src | none |
| script-src | self y nonce generado por respuesta |
| style-src | self y unsafe-inline |
| img-src | self y data: |
| font-src | self y data: |
| connect-src | self |
| object-src | none |
| base-uri | none |
| frame-ancestors | none |
| form-action | self |

Se genera un nonce mediante secrets.token_urlsafe para autorizar el script interno de inicialización.

El valor cambia entre respuestas.

No se permite JavaScript arbitrario mediante script-src unsafe-inline.

Se conserva deliberadamente style-src unsafe-inline por compatibilidad con los estilos dinámicos de Swagger.

Esta última directiva representa un riesgo residual identificado durante la revalidación.

### 7.6. Verificación HTTP real

En el contenedor corregido se comprobó:

| Recurso o control | Resultado |
|---|---|
| `/health` | HTTP 200 |
| `/docs` | HTTP 200 |
| JavaScript local Swagger | HTTP 200 |
| Tamaño del JavaScript | 1806268 bytes |
| Content-Security-Policy | Presente |
| X-Content-Type-Options | nosniff |
| X-Frame-Options | DENY |
| Cache-Control de Swagger | no-store |

Las pruebas HTTP confirman la disponibilidad de la documentación y sus recursos locales.

La evidencia del navegador complementa la comprobación visual del funcionamiento de Swagger.

## 8. Pruebas automatizadas complementarias

Se incorporó:

`backend/tests/test_seg28_respuestas_seguras.py`

| Grupo | Casos |
|---|---:|
| Encabezados HTTP en respuestas válidas e inválidas | 5 |
| Referencias locales de Swagger | 1 |
| Disponibilidad de recursos estáticos | 3 |
| CSP y generación de nonce | 1 |
| Persistencia no configurada | 1 |
| Error inesperado sin exposición de detalles | 1 |
| Total | 12 |

Las doce pruebas fueron aprobadas.

También se conservaron las seis pruebas de configuración segura.

En total se incorporaron 18 pruebas nuevas durante el Issue #175.

## 9. Reconstrucción del laboratorio

Se conservó la instancia inicial y se construyó una nueva imagen FastAPI:

`cafeterias-seg28-api:local`

Se mantuvieron las restricciones de hardening de SEG-23:

- Usuario no privilegiado.
- Root filesystem de solo lectura.
- Eliminación de capacidades.
- Restricción de nuevos privilegios.
- Límites de memoria y procesos.
- Red interna.
- Ausencia de puertos publicados.

Se compararon las dependencias Python mediante pip freeze.

La comparación no mostró diferencias entre las listas obtenidas antes y después.

Se reutilizó el Dockerfile complementario de SEG-23, que incluye actualización de paquetes del sistema operativo. Por tanto, la igualdad de las dependencias Python no garantiza una identidad completa de todos los paquetes de ambas imágenes.

## 10. Revalidación de OWASP ZAP

Se utilizó el mismo digest de la imagen ZAP, la misma red, el mismo nombre del servicio durante el análisis y los mismos procedimientos de escaneo.

Se conservaron los reportes iniciales.

### 10.1. Comparación de la API

| ID | Hallazgo | Antes | Después | Tratamiento |
|---|---|---:|---:|---|
| 100000 | Respuestas HTTP 4xx | 20 | 20 | Informativo |
| 100000 | Respuestas HTTP 5xx | 6 | 6 | HTTP 500 sustituido por HTTP 503 controlado |
| 10021 | Ausencia de X-Content-Type-Options | 4 | 0 | Corregido |
| 90022 | Application Error Disclosure | 6 | 0 | No observado nuevamente |

El análisis inicial y posterior importaron 44 URLs.

### 10.2. Comparación de Swagger

| ID | Hallazgo | Antes | Después | Tratamiento |
|---|---|---:|---:|---|
| 10017 | JavaScript externo | 1 | 0 | Recursos locales |
| 10020 | Ausencia de anti-clickjacking | 1 | 0 | Corregido |
| 10021 | Ausencia de X-Content-Type-Options | 1 | 0 | Corregido |
| 10038 | CSP ausente | 1 | 0 | Corregido |
| 10055 | CSP: style-src unsafe-inline | 0 | 2 | Riesgo residual |
| 10096 | Timestamp Disclosure - Unix | 0 | 5 | Hallazgo residual en JavaScript local |
| 10109 | Modern Web Application | 1 | 1 | Informativo |
| 90003 | Ausencia de Subresource Integrity | 2 | 0 | No observado tras alojar recursos localmente |

El análisis web pasó de cinco a diez URLs, incluyendo los recursos locales de Swagger.

### 10.3. Resumen

| Indicador | Antes | Después |
|---|---:|---:|
| Categorías de alertas API | 4 | 2 |
| Categorías de alertas Swagger | 6 | 3 |
| Suma de categorías por análisis | 10 | 5 |

Siete filas de hallazgos iniciales dejaron de aparecer.

Tres categorías permanecieron y se identificaron dos nuevas.

La reducción del 50 % corresponde a categorías de alertas por análisis, no a una medición de todas las vulnerabilidades existentes.

## 11. Evaluación de hallazgos residuales ZAP

### 11.1. Respuestas HTTP 503

Persisten seis respuestas de error del servidor debido al alcance del laboratorio sin conexiones de persistencia.

Se modificó su tratamiento para representar explícitamente la indisponibilidad del servicio.

El riesgo de indisponibilidad debe evaluarse nuevamente en el entorno integrado con PostgreSQL.

### 11.2. Respuestas HTTP 4xx

Se conservan veinte instancias.

Estas respuestas pueden corresponder a mecanismos legítimos de autenticación, validación, autorización o enrutamiento.

Su existencia no demuestra automáticamente una vulnerabilidad.

### 11.3. CSP: style-src unsafe-inline

Se identificaron dos instancias posteriores a la implementación de CSP.

La directiva se conserva por compatibilidad con los estilos dinámicos de Swagger.

Se reconoce que permitir estilos inline reduce el nivel de restricción que proporcionaría una política más estricta.

No se considera un hallazgo eliminado ni un falso positivo automático.

### 11.4. Timestamp Disclosure - Unix

Se identificaron cinco instancias en:

`/static/swagger/swagger-ui-bundle.js`

El hallazgo aparece después de incorporar el JavaScript local, recurso que no era inspeccionado de la misma manera durante la evaluación inicial.

El archivo es una biblioteca distribuida al cliente. La coincidencia con valores numéricos de formato temporal no demuestra por sí misma exposición de información sensible del sistema.

La evidencia concreta debe consultarse en `zap_web_despues.json`.

No se clasifica como falso positivo confirmado sin una revisión individual de los valores y su contexto.

Se conserva como hallazgo residual de revisión.

### 11.5. Modern Web Application

Se conserva una instancia informativa.

No requiere corrección por sí misma.

### 11.6. Advertencia del spider

Durante el análisis posterior se observó HTTP 404 al consultar la ruta raíz `/`.

El backend expone rutas específicas de API y documentación.

No se incorporó una ruta innecesaria únicamente para eliminar esta advertencia.

## 12. Revalidación Bandit

### 12.1. Backend

| Indicador | Antes | Después |
|---|---:|---:|
| Líneas analizadas | 6180 | 6335 |
| B101 | 3 | 0 |
| B311 | 1 | 1 |
| Hallazgos bajos | 4 | 1 |
| Hallazgos medios | 0 | 0 |
| Hallazgos altos | 0 | 0 |
| Líneas excluidas mediante #nosec | 0 | 0 |
| Archivos omitidos | 0 | 0 |

Se obtuvo una reducción del 75 % de los hallazgos del backend.

### 12.2. Justificación B311

El hallazgo se conserva en:

`backend/src/cafeterias_api/etl/generador_sintetico.py`, línea 42.

La función utiliza random.Random con una semilla para generar datos sintéticos reproducibles.

No se utiliza para generar contraseñas, tokens, claves criptográficas ni otros secretos.

No resulta necesario sustituir este mecanismo por un generador criptográfico para la finalidad documentada.

### 12.3. Script criptográfico

| Indicador | Resultado final |
|---|---:|
| Líneas analizadas | 280 |
| B404 | 1 |
| B603 | 1 |
| Hallazgos bajos | 2 |
| Hallazgos medios | 0 |
| Hallazgos altos | 0 |
| Exclusiones #nosec | 0 |

B404 corresponde a la importación de subprocess.

B603 corresponde a la ejecución del script `demostrar_auditoria_seg17.py` mediante sys.executable y una lista fija de argumentos.

No se utiliza shell=True ni se construyen comandos a partir de entradas arbitrarias del usuario.

Se mantienen ambos hallazgos documentados.

La ejecución presupone que el intérprete, el repositorio y los scripts locales son confiables.

## 13. Revalidación de dependencias

El análisis final mediante pip-audit produjo:

    No known vulnerabilities found

No se identificaron vulnerabilidades conocidas en las dependencias auditables.

Se conserva la limitación del paquete interno cafeterias-uaa-api versión 0.1.0, no disponible en PyPI.

El resultado no acredita la ausencia de vulnerabilidades en todos los paquetes del sistema operativo ni en las bibliotecas JavaScript.

## 14. Verificaciones finales de calidad

| Indicador | Línea base | Después de B101 | Resultado final |
|---|---:|---:|---:|
| Pruebas aprobadas | 632 | 638 | 650 |
| Pruebas fallidas | 0 | 0 | 0 |
| Cobertura general | 94.00 % | 94.05 % | 94.12 % |

### Resultado final

| Indicador | Resultado |
|---|---:|
| Pruebas automatizadas | 650 aprobadas |
| Fallos | 0 |
| Advertencias | 1 |
| Tiempo de ejecución | 24.98 segundos |
| Instrucciones totales | 2312 |
| Instrucciones cubiertas | 2176 |
| Instrucciones pendientes | 136 |
| Cobertura general | 94.12 % |
| Cobertura mínima | 60 % |
| Cobertura de respuestas.py | 100 % |
| Cobertura de documentacion.py | 96 % |
| Ruff | All checks passed |

La advertencia corresponde a la deprecación conocida de Starlette TestClient relacionada con httpx.

La ejecución incluye las pruebas anteriores de autenticación, autorización, auditoría, criptografía, validación SQL/NoSQL y funcionalidad general.

## 15. Archivos modificados e incorporados

| Archivo o directorio | Cambio |
|---|---|
| `backend/src/cafeterias_api/dependencies.py` | Comprobaciones explícitas y excepción de persistencia |
| `backend/src/cafeterias_api/main.py` | Integración de controles y Swagger |
| `backend/src/cafeterias_api/security/manejadores_auditoria.py` | Encabezados en errores inesperados |
| `backend/src/cafeterias_api/security/respuestas.py` | Respuestas controladas y encabezados |
| `backend/src/cafeterias_api/security/documentacion.py` | Swagger local y CSP |
| `backend/src/cafeterias_api/static/swagger/` | Recursos y licencias |
| `backend/pyproject.toml` | Inclusión de recursos estáticos |
| `backend/tests/test_seg28_configuracion_segura.py` | Seis pruebas |
| `backend/tests/test_seg28_respuestas_seguras.py` | Doce pruebas |

No se modificaron los esquemas PostgreSQL ni MongoDB, las reglas de negocio, los roles de aplicación o los mecanismos JWT.

La modificación de respuestas HTTP 500 a 503 debe considerarse durante la integración final del cliente Flutter.

## 16. Evidencias

Directorio:

`docs/seguridad/evidencias/issue_175/`

### Capturas

| Archivo | Contenido |
|---|---|
| 01_zap_api_antes.png | Análisis inicial API |
| 02_zap_web_antes.png | Análisis inicial Swagger |
| 03_zap_api_despues.png | Revalidación API |
| 04_zap_web_despues.png | Revalidación Swagger |
| 05_comparacion_zap.png | Tabla antes/después |
| 06_comparacion_bandit.png | Comparación estática |
| 07_pip_audit_final.png | Auditoría de dependencias |
| 08_errores_http_controlados.png | Tratamiento de errores |
| 09_encabezados_http_seguros.png | Encabezados y recursos locales |
| 10_swagger_seguro_funcionando.png | Comprobación visual |
| 11_cobertura_general_final.png | Suite y cobertura |
| 12_estado_final_laboratorio.png | Recursos conservados |
| 13_hallazgos_residuales_y_recursos.png | Hallazgos residuales y recursos |

### Reportes originales y complementarios

- bandit_antes.json.
- bandit_despues.json.
- bandit_criptografia_antes.json.
- bandit_criptografia_despues.json.
- pip_audit_antes.json.
- pip_audit_despues.json.
- zap_api_antes.html.
- zap_api_antes.json.
- zap_api_despues.html.
- zap_api_despues.json.
- zap_web_antes.html.
- zap_web_antes.json.
- zap_web_despues.html.
- zap_web_despues.json.
- comparacion_zap.csv.
- dependencias_docker_antes.txt.
- dependencias_docker_despues.txt.
- registro_terminal_seg27_seg28_issue175.txt.

El registro de terminal constituye un extracto sanitizado de las salidas reales proporcionadas por la responsable.

## 17. Reproducción de la revalidación

Desde backend:

    python -m ruff check src tests scripts

    python -m pytest tests/test_seg28_configuracion_segura.py tests/test_seg28_respuestas_seguras.py -v

    python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60

    python -m bandit -r src/cafeterias_api

    python -m bandit scripts/demostrar_criptografia.py

    python -m pip_audit

Para repetir ZAP, construir la imagen corregida, utilizar el laboratorio Docker interno y repetir API Scan en modo seguro y Baseline Scan con la misma configuración documentada en SEG-27.

Los resultados deben guardarse con nombres diferentes para no sobrescribir las evidencias anteriores.

## 18. Limitaciones y riesgos residuales

- Las evaluaciones ZAP fueron pasivas y no constituyen una prueba de penetración exhaustiva.
- El entorno FastAPI utiliza datos DEMO sin persistencia PostgreSQL real.
- Las respuestas HTTP 503 permanecen para servicios no configurados.
- No se acredita el funcionamiento de todas las operaciones autenticadas sobre el despliegue definitivo.
- La política Swagger conserva style-src unsafe-inline.
- Las marcas temporales detectadas en JavaScript permanecen como hallazgo residual.
- No se acredita una evaluación integral de ReDoc.
- No se realizó una auditoría exhaustiva de todos los recursos JavaScript o paquetes del sistema operativo.
- El uso de recursos Swagger locales elimina la dependencia externa evaluada, pero requiere mantenerlos actualizados.
- Se conservan tres hallazgos bajos de Bandit entre el backend y el script criptográfico, justificados conforme a su contexto.
- pip-audit no pudo evaluar el paquete interno.
- La cobertura automatizada no garantiza ausencia de vulnerabilidades.
- No se acredita una prueba integral de extremo a extremo desde Flutter.
- Debe reevaluarse el despliegue definitivo con HTTPS, persistencia real y configuración distribuida.

## 19. Cumplimiento de la rúbrica

| Requisito | Evidencia |
|---|---|
| Corrección de hallazgos | Cambios en configuración, respuestas HTTP y Swagger |
| Nueva prueba sobre sistema propio | Revalidación del laboratorio Docker |
| Tabla antes/después | Comparaciones ZAP y Bandit |
| Evidencia de funcionamiento | HTTP 200 y pruebas automatizadas |
| Riesgos residuales | Evaluación contextual documentada |
| Reproducibilidad | Reportes, configuraciones y comandos |

## 20. Conclusión

Se corrigieron los tres hallazgos B101 identificados por Bandit y se fortalecieron las respuestas HTTP y la documentación Swagger.

La revalidación de ZAP mostró la desaparición de siete filas de hallazgos iniciales y una reducción de diez a cinco categorías de alertas por análisis.

Bandit pasó de cuatro a un hallazgo en el backend.

Se incorporaron 18 pruebas nuevas, alcanzando 650 pruebas aprobadas y una cobertura general del 94.12 %.

Los hallazgos residuales permanecen documentados sin ocultar advertencias ni afirmar ausencia absoluta de vulnerabilidades.

Los resultados satisfacen el objetivo de corrección y revalidación de SEG-28 dentro del alcance experimental establecido.

## 21. Trazabilidad

- Requisito: SEG-28.
- Issue: #175.
- Rama: `feature/seg27-seg28-vulnerabilidades`.
- Decisión técnica: DEC-053.
- Diagnóstico: `docs/seguridad/seg27_analisis_vulnerabilidades.md`.
- Evidencias: `docs/seguridad/evidencias/issue_175/`.
- Bitácora IA: `docs/bitacora_ia.md`.
- Estado: validado localmente; pendiente de integración.

## 22. Incidencia durante la integración continua

Durante la primera ejecución de GitHub Actions del PR #176 se obtuvieron 649 pruebas aprobadas y una fallida, con cobertura general del 94.47 %.

La prueba fallida correspondió a la disponibilidad del recurso local `swagger-ui-bundle.js`, que produjo HTTP 404.

Se identificó que la regla global `*.js` del archivo `.gitignore` impedía incorporar el recurso JavaScript al repositorio, aunque este se encontraba disponible en el entorno local de desarrollo.

Como medida correctiva se incorporó una excepción específica para el archivo Swagger, conservando las demás restricciones de Git.

No se modificaron las pruebas automatizadas, los controles HTTP, la política CSP ni los mecanismos de seguridad implementados.

La corrección se somete a una nueva ejecución de GitHub Actions antes de integrar el PR.

## Regularización de evidencias — Issue #181

Durante la consolidación de Seguridad se recuperaron los 17 reportes originales de Bandit, pip-audit, OWASP ZAP, la comparación CSV y las listas de dependencias Docker correspondientes a la evaluación del Issue #175.

Se incorporó una excepción específica para el archivo comparacion_zap.csv en .gitignore.

La recuperación corresponde a archivos conservados de las ejecuciones originales y no a una nueva ejecución de los análisis.

Los resultados técnicos previamente documentados se mantienen.

Esta regularización complementa las capturas y documentación integradas mediante el PR #176.