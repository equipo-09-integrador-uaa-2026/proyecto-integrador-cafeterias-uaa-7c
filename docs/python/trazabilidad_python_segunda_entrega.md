# Trazabilidad del componente Python — Segunda entrega

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA
**Fecha:** 17 de noviembre de 2026
**Responsable:** Valeria Bernal Salcedo
**Issue relacionado:** #8
**Rúbrica:** PY-05

## 1. Objetivo

Consolidar la trazabilidad de las actividades de Python desarrolladas durante la segunda entrega mediante GitHub Issues, ramas de trabajo, Pull Requests, commits, evidencias y documentación.

## 2. Actividades integradas

| Issue | Funcionalidad | PR | Estado |
|---|---|---|---|
| #2 | Arquitectura modular FastAPI y programación orientada a objetos | #9 | Fusionado |
| #3 | API REST de catálogo y OpenAPI | #10 | Fusionado |
| #4 | Excepciones, validaciones y pruebas | #11 | Fusionado |
| #5 | Lectura/escritura JSON y CSV, limpieza pandas | #12 | Fusionado |
| #6 | Generación de 100 000 eventos sintéticos | #13 | Fusionado |
| #7 | GitHub Actions, Ruff, pytest, Bandit y pip-audit | #14 | Fusionado |

Los cambios se desarrollaron en ramas separadas y se integraron mediante Pull Requests hacia `main`.

## 3. Resultados técnicos

El backend incorpora una API FastAPI de consulta, modelos de dominio, repositorios y servicios, manejo controlado de excepciones, procesos de archivos, limpieza de datos y generación de registros sintéticos.

La ejecución de GitHub Actions del Issue #7 registró:

- 92 pruebas aprobadas.
- Cobertura total de 98.06 %.
- Ruff aprobado.
- Bandit aprobado según los umbrales configurados.
- pip-audit aprobado después de corregir las vulnerabilidades detectadas inicialmente en setuptools.

Las ejecuciones posteriores pueden variar al incorporarse nuevas funcionalidades o actualizarse las dependencias.

## 4. Documentación y evidencias

La documentación se mantiene dentro de `docs/`, incluyendo:

- `arquitectura_python.md`
- `contrato_api.md`
- `manejo_errores_python.md`
- `procesamiento_datos_python.md`
- `datos_sinteticos_python.md`
- `ci_seguridad_python.md`
- `registro_decisiones.md`
- `bitacora_ia.md`

Las evidencias de ejecución se encuentran en `docs/python/evidencias_python/`.

## 5. Revisión y trazabilidad en GitHub

Los PR #9 al #14 aparecen fusionados en GitHub.

La consulta de revisiones formales no muestra registros de aprobación para dichos PR. Por lo tanto, no se declara que exista evidencia verificable de aprobación formal en GitHub, aunque los issues hayan sido marcados como revisados.

Para el Issue #8 se solicitará una revisión registrada de otra integrante antes de fusionar el PR documental.

## 6. Uso de inteligencia artificial

Se utilizó ChatGPT como asistencia para revisar requisitos, organizar implementaciones, elaborar código, preparar pruebas y documentar resultados.

La ejecución local, los commits y la integración a GitHub estuvieron a cargo de la responsable.

Las actividades relevantes se detallan en `docs/bitacora_ia.md`.

## 7. Limitaciones

La integración realizada comprende principalmente el prototipo Python y sus verificaciones.

No constituye evidencia de integración completa con Flutter, autenticación real, transacciones PostgreSQL ni fragmentación y replicación física entre nodos.

Las decisiones técnicas aún no ratificadas conservan el estado Propuesta.

## 8. Conclusión

El componente Python cuenta con un historial verificable de desarrollo, pruebas, controles automatizados y documentación correspondiente a la segunda entrega.

La trazabilidad permite localizar las implementaciones y sus evidencias, además de identificar las actividades de integración que continúan pendientes.

**Referencia:** Issue #8 y DEC-010.