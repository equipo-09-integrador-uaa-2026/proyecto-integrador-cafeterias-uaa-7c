# Integración continua y análisis de seguridad del backend Python

> **Nota de vigencia:** las cifras de este documento corresponden a la configuración y primeras ejecuciones de CI (Issue #7). Las últimas pruebas locales conocidas de la tercera entrega se resumen en [`cierre_tercera_entrega.md`](cierre_tercera_entrega.md): 310 pruebas, 93.83 % de cobertura y auditorías con limitaciones explícitas. Verificar el estado de GitHub Actions en `main` para el PR de cierre antes de darlo por concluido.

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA
**Responsable:** Valeria Bernal Salcedo
**Fecha:** 2026-11-17
**Issue relacionado:** #7
**Rúbrica:** PY-31, PY-32, PY-33, PY-34 y PY-35

## 1. Objetivo

Automatizar las comprobaciones de calidad, pruebas y seguridad del backend Python mediante GitHub Actions.

La finalidad es detectar problemas antes de integrar cambios en la rama principal del proyecto, manteniendo un proceso reproducible de verificación.

## 2. Configuración del workflow

El archivo `.github/workflows/python-ci.yml` define el workflow denominado `Python CI`.

Se ejecuta automáticamente ante eventos `push` en las ramas configuradas y ante Pull Requests dirigidos a `main`. También permite ejecución manual mediante `workflow_dispatch`.

El entorno de ejecución utiliza Ubuntu y Python 3.11.

Las dependencias de desarrollo se instalan a partir de `backend/pyproject.toml`.

El workflow solicita permisos de lectura del repositorio y no requiere secretos del proyecto.

## 3. Herramientas implementadas

| Herramienta | Requisito | Función |
|---|---|---|
| GitHub Actions | PY-31 | Automatizar verificaciones |
| Ruff | PY-32 | Analizar estilo y calidad |
| pytest y pytest-cov | PY-33 | Ejecutar pruebas y medir cobertura |
| Bandit | PY-34 | Detectar posibles problemas de seguridad en el código |
| pip-audit | PY-35 | Identificar vulnerabilidades conocidas en dependencias |

La cobertura mínima configurada es del 60 %. El workflow falla cuando pytest no alcanza dicho porcentaje.

Bandit se ejecuta con las opciones `-ll -ii`, que establecen los umbrales de severidad y confianza para los hallazgos reportados.

pip-audit audita las dependencias instaladas en el entorno de ejecución.

## 4. Primera ejecución del workflow

**Commit evaluado:** `3fc2ce2`
**Fecha:** 17 de noviembre de 2026
**Resultado:** Failure

La ejecución confirmó:

- Ruff: aprobado.
- pytest: 92 pruebas aprobadas.
- Cobertura total: 98.06 %.
- Bandit: aprobado según los umbrales configurados.
- pip-audit: fallido por vulnerabilidades detectadas en `setuptools 79.0.1`.

Bandit informó un hallazgo de severidad baja, que no provocó el fallo con los umbrales establecidos. Este aviso debe distinguirse de una ausencia absoluta de hallazgos.

La ejecución de pip-audit identificó avisos `PYSEC-2026-3447` y `GHSA-xmj3-9gf7-h52w`, asociados a la versión instalada de setuptools.

El informe señaló versiones corregidas `83.0.0` y `84.1.0`, respectivamente.

## 5. Corrección aplicada

Se modificó el paso de actualización de herramientas para instalar `setuptools>=84.1.0` antes de instalar las dependencias del proyecto.

La medida busca eliminar las versiones afectadas identificadas por pip-audit.

No se deshabilitó el análisis de dependencias ni se incorporaron exclusiones para ocultar las vulnerabilidades.

### Verificación posterior

**Commit de corrección:** d26982d
**Enlace de la nueva ejecución:** https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/44192352440
**Estado final:** Success

| Verificación | Resultado posterior |
|---|---|
| Instalación de dependencias | Success |
| Ruff | Aptobado |
| pytest | 92 pruebas aprobadas |
| Cobertura | 98.06 % |
| Bandit |  aprobado según los umbrales configurados |
| pip-audit | Aprobado sin vulnerabilidades encontradas |

La aceptación de este issue depende de comprobar una ejecución satisfactoria en GitHub Actions, no únicamente de haber creado el archivo YAML.

## 6. Interpretación de las comprobaciones

**Ruff:** verifica reglas seleccionadas de estilo y calidad del código Python. No sustituye una revisión funcional.

**pytest:** ejecuta las pruebas automatizadas disponibles. Las pruebas aprobadas no garantizan que el sistema carezca de errores.

**pytest-cov:** mide qué proporción del código está cubierta por las pruebas según la configuración.

**Bandit:** identifica patrones potencialmente inseguros. Los avisos deben revisarse considerando el contexto y la severidad.

**pip-audit:** permite identificar vulnerabilidades conocidas en dependencias. Una auditoría satisfactoria no significa que no puedan aparecer vulnerabilidades nuevas.

## 7. Evidencias

Las capturas de ejecución se almacenan en `docs/python/evidencias_python/`.

Se conservan evidencias de:

- Estado general de GitHub Actions.
- Pruebas y cobertura.
- Ruff.
- Bandit.
- pip-audit.

Los logs de GitHub constituyen la fuente principal de verificación.

## 8. Limitaciones

El workflow realiza comprobaciones automáticas del componente Python, pero no reemplaza las revisiones de código por otra integrante.

No valida todavía el funcionamiento integrado de Flutter, PostgreSQL o MongoDB.

El análisis de Bandit utiliza umbrales de severidad y confianza; se recomienda revisar también los avisos de menor severidad.

Las versiones de dependencias pueden requerir actualizaciones posteriores cuando se publiquen nuevas vulnerabilidades.

## 9. Conclusión

Se implementó un flujo de integración continua para automatizar pruebas, control de cobertura, análisis estático de seguridad y auditoría de dependencias.

La ejecución inicial permitió detectar una dependencia vulnerable. Su corrección y la posterior verificación en GitHub Actions forman parte de las evidencias del Issue #7.

**Referencias:** Issue #7, DEC-010 y DEC-011.