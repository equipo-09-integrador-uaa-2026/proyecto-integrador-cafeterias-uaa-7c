# Primer incremento: API de catálogo con PostgreSQL

> **Vigencia — tercera entrega (29/11/2026):** este documento corresponde al primer incremento del Issue #61 (PR #62 y #63, con esquema inicial de 18 tablas). Después se consolidó el esquema a 20 tablas (PR #90) y se integraron CRUD, autenticación, pedidos, comentarios, foros y analítica en PR posteriores. Las tareas descritas aquí como ‘pendientes’ son históricas; consultar [`cierre_tercera_entrega.md`](cierre_tercera_entrega.md) y [`integracion_flutter_local.md`](integracion_flutter_local.md) para el estado vigente.

**Issue:** #61 · **Tercera entrega (27/11/2026)** · **Estado:** implementación de lectura; requiere prueba de conexión en la computadora del equipo.

## Motivo y alcance

La API FastAPI partía de repositorios de demostración en memoria. Este incremento añade repositorios de solo lectura compatibles con `database/postgresql/crear_bd.sql` (18 tablas) y seleccionables mediante configuración. No altera las tablas ni los contenedores de Ingeniería de Datos.

**Importante:** el modelo relacional usa `campus.id_campus` numérico y UUID para `cafeteria.id_cafeteria`, `establecimiento.id_establecimiento` y `producto.id_producto`. La tabla `menu` contiene precio y disponibilidad por pareja establecimiento/producto.

## Arranque local

1. Preparar Python 3.11+ e instalar en `backend`: `python -m pip install -e ".[dev]"`.
2. Crear una base de desarrollo, aplicando el esquema de `database/postgresql/crear_bd.sql` **una sola vez en una base vacía**; alternativamente utilizar una instancia existente con las tablas compatibles.
3. Configurar variables **en la sesión de terminal o archivo local no versionado**:
   - `CATALOGO_DATA_SOURCE=postgres`
   - `DATABASE_URL=postgresql://USUARIO:CONTRASENA@127.0.0.1:5432/NOMBRE_BD`
4. Desde `backend`: `python -m uvicorn cafeterias_api.main:app --reload`
5. Abrir `http://127.0.0.1:8000/docs` y probar `GET /api/v1/campus`, `GET /api/v1/cafeterias`, `GET /api/v1/establecimientos` y `GET /api/v1/productos`. En una BD sin menús, la lista de productos estará vacía, lo cual es correcto.

Para mantener las pruebas existentes, `CATALOGO_DATA_SOURCE=demo` (valor por defecto) utiliza **datos sintéticos** en memoria. **No es un modo de producción.** En modo postgres falta de URL genera un error y no conmuta a datos inventados.

## Contrato inicial para Flutter

- `id_campus`: entero (1 Central, 2 Posta Zootécnica, 3 Sur).
- `id_cafeteria`, `id_establecimiento`, `id_producto`: UUID serializado como cadena en modo PostgreSQL; valores `int` exclusivamente en el modo demo legado.
- `precio_centavos`: entero, calculado desde el precio NUMERIC de `menu`.
- `disponible`: booleano proveniente de `menu`; `ingredientes`: lista inferida separando el campo TEXT por comas.
- `descripcion`, `alergenos`, `imagen_url`: desde `producto`; no afirmar que sean datos confirmados por establecimientos.


## Validacion de integracion real con PostgreSQL

**Fecha:** 24 de noviembre de 2026
**Issue:** #61
**Entorno:** Windows, PostgreSQL 18.7 y Python 3.14.7

### Entorno utilizado

Se preparo una base de datos local llamada
`cafeterias_uaa_dev`, utilizando el esquema relacional
de 18 tablas existente en el repositorio.

Se creo un usuario `cafeterias_api` con permisos de
lectura para las consultas de la API.

La conexion se configuro con:
- CATALOGO_DATA_SOURCE=postgres
- DATABASE_URL mediante variable de entorno privada.

No se almacenaron credenciales en el repositorio.

### Datos de demostracion

Se registraron datos sinteticos correspondientes a:

- Campus Central.
- Una cafeteria de demostracion.
- Un establecimiento de demostracion.
- Una categoria de prueba.
- El producto Molletes DEMO.
- Un registro de menu con precio de $35.50.

Estos datos no representan informacion oficial de la UAA.

El script reproducible se encuentra en:
`backend/examples/catalogo_postgresql_demo.sql`.

### Pruebas de integracion

| Prueba | Resultado |
|---|---|
| Conexion de FastAPI con PostgreSQL | Correcta |
| GET /api/v1/campus | HTTP 200 |
| GET /api/v1/cafeterias | HTTP 200 |
| GET /api/v1/establecimientos | HTTP 200 |
| GET /api/v1/productos | HTTP 200 |
| GET /api/v1/productos/{id_producto} | HTTP 200 |
| Consulta de producto con campus incorrecto | HTTP 404 |
| Conversion de precio de 35.50 a 3550 centavos | Correcta |
| Conversion de ingredientes a lista JSON | Correcta |
| Consulta de UUID y relaciones SQL | Correcta |

### Pruebas automatizadas

Registrar aqui el resultado real de pytest, Ruff y cobertura despues de ejecutarlos.
Pytest: 100 passed
Ruff: All checks passed!
Cobertura de pruebas: 98%


**Pendiente de coordinación con Flutter:** los modelos actuales usan `int` y métodos síncronos; deben migrar a UUID-string y peticiones asíncronas. El repositorio de prueba Flutter asigna Sur/Posta al revés respecto de PostgreSQL: corregir antes de conectar.

## Limitaciones y siguientes Issues

- Este incremento conecta con **una instancia PostgreSQL**. No implementa consultas agregadas ni enrutamiento entre N1/N2/N3, réplica o failover. Coordinar con Vanessa el modo en que N0 expondrá el catálogo compartido y el acceso a los datos por campus.
- El catálogo en desarrollo puede estar vacío o contener datos sintéticos. La carga de nombres/menús/precios reales requiere fuentes verificables y confirmación del establecimiento; no publicar datos inventados como reales.
- La conexión se abre por operación de lectura; pooling y eficiencia de consultas se abordarán al ampliar el módulo.
- Posteriores: CRUD autenticado, pedidos con transacciones, MongoDB analítico, gráficas y cliente Flutter.

## Pruebas

`python -m pytest`, `python -m ruff check .` y pipeline CI deben ser verdes. Los tests de repositorios utilizan una conexión simulada. Documentar aparte evidencia de prueba **real** de conectividad antes de marcar cumplida la integración física.

**IA:** ChatGPT asistió en el diseño y en el código; las pruebas y las decisiones arquitectónicas requieren validación humana.

### Evidencias

Las capturas se almacenan en:
`docs/python/evidencias_python/`

### Uso de inteligencia artificial

Se utilizo ChatGPT como apoyo para organizar las pruebas, estructurar el script SQL y documentar los resultados.

Las operaciones de PostgreSQL, consultas de FastAPI y verificaciones fueron ejecutadas y revisadas manualmente por la responsable de Python.
