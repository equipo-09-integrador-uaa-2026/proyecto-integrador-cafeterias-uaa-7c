# SEG-06 — Análisis de riesgos asociados al uso de inteligencia artificial

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA
**Materia:** Seguridad en Sistemas de Cómputo I
**Responsable:** Valeria Bernal Salcedo
**Fecha:** 17 de noviembre de 2026
**Entrega:** Segunda
**Estado:** Propuesta, pendiente de revisión del equipo

## 1. Objetivo

Identificar los riesgos de confidencialidad, integridad y disponibilidad relacionados con el uso de herramientas de inteligencia artificial durante el desarrollo del proyecto Cafeterías UAA.

Se evalúan posibles fugas de información, código generado de manera insegura, dependencias vulnerables y decisiones técnicas que podrían aceptarse sin verificación.

Este análisis se enfoca en la IA utilizada como herramienta de apoyo al desarrollo. La aplicación actual no implementa un servicio de inteligencia artificial para sus usuarios.

## 2. Activos que deben protegerse

- Código fuente del backend Python y aplicación Flutter.
- Credenciales, tokens, certificados y llaves criptográficas.
- Configuraciones de infraestructura y bases de datos.
- Integridad de decisiones arquitectónicas y documentación.
- Información de usuarios y establecimientos cuando exista persistencia real.
- Disponibilidad de los servicios y procesos de desarrollo.

## 3. Criterios de evaluación

Se utiliza una valoración cualitativa inicial:

- **Probabilidad baja:** el escenario requiere condiciones poco frecuentes o controles previos ya establecidos.
- **Probabilidad media:** el escenario puede ocurrir durante el desarrollo ordinario.
- **Probabilidad alta:** el escenario tiene exposición recurrente o ausencia de controles relevantes.

El impacto se clasifica como bajo, medio o alto según las consecuencias sobre la información y el funcionamiento del sistema.

Las valoraciones son estimaciones preliminares del equipo y deberán revisarse con las demás integrantes.

## 4. Matriz de riesgos de IA

| ID | Riesgo identificado | Propiedad CIA afectada | Probabilidad | Impacto | Medidas de mitigación |
|---|---|---|---|---|---|
| IA-01 | Compartir accidentalmente contraseñas, tokens, llaves o datos personales con una herramienta de IA | Confidencialidad | Media | Alto | No introducir secretos ni datos personales reales en prompts; utilizar ejemplos sintéticos; mantener archivos sensibles fuera de Git; revisar los materiales antes de compartirlos |
| IA-02 | Incorporar código generado por IA que contenga errores o vulnerabilidades | Integridad y disponibilidad | Media | Alto | Revisión humana del código, pruebas automatizadas, Ruff, Bandit y validación de los Pull Requests |
| IA-03 | Instalar dependencias vulnerables sugeridas durante el desarrollo asistido | Confidencialidad, integridad y disponibilidad | Media | Alto | Auditoría mediante pip-audit, revisión de dependencias y actualización de versiones vulnerables |
| IA-04 | Aceptar decisiones de arquitectura, seguridad o distribución sin comprobarlas | Integridad y disponibilidad | Media | Alto | Registrar decisiones DEC-XXX, contrastarlas con requisitos y pruebas reales, mantener estado Propuesta hasta la ratificación del equipo |
| IA-05 | Confundir registros sintéticos producidos con ayuda de IA con datos oficiales o pruebas de infraestructura real | Integridad | Media | Medio | Identificar expresamente los datos como sintéticos, separar archivos generados y documentar las limitaciones de las pruebas |
| IA-06 | Perder trazabilidad sobre los aportes de IA al repositorio | Integridad y responsabilidad del proceso | Media | Medio | Registrar los usos relevantes en la bitácora, identificar commits asistidos y conservar enlaces a Issues, PR y evidencias |

## 5. Controles y evidencias actuales

### 5.1. Protección de información confidencial

El repositorio incorpora reglas `.gitignore` para excluir archivos de configuración local, llaves y otros materiales sensibles.

