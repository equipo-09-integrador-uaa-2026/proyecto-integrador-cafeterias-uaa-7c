# Primer incremento: API de catálogo con PostgreSQL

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

**Pendiente de coordinación con Flutter:** los modelos actuales usan `int` y métodos síncronos; deben migrar a UUID-string y peticiones asíncronas. El repositorio de prueba Flutter asigna Sur/Posta al revés respecto de PostgreSQL: corregir antes de conectar.

## Limitaciones y siguientes Issues

- Este incremento conecta con **una instancia PostgreSQL**. No implementa consultas agregadas ni enrutamiento entre N1/N2/N3, réplica o failover. Coordinar con Vanessa el modo en que N0 expondrá el catálogo compartido y el acceso a los datos por campus.
- El catálogo en desarrollo puede estar vacío o contener datos sintéticos. La carga de nombres/menús/precios reales requiere fuentes verificables y confirmación del establecimiento; no publicar datos inventados como reales.
- La conexión se abre por operación de lectura; pooling y eficiencia de consultas se abordarán al ampliar el módulo.
- Posteriores: CRUD autenticado, pedidos con transacciones, MongoDB analítico, gráficas y cliente Flutter.

## Pruebas

`python -m pytest`, `python -m ruff check .` y pipeline CI deben ser verdes. Los tests de repositorios utilizan una conexión simulada. Documentar aparte evidencia de prueba **real** de conectividad antes de marcar cumplida la integración física.

**IA:** ChatGPT asistió en el diseño y en el código; las pruebas y las decisiones arquitectónicas requieren validación humana.
