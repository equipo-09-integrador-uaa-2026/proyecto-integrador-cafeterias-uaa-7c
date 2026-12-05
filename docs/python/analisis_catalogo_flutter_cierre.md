# Cierre de la integración: análisis del catálogo PostgreSQL con Matplotlib y Flutter

**Proyecto:** Cafeterías Universitarias UAA
**Área:** Programación Python e integración con Programación Móvil
**Rama:** `feature/integracion-analisis-catalogo-flutter`
**Antecedente:** PR #219 (gráficas del catálogo PostgreSQL).
**Validación local:** 4 de diciembre de 2026.
**Estado:** PR #225 integrado en main; pruebas locales y CI satisfactorios.

## 1. Objetivo y criterio de aceptación

Integrar el análisis realizado con pandas y Matplotlib en el panel **Administración general → Análisis del catálogo** de Flutter, conservando las dos gráficas operativas del responsable de establecimiento. El procesamiento debe utilizar registros consultados de la PostgreSQL del sistema, sin generar ventas ficticias, sin crear nuevas tablas y sin permitir el acceso a usuarios sin el rol `ADMIN_GENERAL`.

**Gráficas globales Matplotlib:**

1. **Establecimientos activos por campus:** cantidad de establecimientos activos por campus.
2. **Disponibilidad de productos por campus:** entradas de productos disponibles y no disponibles en menús activos, desglosadas por campus.
3. **Precio promedio por campus:** promedio del precio de las entradas disponibles en los menús activos de cada campus; cuando no existen entradas disponibles se indica ausencia de datos, no un precio de cero.

**Indicadores operativos Flutter conservados:** pedidos por día durante los últimos siete días y productos más vendidos considerando pedidos entregados, acotados al establecimiento autorizado. Son componentes nativos de Flutter, distintos de las tres gráficas Matplotlib, y no se modificaron en esta integración.

## 2. Arquitectura y flujo de datos

```text
PostgreSQL (catálogo y roles)
    │ Consultas SELECT con repositorios existentes
    ▼
FastAPI: GET /api/v1/admin/analisis-catalogo
    │ JWT validado; rol ADMIN_GENERAL consultado en usuario_rol
    ▼
pandas: agregación por campus y cálculo de promedios
    ▼
Matplotlib: 3 PNG temporales
    ▼
JSON privado: cantidades agregadas + tres imágenes codificadas en base64
    ▼
Flutter: AnalisisCatalogoRepositorioApi → PantallaAnalisisCatalogo → Image.memory
```

El servicio utiliza `RepositorioOrganizacionPostgres` y `RepositorioAlimentosPostgres` a través de `DATABASE_URL`, y verifica el rol mediante `RepositorioPermisosAnalisisPostgres` y `DATABASE_URL_INDICADORES`. La cuenta técnica de indicadores tiene lectura limitada de `usuario_rol` (ID de usuario y rol); no se ampliaron los privilegios por esta funcionalidad.

El servidor crea las imágenes en un directorio temporal, las lee para responder al cliente y limpia ese directorio. El contenedor Docker conserva su sistema de archivos de solo lectura, con `/tmp` disponible para temporales de Matplotlib. No se almacenan nuevas imágenes en PostgreSQL ni se modifican los datos de negocio.

### 2.1. Contrato de la API

**Método:** `GET /api/v1/admin/analisis-catalogo`
**Autenticación:** `Authorization: Bearer <JWT>`
**Autorización:** debe existir en PostgreSQL la asignación `usuario_rol.id_rol = 3` para el UUID del JWT.
**Respuesta HTTP 200:** JSON con `total_campus`, `total_establecimientos_activos`, `total_productos_menu` y `graficas`, que contiene exactamente `establecimientos_por_campus`, `disponibilidad_menu_por_campus` y `precio_promedio_por_campus` en base64.
**Privacidad:** `Cache-Control: private, no-store` en la respuesta satisfactoria.
**Errores controlados:** 401 sin JWT válido, 403 sin rol administrativo general y 503 ante determinados fallos de disponibilidad/consulta. Los mensajes no contienen secretos del servidor.

**Nota:** la respuesta contiene imágenes PNG codificadas como texto base64, no enlaces públicos a las imágenes. Flutter las decodifica y muestra mediante `Image.memory`. Esto evita exponer las gráficas privadas como archivos estáticos sin autorización.

