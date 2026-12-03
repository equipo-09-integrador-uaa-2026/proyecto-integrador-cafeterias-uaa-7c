# Despliegue local de FastAPI con Docker Compose

**Proyecto:** Sistema de Cafeterías Universitarias UAA
**Materia:** Programación Python — entrega final
**Responsable:** Valeria Bernal Salcedo
**Fecha de validación local:** 02/12/2026
**Issue:** #156
**Rama:** `feature/python-docker-fastapi`
**Alcance:** laboratorio local en Windows y Docker Desktop; no constituye despliegue público ni arquitectura distribuida operativa.

## 1. Objetivo y componentes

Empaquetar el backend existente de FastAPI en un contenedor reproducible mediante Docker Compose, manteniendo sus conexiones con el PostgreSQL local existente y conservando las imágenes subidas en un volumen persistente. No se crea otra instancia de PostgreSQL ni se modifica la infraestructura MongoDB de Ingeniería de Datos.

**Archivos de implementación:**

- `backend/Dockerfile`: imagen `python:3.11-slim-bookworm`, instalación del paquete desde `pyproject.toml` y `src/`, Uvicorn sin recarga automática y proceso con UID/GID 10001.
- `backend/.dockerignore`: excluye secretos, entornos virtuales, datos privados e infraestructura no necesaria para la construcción.
- `backend/compose.yaml`: proyecto `cafeterias-python`, servicio `api`, puerto `127.0.0.1:8001:8000`, healthcheck HTTP a `/health` y volumen `imagenes_productos`.
- `backend/.env.example`: variables de ejemplo sin contraseñas reales.
- `backend/.env`: configuración privada, ignorada por Git.

## 2. Arquitectura de ejecución

```text
Flutter web / Swagger / PowerShell en Windows
                |
       http://127.0.0.1:8001
                |
         Docker Desktop
   Proyecto Compose: cafeterias-python
                |
   Contenedor API FastAPI, puerto 8000
       Python 3.11, UID 10001
          /           \
         /             \
Volumen Docker         host.docker.internal:5432
imagenes_productos     PostgreSQL 18.7 en Windows
/app/uploads/productos  BD cafeterias_uaa_dev
                       Cuentas SQL restringidas
```

El puerto 8000 del contenedor solo se publica en `127.0.0.1:8001` del anfitrión. La infraestructura analítica independiente utiliza `backend/mongodb/compose.yaml`, con nombre de proyecto `cafeterias-analitica`; no se incorpora como servicio a este nuevo Compose.

La variable `CAFETERIAS_UPLOAD_DIR=/app/uploads/productos` conecta el servicio de imágenes de la API con el volumen nombrado. El volumen persiste cuando se recrea el contenedor, excepto si se elimina explícitamente.

## 3. Requisitos previos

- Docker Desktop activo, motor de contenedores Linux y Docker Compose.
- PostgreSQL local existente, con base `cafeterias_uaa_dev`, cuentas SQL restringidas y permisos ya configurados.
- Carpeta `backend/` del repositorio con `pyproject.toml` y `src/cafeterias_api/`.
- Archivo privado `backend/.env`, basado en `backend/.env.example`, sin registrar credenciales en Git.

Para conectar con la base del host se configura `CATALOGO_DATA_SOURCE=postgres` y las variables `DATABASE_URL`, `DATABASE_URL_AUTH`, `DATABASE_URL_PEDIDOS`, `DATABASE_URL_WRITE`, `DATABASE_URL_REGISTRO`, `DATABASE_URL_RESPONSABLES`, `DATABASE_URL_FOROS` y `DATABASE_URL_FOROS_WRITE` según los servicios requeridos. En las URL de conexión dentro del contenedor se utiliza `host.docker.internal` en lugar de `127.0.0.1` como destino de PostgreSQL del host. Las contraseñas permanecen en `.env` privado y deben codificarse correctamente si contienen caracteres reservados en una URL.

`CAFETERIAS_JWT_SECRET` y `CAFETERIAS_CORS_ORIGINS` también se configuran fuera del código. No se comparten sus valores privados en evidencias.

## 4. Construcción y operación

Ejecutar desde `backend/` en PowerShell:

