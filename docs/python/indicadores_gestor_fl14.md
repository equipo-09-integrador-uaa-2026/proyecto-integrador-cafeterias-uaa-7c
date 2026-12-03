# Indicadores de pedidos para el panel del gestor — FL-14

**Proyecto:** Sistema de Cafeterías Universitarias UAA
**Materia:** Programación en Python · Integración con Programación Móvil
**Fecha de validación automatizada:** 02/12/2026
**Alcance:** endpoint de lectura sobre PostgreSQL local para que Flutter grafique indicadores de un establecimiento.

## 1. Objetivo

Exponer indicadores que pueda consumir el panel del gestor Flutter sin duplicar las reglas de consulta en la aplicación móvil. Las métricas provienen de las tablas `pedido`, `detalle_pedido` y `producto` de PostgreSQL; **no** de la colección MongoDB de eventos sintéticos.

Ruta:

```http
GET /api/v1/admin/establecimientos/{id_establecimiento}/indicadores
Authorization: Bearer <JWT>
```

`id_establecimiento` es UUID; el usuario/actor se obtiene del JWT validado, no de un parámetro enviado por el cliente.

## 2. Contrato JSON

El siguiente ejemplo solo ilustra el **formato**; no representa resultados reales obtenidos del laboratorio.

```json
{
  "id_establecimiento": "20000000-0000-4000-8000-000000000101",
  "periodo": {
    "desde": "2026-11-26",
    "hasta": "2026-12-02",
    "zona_horaria": "America/Mexico_City"
  },
  "pedidos_por_dia": [
    {"fecha": "2026-11-26", "cantidad": 1},
    {"fecha": "2026-11-27", "cantidad": 0},
    {"fecha": "2026-11-28", "cantidad": 0},
    {"fecha": "2026-11-29", "cantidad": 2},
    {"fecha": "2026-11-30", "cantidad": 0},
    {"fecha": "2026-12-01", "cantidad": 1},
    {"fecha": "2026-12-02", "cantidad": 0}
  ],
  "productos_mas_vendidos": [
    {
      "id_producto": "50000000-0000-4000-8000-000000000101",
      "nombre": "Molletes DEMO",
      "unidades_vendidas": 3
    }
  ]
}
```

Para Flutter, `pedidos_por_dia[].fecha` es la categoría del eje X y `cantidad` es el valor. Para productos, utilizar `nombre` y `unidades_vendidas`. El cliente debe aceptar una lista `productos_mas_vendidos` vacía y siete valores cero sin interpretarlos como error.

## 3. Reglas de cálculo

1. **Periodo:** últimos siete días de calendario **incluyendo el día actual**, según `America/Mexico_City`; `periodo.desde` y `periodo.hasta` son fechas inclusivas.
2. **Pedidos por día:** cuenta registros de `pedido` creados en el periodo, filtrados por establecimiento. Incluye todos los estados, incluso pedidos posteriormente cancelados. Se rellenan con cero los días sin resultados.
3. **Productos más vendidos:** suma `detalle_pedido.cantidad` exclusivamente cuando el **estado actual** del pedido es `ENTREGADO`. Devuelve como máximo cinco productos, ordenados por unidades descendentes.
4. La ventana SQL usa un límite inferior inclusivo y límite superior exclusivo, calculados con medianoche local. El agrupamiento por día se realiza en horario `America/Mexico_City`.
5. Las consultas usan parámetros de Psycopg; el identificador del establecimiento no se concatena al SQL.

**Interpretación:** “pedidos por día” representa demanda registrada, no ingresos. “Productos más vendidos” representa unidades en pedidos actualmente entregados, agrupados según la fecha **de creación** del pedido, no la fecha en que se entregó.

## 4. Seguridad y acceso

- JWT ausente o inválido: **HTTP 401**.
- Cuenta autenticada sin permiso sobre el establecimiento, o establecimiento no administrable: **HTTP 403**.
- UUID inválido: **HTTP 422**.
- Fallos de conexión y determinados fallos de privilegios PostgreSQL: **HTTP 503** con `Retry-After: 1`.
- Consulta exitosa: **HTTP 200** con el JSON anterior.

La API reutiliza `CONSULTA_PERMISO_ADMINISTRAR`: permite un `ADMIN_GENERAL` o un `ADMIN_ESTABLECIMIENTO` asignado, siempre que se cumplan las condiciones de permiso y actividad del establecimiento. La autorización se verifica antes de obtener las agregaciones.

La conexión `DATABASE_URL_INDICADORES` utiliza `cafeterias_indicadores` con permisos SQL **SELECT por columnas** sobre las tablas necesarias; no debe recibir `INSERT`, `UPDATE` ni `DELETE`. Su cuenta SQL puede consultar más de un establecimiento a nivel técnico, por lo que el aislamiento **de negocio** se garantiza en el endpoint y las consultas parametrizadas; requiere pruebas de autorización cruzada.

