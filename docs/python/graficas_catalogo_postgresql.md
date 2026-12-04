# PY — Tres gráficas Matplotlib con datos del catálogo PostgreSQL

**Fecha:** 04/12/2026  
**Alcance:** cierre del requisito de al menos tres gráficas Matplotlib basadas en datos extraídos del propio sistema.  
**Estado:** implementado y con pruebas automatizadas en rama; **pendiente validación con PostgreSQL local antes de afirmar el cierre completo**.

## Diferencia entre las dos fuentes del proyecto

- **Analítica histórica MongoDB (Issue #67 / PR #70):** genera `consultas_por_tipo.png`, `resultados_por_campus.png` y `duracion_promedio_por_tipo.png`, con 100 000 **eventos sintéticos** del generador CSV. Se extraen realmente de MongoDB, pero NO proceden automáticamente de eventos de los usuarios de la aplicación.
- **Gráficas de catálogo PostgreSQL (este cambio):** usa exactamente `RepositorioOrganizacionPostgres` y `RepositorioAlimentosPostgres`, los repositorios de lectura que ya utiliza el backend FastAPI. Consulta campus, establecimientos activos y menús/productos de la base de datos operativa de la API, sin crear pedidos ni fabricar registros.

Por tanto, las nuevas gráficas acreditan datos **extraídos de la base del propio sistema**. Si el catálogo contiene productos marcados DEMO, son registros de demostración almacenados en PostgreSQL; no se deben presentar como ventas o métricas de tráfico auténtico.

## Tres gráficas nuevas

1. **Establecimientos activos por campus**: conteo de establecimientos activos por campus.
2. **Disponibilidad del menú por campus**: productos disponibles y no disponibles, con la misma semántica de entradas de menú que el catálogo de FastAPI.
3. **Precio promedio de los productos disponibles por campus**: promedio de precios actuales del menú, en MXN. Un campus sin productos disponibles se trata como dato ausente, no como precio cero.

El proceso emplea **psycopg → repositorios PostgreSQL de FastAPI → pandas (agrupación/análisis) → Matplotlib (PNG)**. También guarda un resumen CSV reproducible.

Archivos:
- `backend/src/cafeterias_api/etl/graficas_catalogo_postgresql.py`.
- `backend/tests/test_graficas_catalogo_postgresql.py`.

## Cómo reproducirlo con la base de datos existente

1. Actualizar esta rama y, desde `backend/`, ejecutar las pruebas:

```powershell
python -m ruff check .
python -m pytest tests/test_graficas_catalogo_postgresql.py -q
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
```

2. Desde `backend/`, con `backend/.env` configurado y TLS local ya operativo, reconstruir **solo la API** incluyendo los archivos de la nueva rama:

```powershell
docker compose -f compose.yaml -f compose.tls.yaml config --quiet
docker compose -f compose.yaml -f compose.tls.yaml up -d --build --force-recreate api
docker compose ps
```

3. Crear las gráficas **directamente en una carpeta del host Windows** mediante un contenedor de tarea temporal. Se usa la misma imagen y las conexiones PostgreSQL/TLS, sin modificar el contenedor API en ejecución ni la base:

```powershell
New-Item -ItemType Directory -Force -Path .\generated\graficas_catalogo_real | Out-Null

docker compose -f compose.yaml -f compose.tls.yaml run --rm --no-deps -T -v "${PWD}/generated/graficas_catalogo_real:/salida" api python -m cafeterias_api.etl.graficas_catalogo_postgresql --salida /salida

Get-ChildItem .\generated\graficas_catalogo_real
```

El resultado esperado es **tres PNG y `resumen_catalogo.csv`**. Esta técnica evita `docker cp`: Docker no permite copiar directamente desde el montaje `tmpfs` de `/tmp`. La tarea temporal desaparece por `--rm` y no altera la API principal. Si ya se generaron archivos bajo `/tmp`, pueden permanecer allí hasta reiniciar el contenedor; no es necesario recuperarlos para acreditar el requisito si se regeneran mediante la tarea temporal.

Deben generarse **tres PNG** y `resumen_catalogo.csv`. Este último contiene los valores agregados derivados de PostgreSQL sin datos personales.

**No uses `docker compose down -v`, no borres datos del catálogo y no copies archivos privados `.env` ni certificados al repositorio.**

## Verificación de aceptación

- Ruff y pytest deben pasar.
- El comando de ejecución debe indicar `FUENTE: catalogo PostgreSQL consultado por FastAPI (solo lectura)` y enumerar tres nombres de PNG.
- Debe existir el CSV con campus y conteos consistentes con `/api/v1/campus`, `/api/v1/establecimientos` y `/api/v1/productos`.
- Se conserva la analítica MongoDB sin modificaciones.
- No hay que añadir endpoints públicos: el requisito de Python pide gráficas y análisis, no necesariamente un router HTTP para imágenes.
- **Cierre total del requisito:** después de verificar los archivos generados con la PostgreSQL real, no solo las pruebas con datos sintéticos en pytest.

## Pendientes independientes

- El script `scripts/verificar_indicadores_mongodb.py` compara agregaciones de MongoDB contra un CSV de eventos sintéticos; ejecutarlo solo si el archivo original existe y coincide con la colección, sin reimportar eventos.
- La captura automática de nuevos eventos de FastAPI/Flutter en MongoDB **no** está implementada.
- La integración de FastAPI con N0/N1/N2/N3 de la arquitectura distribuida corresponde a un apartado distinto, coordinado con Ingeniería de Datos.

**IA:** ChatGPT asistió con revisión de fuente de datos, módulo de agregación, pruebas y guía de verificación. Las conclusiones de funcionamiento con base real dependen de ejecutar los comandos anteriores.