```powershell
docker --version
docker compose version
docker compose config --quiet
docker compose build api
docker compose up -d api
docker compose ps
```

Tras modificar `.env`, recrear solo la API:

```powershell
docker compose config --quiet
docker compose up -d --force-recreate api
docker compose ps
```

Comprobaciones funcionales:

```powershell
Invoke-RestMethod http://127.0.0.1:8001/health
Invoke-RestMethod http://127.0.0.1:8001/api/v1/campus
Invoke-RestMethod http://127.0.0.1:8001/api/v1/establecimientos
Invoke-RestMethod http://127.0.0.1:8001/api/v1/productos
docker compose exec api python --version
docker compose exec api id
docker compose logs --tail 30 api
```

Swagger: `http://127.0.0.1:8001/docs`.

Para detener únicamente este proyecto, si fuera necesario: `docker compose stop api`. No utilizar `docker compose down -v`, pues elimina sus volúmenes. No ejecutar comandos de borrado sobre los recursos de Ingeniería de Datos.

## 5. Resultados de las verificaciones locales

**Resultados observados en la terminal o confirmados por la responsable el 02/12/2026:**

| Comprobación | Evidencia / resultado |
|---|---|
| Construcción Docker | Imagen `cafeterias-uaa-api:local` creada correctamente. |
| Contenedor | `cafeterias-python-api-1` llegó al estado `Up (healthy)`; publicación `127.0.0.1:8001->8000/tcp`. |
| Runtime y privilegios | Python `3.11.18`; `uid=10001 gid=10001 groups=10001`. |
| Healthcheck/Swagger | `GET /health`, `/docs` y `/openapi.json` con HTTP 200. |
| Catálogo en modo demo | Tres productos sintéticos servidos correctamente antes de conectar PostgreSQL. |
| PostgreSQL en Windows | `psql` 18.7; base `cafeterias_uaa_dev`; puerto 5432; `listen_addresses='*'`. |
| Conexión de contenedor a host | `host.docker.internal` resuelto y conexión TCP al puerto 5432 satisfactoria. |
| Conexión PostgreSQL autenticada | Consulta `SELECT current_database(), current_user` devolvió `('cafeterias_uaa_dev', 'cafeterias_api')`. |
| Lecturas reales | Campus Central, Posta Zootécnica y Campus Sur, establecimientos de demostración y catálogo con UUID. Producto `Molletes DEMO`: 3550 centavos. |
| Identidad | Inicio de sesión JWT y consulta de `/api/v1/auth/me` satisfactorios en Swagger, según la responsable. |
| Autorización/otros endpoints | La responsable confirmó las pruebas de lectura, permisos y endpoints programadas en Swagger. Conservar capturas y códigos HTTP concretos para la evidencia. |
| Imágenes heredadas | Windows contenía `c83436ae2a3c4f70a0851cfa0c49dcc2.webp` (39312 bytes); Docker inicialmente tenía 0 imágenes, y GET devolvía 404. El archivo fue copiado con `docker cp` y se ajustó su propietario. **Pendiente registrar resultado del GET posterior a la copia.** |
| Volumen persistente | Archivo `.prueba_persistencia` creado por UID 10001, recuperado con contenido `ok` después de `docker compose up -d --force-recreate api` y eliminado posteriormente. |

La comprobación de `docker compose ps` inmediatamente después de una recreación puede mostrar `health: starting`; verificar nuevamente para comprobar que llega a `healthy` antes de guardar la captura definitiva.

**Pendiente de adjuntar/verificar en el cierre del Issue:** GET de imagen copiada (esperado HTTP 200), aislamiento de MongoDB observado sin modificar sus recursos, ejecución actualizada de Ruff/pytest/Bandit/pip-audit y estado del PR en GitHub Actions. No consignar resultados que no se hayan ejecutado.

## 6. Compatibilidad y aislamiento respecto de MongoDB

El Compose de la API es `backend/compose.yaml` con nombre `cafeterias-python`. El Compose analítico existente es `backend/mongodb/compose.yaml` con nombre `cafeterias-analitica`. Sus servicios, puertos y volúmenes tienen alcance de proyecto separado. La API publica solo el puerto 8001 del anfitrión y MongoDB declara el puerto 27018, por lo que no hay conflicto de publicación en los archivos revisados.