### 2.2. Frecuencia de actualización

Cada vez que la persona administradora **abre la pantalla** o pulsa **Actualizar análisis**, Flutter solicita el endpoint protegido, FastAPI vuelve a consultar PostgreSQL y reconstruye las tres imágenes. Por tanto, **los cambios ya confirmados en la base pueden reflejarse en la próxima consulta**. No existe una suscripción en tiempo real ni actualización automática mientras la pantalla permanece abierta. Los conteos y promedios reflejan únicamente los registros que devuelven los repositorios del catálogo en ese instante y dependen del modo PostgreSQL configurado.

No se comprobó mediante una modificación deliberada de registros que todas las agregaciones cambien después de una edición. Esa es una prueba funcional adicional posible, no una condición que debamos inventar como realizada.

## 3. Diseño visual coherente con Flutter

Las tres gráficas Matplotlib se adaptaron al diseño **B · Cálida** definido en `app_flutter/lib/tema/tema_app.dart`. La paleta compartida contiene:

| Elemento | Color |
|---|---|
| Café oscuro / gráficos principales | `#3E2C23` |
| Café suave | `#8D6E63` |
| Café medio / etiquetas | `#6B5246` |
| Naranja / contraste de disponibilidad | `#F2A65A` |
| Crema / superficie Flutter | `#FBF6EF` |
| Bordes y cuadrícula suave | `#EADFD3` |

Los PNG tienen fondo blanco, etiquetas legibles, valores visibles, cuadrículas suaves y barras de tonos café y naranja. El título de cada gráfica se muestra en la tarjeta Flutter, utilizando la tipografía y apariencia del tema de la aplicación; se evita duplicarlo dentro del PNG. La adaptación **solo modifica la presentación** y conserva los cálculos, los nombres de los archivos de salida y el contrato de API.

## 4. Archivos principales de la implementación

| Ruta relativa | Función |
|---|---|
| `backend/src/cafeterias_api/etl/graficas_catalogo_postgresql.py` | Análisis pandas y generación de los tres PNG con colores del tema. |
| `backend/src/cafeterias_api/services/analisis_catalogo.py` | Orquestación de permisos, consulta, generación y codificación base64. |
| `backend/src/cafeterias_api/repositories/analisis_catalogo.py` | Comprobación parametrizada de `ADMIN_GENERAL`. |
| `backend/src/cafeterias_api/schemas/analisis_catalogo.py` | Contrato de salida de la API. |
| `backend/src/cafeterias_api/routers/analisis_catalogo.py` | Endpoint HTTP protegido. |
| `backend/src/cafeterias_api/dependencies.py` y `main.py` | Dependencias y registro de la ruta. |
| `app_flutter/lib/modelos/analisis_catalogo.dart` | Modelo del resumen y decodificación de imágenes. |
| `app_flutter/lib/repositorios/analisis_catalogo_repositorio*.dart` | Contrato, implementación HTTP y comportamiento en modo prueba. |
| `app_flutter/lib/pantallas/pantalla_analisis_catalogo.dart` | Consulta, visualización y actualización de las tres gráficas. |
| `app_flutter/lib/pantallas/pantalla_administracion_general.dart` | Acceso a la pantalla del análisis. |
| `app_flutter/lib/pantallas/pantalla_inicio.dart` y `main.dart` | Inyección del repositorio según el modo API o demo. |
| `backend/tests/test_*analisis_catalogo.py` y `app_flutter/test/analisis_catalogo_test.dart` | Pruebas de acceso, datos, contrato y pantalla. |
| `docs/python/analisis_catalogo_flutter.md` | Guía inicial de la integración. |

## 5. Verificaciones y evidencias