La carta de uso de IA de la primera entrega establece que no deben compartirse secretos ni información personal real.

**Limitación:** la existencia de estas reglas no demuestra por sí misma que se haya realizado una auditoría completa de secretos o del historial de Git.

### 5.2. Revisión de código y pruebas

El proyecto cuenta con GitHub Actions, Ruff, pytest y Bandit.

La ejecución documentada del Issue #7 registró 92 pruebas aprobadas y 98.06 % de cobertura.

**Limitación:** las pruebas y escaneos automáticos no garantizan ausencia de vulnerabilidades. La revisión humana debe conservarse como control adicional.

### 5.3. Vulnerabilidades en dependencias

Durante el Issue #7, pip-audit detectó vulnerabilidades conocidas en setuptools 79.0.1.

Se actualizó la versión utilizada en el workflow y una ejecución posterior de GitHub Actions informó una auditoría satisfactoria.

Este caso constituye evidencia concreta de detección y tratamiento de un riesgo relacionado con dependencias del proyecto.

### 5.4. Validación de decisiones técnicas

El equipo mantiene `docs/registro_decisiones.md`, donde se identifican decisiones arquitectónicas aceptadas y propuestas.

Las decisiones pendientes de ratificación no deben considerarse definitivas por haber sido sugeridas por IA.

### 5.5. Información sintética y documentación

Los ejercicios de limpieza con pandas y generación de 100 000 eventos trabajan con información ficticia.

La documentación distingue los resultados de Python de pruebas reales de fragmentación, replicación o rendimiento de PostgreSQL.

## 6. Tratamiento y verificación pendiente

| Riesgo | Acción que debe comprobarse | Evidencia |
|---|---|---|
| IA-01 | Revisar archivos sensibles versionados y prácticas para compartir información | Revisión de Git y política de secretos |
| IA-02 | Mantener pruebas y revisión humana de PR | Logs de CI y revisión registrada |
| IA-03 | Ejecutar auditoría de dependencias en cada cambio relevante | Resultado de pip-audit |
| IA-04 | Obtener ratificación de decisiones importantes | Registro DEC actualizado |
| IA-05 | Verificar identificación de datos sintéticos | Scripts y documentación |
| IA-06 | Confirmar correspondencia entre bitácora, commits e Issues | Bitácora y enlaces verificables |

Los riesgos permanecen sujetos a seguimiento. No se considera que su eliminación esté garantizada por los controles propuestos.

## 7. Responsabilidades

**Valeria Bernal Salcedo:** elaboración y mantenimiento de este análisis de riesgos asociados a IA, recopilación de evidencias del backend y seguimiento de hallazgos.

**Valeria Paola Chávez Flores y Vanessa Carolina Torres Rojas:** revisión técnica del análisis, validación de los riesgos que afectan a sus componentes y participación en SEG-34.

La aceptación final corresponde a la revisión conjunta del equipo.

## 8. Conclusión

La inteligencia artificial puede apoyar el desarrollo del sistema, pero también puede introducir riesgos de divulgación de información, código inseguro, dependencias vulnerables y decisiones incorrectas.

El proyecto ya cuenta con controles técnicos y documentales relevantes, como pruebas automatizadas, auditoría de dependencias y bitácora de IA.

Sin embargo, es necesario mantener la revisión humana y comprobar periódicamente la eficacia de los controles, especialmente antes de integrar nuevas funcionalidades o desplegar servicios.

## 9. Referencias

- NIST. *Artificial Intelligence Risk Management Framework: Generative Artificial Intelligence Profile*. https://www.nist.gov/publications/artificial-intelligence-risk-management-framework-generative-artificial-intelligence
- OWASP. *Secure Coding with AI Cheat Sheet*. https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html
- OpenSSF. *Security-Focused Guide for AI Code Assistant Instructions*. https://best.openssf.org/Security-Focused-Guide-for-AI-Code-Assistant-Instructions.html
- Documentación interna: `docs/bitacora_ia.md`, `docs/registro_decisiones.md`, `docs/python/ci_seguridad_python.md` y carta de uso de IA de la primera entrega.