Para comprobar recursos existentes sin iniciarlos, detenerlos ni eliminarlos:

```powershell
docker compose ls -a
docker ps -a --filter "label=com.docker.compose.project=cafeterias-analitica" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
docker volume ls --filter "label=com.docker.compose.project=cafeterias-analitica"
```

Registrar el resultado observado. La independencia de la configuración no demuestra por sí misma una prueba de conectividad de FastAPI a MongoDB, integración de analítica ni disponibilidad de los nodos de bases de datos distribuidas.

## 7. Evidencias

- `01_docker_versiones.png`
- `02_imagen_construida.png`
- `03_health_docker.png`
- `04_catalogo_postgresql.png`
- `05_persistencia_volumen.png`
- `06_aislamiento_mongodb.png`

## 8. Limitaciones y seguridad

1. El laboratorio usa una sola instancia PostgreSQL instalada en Windows; no prueba fragmentación, réplica, failover ni un clúster completo desde FastAPI.
2. `host.docker.internal` es una facilidad del entorno Docker Desktop; la configuración debe adaptarse a otros sistemas anfitriones.
3. `GET /health` devuelve datos estáticos de demostración. El HTTP 200 acredita que la aplicación responde, pero no verifica disponibilidad real de PostgreSQL.
4. La API se publica en HTTP y solo en loopback para el laboratorio. No equivale a HTTPS/TLS de producción, ni acredita cifrado de conexiones SQL.
5. PostgreSQL reportó `listen_addresses='*'`; revisar firewall, `pg_hba.conf`, redes y superficie de escucha antes de exponer un entorno fuera de la computadora.
6. `.env` no se versiona y no se incluye como fuente en la imagen; sin embargo, las variables de entorno del contenedor pueden ser accesibles a quienes administran Docker. No sustituye un administrador de secretos para producción.
7. Las imágenes almacenadas antes de Docker requieren migrarse al volumen. La presencia de una ruta en PostgreSQL no prueba que el archivo correspondiente exista. No todas las referencias heredadas se validaron.
8. El volumen se conserva al recrear el contenedor, pero no reemplaza una política de respaldos ni garantiza consistencia transaccional entre PostgreSQL y el sistema de archivos.
9. El UID 10001 reduce privilegios del proceso, pero no acredita endurecimiento integral del contenedor, límites de recursos ni aislamiento de producción.
10. La comprobación local no demuestra despliegue público, integración extremo a extremo con todos los clientes Flutter ni automatización operativa de la analítica MongoDB.

## 9. Calidad, cierre y trazabilidad

Ejecutar desde `backend/`, conservando resultados reales:

```powershell
python -m ruff check .
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
python -m bandit -r src/cafeterias_api -ll -ii
python -m pip_audit --local
```

Revisar también `docker compose config --quiet`, `docker compose ps`, los endpoints en Swagger, el GET de imagen y la separación con MongoDB. Confirmar que `backend/.env` no figura entre archivos seguidos por Git.

**Trazabilidad:** Issue #156; rama `feature/python-docker-fastapi`; archivo de CI `.github/workflows/python-ci.yml`; bitácora `docs/bitacora_ia.md`; decisión `DEC-044` (verificar numeración frente al estado final de `main`); PR y commit por registrar tras la revisión.

> **Cierre confirmado — 02/12/2026:** El PR #157 fue fusionado a `main` y el Issue #156 se cerró. El workflow Python CI del commit integrado terminó satisfactoriamente: 582 pruebas aprobadas, cobertura 94.26 %, Ruff aprobado, Bandit aprobado con el umbral configurado y pip-audit sin vulnerabilidades conocidas detectadas. Las pruebas locales previas confirmaron que Docker funciona con PostgreSQL, autenticación y un volumen persistente. Las observaciones históricas de verificación pendiente corresponden al momento anterior a la fusión.

**Uso de IA:** ChatGPT asistió en la revisión, el diseño de Docker Compose, comandos de validación y borradores documentales. La responsable creó y probó los archivos localmente, ejecutó las operaciones Docker/PostgreSQL y revisó manualmente las respuestas. No se compartieron secretos ni se modificó directamente la infraestructura del equipo mediante IA.
