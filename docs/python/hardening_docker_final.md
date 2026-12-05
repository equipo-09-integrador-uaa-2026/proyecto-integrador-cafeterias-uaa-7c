# Hardening de Docker Compose para FastAPI

**Proyecto:** Cafeterías UAA · Programación Python / Seguridad  
**Issue:** #210 · **Rama:** `feature/python-hardening-compose-final`  
**Estado:** Verificación local y CI satisfactorios en los controles indicados; persisten comprobaciones de escritura, volumen y Swagger.

## Alcance

Este incremento endurece únicamente `backend/compose.yaml` y deshabilita ReDoc en FastAPI. No modifica contenedores PostgreSQL/MongoDB, datos, roles SQL ni secretos.

Controles:
- `read_only: true` en la raíz del contenedor.
- `user: "10001:10001"`, `cap_drop: [ALL]`, `security_opt: [no-new-privileges:true]`.
- `mem_limit: 1g` y `pids_limit: 128` (valores de laboratorio sujetos a revisión si se observan límites insuficientes).
- `tmpfs` en `/tmp` de 128 MiB con `nosuid,nodev`; `MPLCONFIGDIR` y `XDG_CACHE_HOME` apuntan a ubicaciones temporales, para permitir escritura de caché sin habilitar la raíz.
- Volumen nombrado `imagenes_productos` montado en `/app/uploads/productos` y conservado al recrear.
- Mantiene la publicación solamente en `127.0.0.1:8001`, el healthcheck `/health` y Swagger en `/docs`; `/redoc` devuelve 404.
- El Dockerfile ya ejecuta la aplicación sin root. Los certificados que aporta `compose.tls.yaml` continúan montados como solo lectura.

**Precauciones:** un sistema de archivos raíz de solo lectura puede revelar rutas de escritura no contempladas. Las siguientes verificaciones son obligatorias antes de aprobar el PR. `/health` es liveness y `/ready` solo comprueba el catálogo PostgreSQL. No se afirman pruebas de infraestructura distribuida ni TLS hasta ejecutarlas.

## Procedimiento de validación (sin capturas)

En Windows, desde la carpeta `backend`, sobre la rama del PR:

```powershell
python -m ruff check .
python -m pytest tests/test_seg28_respuestas_seguras.py -q
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
python -m bandit -r src/cafeterias_api -ll -ii
python -m pip_audit --local
docker compose config --quiet
docker compose build api
docker compose up -d --force-recreate api
docker compose ps
Invoke-RestMethod http://127.0.0.1:8001/health
Invoke-RestMethod http://127.0.0.1:8001/ready
```

Inspeccionar solo las propiedades de seguridad, **sin imprimir** el entorno:

```powershell
docker inspect cafeterias-python-api-1 --format 'User={{.Config.User}} ReadOnly={{.HostConfig.ReadonlyRootfs}} Memory={{.HostConfig.Memory}} Pids={{.HostConfig.PidsLimit}} CapDrop={{json .HostConfig.CapDrop}} SecurityOpt={{json .HostConfig.SecurityOpt}}'
docker compose exec -T api id
docker compose exec -T api python -c "from pathlib import Path; p=Path('/tmp/verificacion_temporal_cafeterias'); p.write_text('ok'); print('TMP:', p.read_text()); p.unlink()"
docker compose exec -T api python -c "import os; print('RAIZ SOLO LECTURA:', os.access('/app', os.W_OK))"
```

La inspección Docker con `ReadOnly=true` es la verificación de referencia. La consulta `os.access` es orientativa y no sustituye una prueba de escritura: para una comprobación adicional ejecuta `docker compose exec -T api sh -c 'touch /app/verificacion_solo_lectura'`; debe fallar con `Read-only file system`. No crees el archivo mediante permisos root ni uses comandos de borrado sobre volúmenes. No utilices `docker compose down -v`.

Comprobar que el volumen sigue disponible y admite escritura, con marcador sintético sin tocar imágenes:

```powershell
docker compose exec -T api python -c "from pathlib import Path; p=Path('/app/uploads/productos/.verificacion_hardening'); p.write_text('persistente'); print(p.read_text())"
docker compose up -d --force-recreate api
docker compose exec -T api python -c "from pathlib import Path; p=Path('/app/uploads/productos/.verificacion_hardening'); assert p.read_text() == 'persistente'; p.unlink(); print('VOLUMEN PERSISTENTE OK')"
docker compose ps
```