| Comprobación | Resultado confirmado |
|---|---|
| Ruff (Python) | `All checks passed!` |
| Pruebas focalizadas de Python | 13 aprobadas (con advertencia externa de Starlette) |
| Suite global Python | **718/718 aprobadas** |
| Cobertura global | **93.59 %**, superior al 60 % solicitado |
| `flutter pub get` | Dependencias resueltas después de actualizar el SDK Dart/Flutter |
| Pruebas específicas Flutter | **3/3 aprobadas** |
| Suite global Flutter | **132/132 aprobadas** |
| `flutter analyze` | 53 avisos informativos de deprecación de `material.dart` con el SDK actualizado; sin errores adicionales mostrados |
| Docker/PostgreSQL (`/ready`) | HTTP **200** |
| Endpoint sin autorización | HTTP **401** |
| CORS local | Orígenes `localhost` y `127.0.0.1` en los puertos 8080 y 8081 configurados |
| Pantalla Flutter conectada | Se mostró **Administración general → Análisis del catálogo** con los gráficos y resumen real del catálogo |
| Resumen visto en la demo local | **3 campus, 2 establecimientos activos, 11 entradas de productos en menús** |
| Ajuste visual | Usuario confirmó que el estilo café/naranja de las tres gráficas corresponde a la estética deseada |

Las cifras 3/2/11 son **valores observados en esa base de desarrollo**, no cantidades fijas ni resultados que deban aparecer en cualquier instalación. Los registros del catálogo pueden ser de demostración, aunque provengan de una consulta real a PostgreSQL. Las pruebas automatizadas incluyen datos de prueba simulados; no reemplazan la verificación visual con la base conectada.

**Pendiente de cierre posterior al commit:** comprobar GitHub Actions, resolver cualquier conflicto y fusionar el PR. La revisión de la app móvil Android con esta misma nueva pantalla no está acreditada aquí. Los avisos de deprecación de Flutter quedan registrados como deuda técnica general; no se reemplazaron los imports de toda la aplicación para este incremento.

## 6. Procedimiento de reproducción (Windows / entorno de desarrollo)

```powershell
# Desde la raíz del repositorio, estando en la rama de integración:
cd backend
python -m ruff check .
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60 -q

docker compose -f compose.yaml -f compose.tls.yaml up -d --build --force-recreate api
(Invoke-WebRequest http://127.0.0.1:8001/ready -UseBasicParsing).StatusCode
curl.exe -s -o NUL -w "%{http_code}`n" http://127.0.0.1:8001/api/v1/admin/analisis-catalogo

cd ..\app_flutter
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter run -d chrome --web-port=8080 --dart-define=URL_API=http://127.0.0.1:8001
```

Para la interfaz usar una cuenta existente con rol `ADMIN_GENERAL`; no registrar contraseñas, JWT, cadenas de conexión ni certificados en Git. Las credenciales y el modo PostgreSQL se mantienen en las variables de entorno existentes. El puerto `127.0.0.1:8001` corresponde al equipo host, no a un dispositivo Android físico externo.

## 7. Limitaciones y mejoras no incluidas

- No hay notificaciones en tiempo real ni tareas periódicas para actualizar las imágenes sin interacción del usuario.
- El endpoint produce un JSON con tres PNG en base64; conviene valorar tamaño y latencia si el catálogo crece mucho, pero no se midieron tiempos de respuesta de producción.
- No se probaron cambios de datos realizados durante la sesión para contrastar gráficas antes y después.
- El historial de pedidos y la analítica MongoDB no son el origen de estas tres gráficas: se basan en el catálogo PostgreSQL.
- El modo demo Flutter no atribuye a PostgreSQL métricas inventadas: el análisis global requiere conectarse a la API.
- Las nuevas pruebas y el cierre de este documento no sustituyen los controles de despliegue, CI ni revisión del PR.

## 8. Uso responsable de IA

ChatGPT ayudó a revisar el esquema existente, proponer la separación entre indicadores operativos y análisis global, preparar el backend FastAPI, integrar la pantalla Flutter, generar las pruebas, corregir advertencias de Ruff y pandas y adaptar la paleta Matplotlib al tema existente. La responsable revisó y ejecutó los comandos en Windows, verificó la pantalla en Chrome y eligió el diseño final. La decisión de fusionar corresponde al equipo tras revisar GitHub Actions. No se publicaron secretos ni se utilizaron credenciales en prompts o artefactos.

## Actualización de cierre Python — 05/12/2026

PR #219 y PR #225 integrados en main. El commit de merge `b134dc0` registró 718 pruebas y 91.04 % en CI ([ejecución 47477990194](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47477990194)). Verificación local posterior: 718 pruebas, 90.53 %. La prueba visual anterior de las tres gráficas en Flutter permanece acreditada en el entorno local; no se afirma una nueva ejecución Android. Véase [cierre final](cierre_final_python.md).
