# Cierre técnico de Programación Python — Cafeterías UAA

**Fecha:** 05/12/2026. **Versión auditada:** `main`, `b134dc0108d45928a9557eacf108f4468e20158a`. **Issue:** #210. Entorno local Windows, Python 3.14.7, entorno virtual; FastAPI Docker con configuración TLS complementaria. Resultados locales aportados por la responsable en PowerShell; CI consultado en GitHub. No incluye credenciales, tokens ni datos personales.

## 1. Matriz de requisitos de Python

| Requisito | Implementación y evidencia | Referencia |
|---|---|---|
| Módulos, paquetes, venv, PEP 8 y Git | `backend/src/cafeterias_api/`, `pyproject.toml`, Ruff, Issues y PR | [Arquitectura](arquitectura_python.md), [README](../../README.md) |
| Excepciones, try-except-else-finally y pytest | `etl/lectura_json.py`, excepciones de dominio y 718 pruebas aprobadas; 90.53 % local | [Manejo de errores](manejo_errores_python.md) |
| JSON, CSV, context managers y pandas | `etl/archivos.py`, `etl/lectura_json.py`, `etl/limpieza.py`, scripts de demostración | [Procesamiento](procesamiento_datos_python.md) |
| POO, encapsulamiento, herencia, polimorfismo, type hints y SOLID | `domain/models.py`, `domain/usuarios.py`, servicios, contratos y repositorios; pruebas de sustitución | [POO y SOLID](poo_solid_seguridad.md) |
| DB-API 2.0 y transacciones; pymongo | Psycopg, repositorios PostgreSQL, INT-04, MongoDB y contraste pandas con 100 000 eventos | [INT-04](../integracion/integracion_postgresql_distribuido_int04.md), [MongoDB](analitica_mongodb.md) |
| Tres gráficas Matplotlib y análisis | pandas y Matplotlib sobre catálogo PostgreSQL, ruta protegida y pantalla Flutter; PR #219 y #225 | [Gráficas e integración](analisis_catalogo_flutter_cierre.md) |
| API REST, autenticación, autorización y validación SQL/NoSQL | FastAPI, JWT, Pydantic, SQL parametrizado, validación de documentos y pruebas negativas | [Auditoría](auditoria_funcional_api_final.md), [POO y seguridad](poo_solid_seguridad.md) |
| Contenedores y secretos externos | Dockerfile, Compose y overlay TLS; volumen persistente, raíz de solo lectura, cuenta no root y configuración privada | [Docker](docker_fastapi.md), [Hardening](hardening_docker_final.md) |
| CI, dependencias y generador de 100 000 registros | GitHub Actions, Ruff, pytest, Bandit, pip-audit, generador CSV reproducible | [CI](ci_seguridad_python.md), [Sintéticos](datos_sinteticos_python.md) |

## 2. Verificación definitiva de la versión auditada

| Prueba | Resultado |
|---|---|
| Docker Compose con overlay TLS | Construcción y recreación de API satisfactorias; healthy |
| `/ready` | `listo / postgresql / disponible` |
| Imagen de catálogo antes y después de recrear | Misma ruta; HTTP 200 y `image/webp` en ambos casos |
| MongoDB vs pandas | Consultas por tipo, resultados por campus y duraciones promedio coincidentes; 100 000 eventos verificados |
| Ruff | All checks passed! |
| pytest local | 718 passed, 1 warning, 18.10 s; cobertura 90.53 % (2787 sentencias, 264 sin cubrir) |
| Bandit `-ll -ii` | Sin hallazgos medios o altos; 7530 líneas analizadas, 1 hallazgo de severidad baja en métricas, 0 archivos omitidos |
| pip-audit | No known vulnerabilities found; paquete local `cafeterias-uaa-api` (0.1.0) omitido por no estar en PyPI |
| CI de main | 718 pruebas, 91.04 % de cobertura; Ruff, Bandit y pip-audit aprobados. [Ejecución 47477990194](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47477990194) |

La advertencia de Starlette/httpx no produjo pruebas fallidas. El umbral de 60 % se supera en ambos entornos. Las diferencias de cobertura se registran sin atribuir una causa específica no comprobada. Las pruebas automatizadas no equivalen a una auditoría exhaustiva de seguridad ni a una ejecución de todos los flujos distribuidos. En `postgres_distribuido`, `/ready` comprueba N0 y las tres conexiones de pedidos, no todas las cuentas de servicio ni MongoDB; esta ejecución local utilizó `postgres`. La prueba de imagen acredita persistencia de una imagen existente, no todas las imágenes; la subida HTTP 200 se acreditó previamente en #138. Los resultados previos de #210 registran 9/9 conexiones locales TLS y 19/19 restricciones verificadas; INT-04 acredita por separado 20 conexiones distribuidas.

## 3. Reproducción de comprobaciones

Desde `backend/` y con `.venv` activa, Docker Desktop disponible y configuración privada ya preparada:

```powershell
python -m ruff check .
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60 -q
python -m bandit -r src/cafeterias_api -ll -ii
python -m pip_audit --local
python scripts/verificar_indicadores_mongodb.py
docker compose -f compose.yaml -f compose.tls.yaml ps
Invoke-RestMethod http://127.0.0.1:8001/health
Invoke-RestMethod http://127.0.0.1:8001/ready
```

Para verificar persistencia, utilizar una ruta de imagen existente de prueba, consultar su estado y tipo de contenido, recrear solo la API con `docker compose -f compose.yaml -f compose.tls.yaml up -d --build --force-recreate api` y repetir el GET. No eliminar volúmenes, ejecutar contra nodos ajenos ni compartir el archivo `.env`. El script MongoDB requiere el CSV original y su colección correspondiente; no vaciar colecciones si no coinciden.

## 4. Alcance del cierre y trazabilidad

- #210: completadas las comprobaciones técnicas previstas; cierre formal tras integrar esta documentación.
- #216, #219, #223 y #225: integrados en main. La pantalla de análisis usa tres PNG generados por FastAPI a partir de PostgreSQL, no imágenes estáticas.
- #228 / #229: según bitácora, migración local y respuesta real de nombre/comentario verificadas; rama con 720 pruebas y 91.05 % en CI ([ejecución 47482665864](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47482665864)). Al corte el PR sigue abierto; estos resultados no pertenecen a main. Coordinación de Flutter y fragmentos pendiente.
- INT-01, INT-02 e INT-06: ensayo integral por perfiles, carga final y verificación multiplataforma compartidos con el equipo. El esquema de cargos pendientes no acredita por sí solo un ciclo completo en API. La web de GitHub Pages se publica en modo demo según README; no confundirla con cliente conectado.
- La analítica MongoDB de eventos sintéticos no constituye telemetría automática de usuarios reales. El catálogo de PostgreSQL puede contener datos sintéticos, pero las gráficas se generan de registros efectivamente consultados.
- Este cierre técnico no declara que todos los requisitos de las cuatro materias, permisos de profesores o defensa estén acreditados. El video se prepara al finalizar la integración.

## 5. Uso de IA

ChatGPT apoyó la revisión de evidencia, comparación de requisitos y preparación de documentación; la responsable ejecutó localmente las comprobaciones. Mantener las verificaciones y limitaciones aquí registradas, actualizar la bitácora y someter los cambios documentales a revisión humana antes de fusionar. No se incorporan cambios de código ni modificaciones de bases de datos en este cierre documental.