La prueba de marcador acredita persistencia del volumen, **no** la recuperación de todas las imágenes históricas. Para acreditar imágenes debe comprobarse adicionalmente una URL real ya existente y su HTTP 200.

Comprobar Swagger y ausencia de ReDoc:

```powershell
(Invoke-WebRequest http://127.0.0.1:8001/docs -UseBasicParsing).StatusCode
try { (Invoke-WebRequest http://127.0.0.1:8001/redoc -UseBasicParsing).StatusCode } catch { [int]$_.Exception.Response.StatusCode }
```

Esperado: 200 y 404 respectivamente. Finalmente revisar GitHub Actions del PR; compartir únicamente resultados resumidos y advertencias, sin contraseñas, JWT ni `.env`.

## Resultados observados el 04/12/2026

Fuente: salida de PowerShell y Docker compartida por la responsable; CI del PR #213 consultado en GitHub Actions.

| Comprobación | Resultado confirmado |
|---|---|
| Ruff | `All checks passed!` |
| Pytest completo | **683 pruebas aprobadas**, 1 advertencia conocida de deprecación |
| Cobertura | **94.23 %**, mínimo exigido 60 % |
| Configuración y construcción Compose | `docker compose config --quiet`, `build api` y recreación exitosos |
| Estado Docker después del arranque | `Up (healthy)`, publicación `127.0.0.1:8001->8000/tcp` |
| `GET /health` | `ok / postgresql / configurada` |
| `GET /ready` | `listo / postgresql / disponible` |
| Usuario | `10001:10001` |
| Raíz de solo lectura | `ReadOnly=true` |
| Memoria máxima | `1073741824` bytes (1 GiB) |
| Procesos máximos | `Pids=128` |
| Capacidades | `CapDrop=["ALL"]` |
| Nuevos privilegios | `SecurityOpt=["no-new-privileges:true"]` |
| GitHub Actions (commit inicial del PR #213) | Workflow `47404105617` completado con éxito: Ruff, pytest, cobertura, Bandit y pip-audit aprobados |

**Aún por validar:** escritura en `/tmp`, rechazo de escritura en `/app`, persistencia del volumen tras recreación, Swagger 200 / ReDoc 404 en Docker, y acceso HTTP 200 a una imagen real existente. Estas pruebas no aparecen en la salida compartida y no deben marcarse como realizadas. Si se añaden commits después de la ejecución de CI citada, comprobar el estado de GitHub Actions para la nueva revisión antes de fusionar.

## Limitaciones y decisiones

- Solo el contenedor API recibe estos controles. Esto no implica TLS para Flutter ni cambios de red, ni actualiza automáticamente las imágenes de MongoDB/PostgreSQL.
- El montaje `tmpfs` consume memoria temporal y su contenido se pierde al recrear; es apropiado para cachés, no para imágenes persistentes.
- Los límites son conservadores para laboratorio; en caso de agotamiento, medir y ajustar sin eliminar controles.
- `read_only` evita escritura accidental en la raíz; el volumen de uploads permanece modificable por diseño.
- La instalación de paquetes del sistema continúa dependiendo de la imagen base. Para actualizar el sistema operativo sin romper dependencias, reconstruir con una imagen base actualizada y validar el CI; no afirmar actualización si no se ha hecho.
- Los registros del contenedor Docker no constituyen retención permanente de auditoría.
- No es un despliegue público ni prueba de la topología distribuida.

**Bitácora IA:** registrar la ayuda de ChatGPT en el diseño de límites, hardening y procedimiento; consignar resultados locales solo después de ejecutarlos.

## Actualización de cierre Python — 05/12/2026

El 05/12/2026, sobre main `b134dc0`, se reconstruyó y recreó únicamente la API con `compose.yaml` y `compose.tls.yaml`, sin eliminar volúmenes. Contenedor healthy y `/ready`: listo/postgresql/disponible. La misma imagen devolvió HTTP 200 y `image/webp` antes y después de recrear. La subida multipart ya se había acreditado en #138; la prueba actual acredita recuperación persistente de una imagen existente, no todas las imágenes. Los resultados previos de hardening se conservan. Véase [cierre final](cierre_final_python.md).