La respuesta incluye `Cache-Control: private, no-store`.

## 5. Componentes

| Ruta | Función |
|---|---|
| `backend/src/cafeterias_api/repositories/indicadores.py` | Comprobación SQL del permiso y dos agregaciones |
| `backend/src/cafeterias_api/services/indicadores.py` | Ventana temporal, siete fechas y transformación de resultados |
| `backend/src/cafeterias_api/schemas/indicadores.py` | Esquemas Pydantic |
| `backend/src/cafeterias_api/routers/indicadores.py` | Endpoint HTTP autenticado |
| `backend/src/cafeterias_api/dependencies.py` | Construcción del servicio desde `DATABASE_URL_INDICADORES` |
| `backend/src/cafeterias_api/main.py` | Inclusión del router |
| `database/postgresql/seguridad/permisos_indicadores.sql` | Rol SQL y permisos de lectura |
| `backend/tests/test_api_indicadores.py` | Casos HTTP del endpoint |
| `backend/tests/test_servicio_indicadores.py` | Lógica de periodo y serie diaria |
| `backend/tests/test_repositorio_indicadores.py` | SQL y permisos simulados |

Para Docker Desktop, la conexión privada usa `host.docker.internal:5432` en `backend/.env`. Las contraseñas reales no se registran en Git, capturas ni documentos.

## 6. Pruebas locales confirmadas

En Windows con Python 3.14.7, según la salida registrada por la responsable el 02/12/2026:

| Comprobación | Resultado |
|---|---|
| `python -m ruff check .` desde `backend` | `All checks passed!` |
| Pruebas específicas de indicadores | **10 passed**, 1 advertencia de deprecación |
| Suite global con `--cov-fail-under=60` | **592 passed**, 1 advertencia |
| Cobertura global | **93.95 %**, superior al 60 % requerido |
| Cobertura de `repositories/indicadores.py` | **100 %** |
| Cobertura de `routers/indicadores.py` | **100 %** |
| Cobertura de `schemas/indicadores.py` | **100 %** |
| Cobertura de `services/indicadores.py` | **100 %** |
| Docker Compose | `config --quiet` aprobado, imagen construida y contenedor recreado `healthy`, puerto `127.0.0.1:8001` |

La advertencia es `StarletteDeprecationWarning` relacionada con `fastapi.testclient`/`httpx`; no produjo fallas.


## 7. Guía de validación real

Desde `backend/`:

```powershell
docker compose exec api python -c "import os; print('INDICADORES_CONFIGURADOS:', bool(os.getenv('DATABASE_URL_INDICADORES')))"
docker compose exec api python -c "import os, psycopg; conn=psycopg.connect(os.environ['DATABASE_URL_INDICADORES'], connect_timeout=5); print('USUARIO_SQL:', conn.execute('SELECT current_user').fetchone()[0]); conn.close()"
docker compose ps
```

Abrir `http://127.0.0.1:8001/docs`, autorizar con JWT de una cuenta sintética gestora asignada, y probar:

`GET /api/v1/admin/establecimientos/20000000-0000-4000-8000-000000000101/indicadores`

Resultados esperados: HTTP 200 con siete fechas, y 401 sin JWT; HTTP 403 con usuario general, gestor de otro establecimiento u otro actor sin permiso. La lista de productos puede ser vacía cuando no existen pedidos `ENTREGADO` en la ventana. No insertar ni modificar pedidos para forzar gráficas.

## 8. Limitaciones

- El intervalo es fijo: siete días de calendario, sin parámetros de filtro o paginación.
- No se identifica fecha real de entrega a partir de `historial_pedido`; se usa la fecha de creación de pedidos cuyo estado **actual** es `ENTREGADO`.
- Si el nombre de un producto se modifica, los históricos muestran el nombre vigente, no un nombre congelado por venta.
- No se calculan ingresos netos, devoluciones o pagos confirmados.
- El laboratorio usa una sola PostgreSQL local y no acredita consultas sobre los fragmentos distribuidos N0–N3.
- La cuenta lectora puede consultar varias filas en SQL; la restricción por establecimiento se impone mediante la API y debe permanecer probada.
- La integración visual y las pruebas de gráficas dentro de Flutter corresponden a FL-14 y a la responsable de Móvil.

Uso de IA: ChatGPT apoyó diseño de contrato, arquitectura, SQL, pruebas automatizadas y documentación. La responsable del backend integró archivos y ejecutó las verificaciones manualmente. Evitar registrar como ejecutadas pruebas que no se hayan realizado.
