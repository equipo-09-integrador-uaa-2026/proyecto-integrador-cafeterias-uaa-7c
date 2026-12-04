# Hardening de Docker Compose para FastAPI

**Proyecto:** Cafeterías UAA · Programación Python / Seguridad  
**Issue:** #210 · **Rama:** `feature/python-hardening-compose-final`  
**Estado:** Implementado en rama; pendiente verificación real y CI.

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
docker compose exec -T api python -c "from pathlib import Path; p=Path('/app/verificacion_solo_lectura');\ntry:\n p.write_text('incorrecto')\nexcept OSError:\n print('RAIZ SOLO LECTURA OK')\nelse:\n p.unlink(); raise AssertionError('Raiz de contenedor escribible')"
```

Si PowerShell no interpreta el último comando multilínea, usa esta variante de una línea que comprueba lectura del montaje sin crear archivos en la raíz:

```powershell
docker compose exec -T api python -c "from pathlib import Path; print('APP_READONLY:', not Path('/app').stat().st_mode & 0o222)"
```

La variante de permisos de archivo no sustituye la inspección Docker `ReadOnly=true`; verifica preferentemente esa configuración y una prueba de escritura rechazada. No utilices `docker compose down -v`.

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

## Limitaciones y decisiones

- Solo el contenedor API recibe estos controles. Esto no implica TLS para Flutter ni cambios de red, ni actualiza automáticamente las imágenes de MongoDB/PostgreSQL.
- El montaje `tmpfs` consume memoria temporal y su contenido se pierde al recrear; es apropiado para cachés, no para imágenes persistentes.
- Los límites son conservadores para laboratorio; en caso de agotamiento, medir y ajustar sin eliminar controles.
- `read_only` evita escritura accidental en la raíz; el volumen de uploads permanece modificable por diseño.
- La instalación de paquetes del sistema continúa dependiendo de la imagen base. Para actualizar el sistema operativo sin romper dependencias, reconstruir con una imagen base actualizada y validar el CI; no afirmar actualización si no se ha hecho.
- Los registros del contenedor Docker no constituyen retención permanente de auditoría.
- No es un despliegue público ni prueba de la topología distribuida.

**Bitácora IA:** registrar la ayuda de ChatGPT en el diseño de límites, hardening y procedimiento; consignar resultados locales solo después de ejecutarlos.
