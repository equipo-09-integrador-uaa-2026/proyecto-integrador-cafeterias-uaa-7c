# INT-07 — Arranque del entorno integrado Cafeterías UAA

**Issue:** #240. **Responsable:** @vabersal05. **Estado:** mecanismo base implementado; pruebas locales de diagnóstico y protección satisfactorias; validación positiva distribuida pendiente.

## 1. Alcance

Este mecanismo inicia un entorno previamente preparado mediante INT-03, INT-04 e INT-06. No instala ni inicializa bases, no ejecuta migraciones o cargas sintéticas, no restaura respaldos y no recrea contenedores de datos. En modo Docker puede crear exclusivamente el contenedor FastAPI dedicado y un contenedor temporal de verificación. No reemplaza la preparación inicial documentada en `database/integracion_int03/README.md`, `database/integracion_int04/postgresql/README.md` y `database/integracion_int06/README.md`.

La versión base ejecuta FastAPI con Uvicorn local y Flutter Web con Chrome. El modo opcional `-ModoApi Docker` prepara FastAPI distribuido con TLS; la validación positiva está pendiente. El despliegue Docker con PostgreSQL local está comprobado por separado. INT-08 incorporará la seguridad transversal sin reducir los controles existentes.

## 2. Requisitos

- Windows, PowerShell 5.1 o 7 (pruebas locales en Windows PowerShell; compatibilidad 7 pendiente), Docker Desktop con motor activo, Flutter SDK y Chrome.
- Entorno virtual `.venv` en la raíz o `backend/.venv`, con las dependencias de `backend/pyproject.toml` instaladas. La primera ubicación existente tiene prioridad. Puede indicarse otra mediante `-Python`.
- Dependencias Flutter preparadas. Si es necesario, ejecutar `flutter pub get` desde `app_flutter` antes del arranque.
- Contenedores y volúmenes persistentes existentes:

| Servicio | Contenedor | Volumen esperado | Base / puerto |
|---|---|---|---|
| N0 | `cafeterias-dat11-n0` | `cafeterias-uaa-dat11_dat11_n0` | `cafeterias_int_n0` / 5433 |
| N1 | `cafeterias-dat11-n1` | `cafeterias-uaa-dat11_dat11_n1` | `cafeterias_int_n1` / 5434 |
| N2 | `cafeterias-dat11-n2` | `cafeterias-uaa-dat11_dat11_n2` | `cafeterias_int_n2` / 5435 |
| N3 | `cafeterias-dat11-n3` | `cafeterias-uaa-dat11_dat11_n3` | `cafeterias_int_n3` / 5436 |
| N1-R | `cafeterias-dat12-n1r` | `cafeterias_dat12_n1r` | `cafeterias_int_n1` / interno |
| MongoDB | `cafeterias-analitica-mongodb-1` | `cafeterias-analitica_mongo_datos_analiticos` | `cafeterias_uaa_analitica` / 27018 |

Los volúmenes PostgreSQL deben estar montados en `/var/lib/postgresql` y el de MongoDB en `/data/db`. La comprobación SQL local usa la cuenta `dat11`, sin solicitar contraseña; requiere que el acceso local previamente configurado lo permita. No cambiar HBA para conseguir que la prueba apruebe.

## 3. Configuración privada

Reutilizar `backend/.env.int04` y `backend/mongodb/.env`. No copiarlos desde otra computadora ni publicarlos. En FastAPI se requiere `CATALOGO_DATA_SOURCE=postgres_distribuido`, `PGSSLMODE=verify-full`, `PGSSLROOTCERT` con una CA existente y la configuración JWT y DSN ya preparada para INT-04. Conservar los demás roles y conexiones de servicio. Las rutas relativas de la CA se resuelven desde la raíz al ejecutar el iniciador Python; preferir la ruta local válida ya acordada. El origen `http://127.0.0.1:8081` debe estar autorizado explícitamente en `CAFETERIAS_CORS_ORIGINS` si se utiliza Flutter con los valores predeterminados. No usar comodines.

El script Python verifica los cuatro DSN esenciales, la base de cada uno, los parámetros TLS declarados y la existencia de los certificados referenciados. No acredita por sí mismo las veinte sesiones ni todos los privilegios. MongoDB utiliza las credenciales locales de aplicación y comprueba una lectura de `eventos_consulta`; no crea índices ni escribe documentos.

## 4. Uso desde la raíz del repositorio

Abrir Docker Desktop y esperar a que responda el motor. Revisar los scripts antes de ejecutarlos. Si un archivo descargado de confianza está bloqueado por la marca de Internet, consultar `Get-ExecutionPolicy -List` y aplicar `Unblock-File -LiteralPath` únicamente a ese archivo revisado. No cambiar políticas de organización ni desactivar permanentemente los controles.

```powershell
& .\scripts\arranque\iniciar_proyecto.ps1 -SoloDiagnostico
$LASTEXITCODE
```

Este diagnóstico verifica requisitos previos, no inicia servicios y no acredita la disponibilidad de todas las bases detenidas. Si falla, corregir únicamente la causa identificada; no crear contenedores vacíos ni reemplazar configuraciones privadas.

```powershell
& .\scripts\arranque\iniciar_proyecto.ps1
$LASTEXITCODE
& .\scripts\arranque\verificar_proyecto.ps1
$LASTEXITCODE
```

El iniciador reutiliza servicios activos y arranca los detenidos autorizados. Verifica base y rol PostgreSQL, recepción WAL de N1-R, MongoDB, health/ready, catálogo, CORS y disponibilidad HTTP de Flutter. La disponibilidad HTTP no sustituye la comprobación funcional en el navegador. Verificar allí que se muestran los datos INT-06 y que el cliente consume la API configurada. Las pruebas automáticas no acreditan todos los endpoints, TLS de MongoDB, todos los roles SQL ni todas las plataformas Flutter.

URLs predeterminadas: API `http://127.0.0.1:8000`, Swagger `/docs`, Flutter `http://127.0.0.1:8081/`. No confundir con el FastAPI Docker local del puerto 8001.

### Variantes

```powershell
& .\scripts\arranque\iniciar_proyecto.ps1 -SinFlutter
& .\scripts\arranque\verificar_proyecto.ps1 -SinFlutter
# Ejemplo con puerto alternativo y origen CORS previamente autorizado
& .\scripts\arranque\iniciar_proyecto.ps1 -PuertoApi 8002 -PuertoFlutter 8082
& .\scripts\arranque\verificar_proyecto.ps1 -UrlApi http://127.0.0.1:8002 -PuertoFlutter 8082
& .\scripts\arranque\iniciar_proyecto.ps1 -EsperaSegundos 90 -EsperaFlutter 300
```

Los parámetros `-Python`, `-EnvApi`, `-EnvMongo` y `-PuertoMongo` permiten adaptar rutas y puerto MongoDB. Las esperas son límites de reintentos; no interrumpen necesariamente una llamada externa bloqueada. Para el verificador usar los mismos parámetros y URL que en el iniciador. Códigos de inicio y verificación: 0 correcto dentro del alcance solicitado; 1 error crítico; 2 analítica degradada.

## 5. Detención controlada

Confirmar previamente que nadie utiliza los servicios y que no hay pedidos, respaldos ni otras operaciones en curso. Cerrar primero Flutter y después Uvicorn mediante `Ctrl+C` en las consolas iniciadas por INT-07. FastAPI Docker gestionado se detiene automáticamente antes de los nodos. No terminar procesos ajenos. Si se reutilizó una aplicación externa, coordinar su cierre si impide la detención de contenedores gestionados.

```powershell
& .\scripts\arranque\detener_proyecto.ps1 -SoloDiagnostico
& .\scripts\arranque\detener_proyecto.ps1
$LASTEXITCODE
```

El diagnóstico no detiene recursos. La detención comprueba el registro, identidad Docker, fecha de inicio, montajes y puertos observados. Solo detiene contenedores iniciados por INT-07 y en orden inverso. Los servicios preexistentes se conservan. Puede esperar a que se cierren las aplicaciones (`-EsperaAplicaciones 30` por defecto); Docker dispone de un margen de 60 segundos por defecto (`-EsperaDocker`). Si un cliente ajeno utiliza las bases sin ocupar uno de los puertos observados, el script no lo detecta necesariamente: la coordinación humana es indispensable. Código 0: detención completada o sin recursos gestionados; 1: no completada.

## 6. Registro y recuperación

Registro de estado en `%LOCALAPPDATA%\CafeteriasUAA\INT07\<hash-de-raiz>\estado.json` y bloqueo `gestion.lock`. Contiene identificadores, fechas, puertos y rutas locales, no cadenas de conexión. No versionar. El hash distingue clones de distinta ubicación, no protege contra manipulación local. Utilizar un único clon para gestionar el entorno y evitar operaciones Docker simultáneas ajenas al mecanismo.

Ante un fallo de arranque parcial, los servicios ya iniciados se conservan. Revisar las consolas y el diagnóstico; usar la detención cuando el registro sea válido y el equipo esté desocupado. Si el registro queda pendiente, cambia la identidad de un contenedor o no coincide la configuración, conciliar manualmente con la responsable. No borrar ni editar el registro para forzar una detención. No ejecutar `docker compose down -v`, `docker volume rm`, `docker system prune`, ni reinicializaciones como forma de recuperación.

## 7. Validación prevista en el equipo de demostración

1. Verificar precondiciones con `-SoloDiagnostico` y registrar los contenedores/volúmenes actuales.
2. Iniciar el mecanismo con los nodos existentes y las aplicaciones propias cerradas. Ejecutar el verificador. Abrir Flutter y confirmar catálogo real de INT-06. No generar nuevos datos solo para probar el arranque.
3. Ejecutar el iniciador nuevamente mientras el entorno esté activo; comprobar reutilización sin duplicados.
4. Cerrar las aplicaciones gestionadas y probar la detención; comprobar que los servicios previamente activos se mantienen.
5. En una ventana de mantenimiento acordada, sin clientes activos y con respaldo existente, comprobar también el arranque desde contenedores detenidos, su detención gestionada y un nuevo arranque. Conservar identificadores y volúmenes; comparar datos de lectura antes/después sin exigir conteos históricos exactos si hubo operaciones legítimas.
6. Validar por separado FastAPI Docker distribuido, conservando TLS, hardening y volumen de imágenes; no cambiar la modalidad probada hasta contar con evidencia. Coordinar INT-08.

## 8. Resultados locales y límites

05/12/2026, equipo de @vabersal05: cinco PNG HTTP 200 e `image/png` desde imagen Docker reconstruida; WebP HTTP 200 antes y después, volumen confirmado; conexión MongoDB autenticada y lectura; seis scripts PowerShell con sintaxis correcta y Python compilado; verificador rechazó entorno incompleto y API local no distribuida; iniciador canceló sin modificar contenedores; detención sin registro devolvió 0 y conservó contenedores y volúmenes; API local siguió disponible. No se han ejecutado todavía las rutas positivas del iniciador y detención sobre la infraestructura distribuida. No se acredita la conexión de FastAPI Docker a esa infraestructura ni el ciclo completo en el equipo de demostración.

## 9. Modo Docker distribuido (INT-07, pendiente de validación positiva)

Requiere Compose >= 2.30, la red existente `cafeterias-uaa-dat11_default`, los certificados INT-03 con SAN de los nombres internos de N0–N3, y un directorio de imágenes existente y accesible por UID 10001. El iniciador transforma `.env.int04` sin sobrescribirlo. Si `.env.int07.docker` ya existe, exige que coincida con lo generado; no lo renueva ni lo elimina. La CA pública se monta en `/run/int07/ca.crt` en lectura; se mantiene `verify-full`. Docker usa puerto 8002 por defecto, Flutter 8081 (único puerto Flutter admitido en este modo por el generador). No usar simultáneamente las dos API para escribir en la misma infraestructura. Cerrar Uvicorn y Flutter antes de cambiar de modalidad; no detener servicios ajenos.

```powershell
& .\scripts\arranque\iniciar_proyecto.ps1 -ModoApi Docker -SoloDiagnostico
$LASTEXITCODE
& .\scripts\arranque\iniciar_proyecto.ps1 -ModoApi Docker -SinFlutter
$LASTEXITCODE
& .\scripts\arranque\verificar_proyecto.ps1 -UrlApi http://127.0.0.1:8002 -SinFlutter
```

El diagnóstico no genera archivos privados ni inicia servicios. El arranque normal genera el env si falta, inicia los nodos existentes, construye la imagen dedicada si no existe el contenedor API y comprueba las 20 conexiones y el alias (consulta de solo lectura) mediante un contenedor temporal `compose run --rm --no-deps -T` sin publicar puertos. Verifica los permisos de CA e imágenes con el usuario no privilegiado. Si aprueba, crea exclusivamente `cafeterias-int07-api-1` con `create --no-build --no-recreate` o reutiliza uno compatible; inicia por ID y registra el inicio. Una configuración distinta o una imagen incompatible se rechaza: no hay recreación automática. El contenedor temporal es el único que se elimina al finalizar. Si falla, revisar la salida local sin compartir secretos; no eliminar registros, redes, volúmenes ni bases.

Cuando apruebe el backend, ejecutar de nuevo sin `-SinFlutter`, con Flutter previo cerrado. Confirmar datos INT-06 e imágenes desde el navegador. Cerrar Flutter con Ctrl+C; confirmar ausencia de operaciones y clientes externos, y ejecutar `detener_proyecto.ps1 -SoloDiagnostico`, luego `detener_proyecto.ps1`. El registro identifica FastAPI Docker gestionado y lo detiene antes de bases; conserva contenedores preexistentes. Si un puerto sigue ocupado o la identidad cambia, cancela la detención de las bases.

Limitaciones: el modo Docker no certifica HTTPS del cliente, controles transversales INT-08 ni escritura efectiva de imágenes solo por comprobar permisos. El hash de Compose y los datos de identidad no sustituyen coordinación de cambios ni garantizan que el código de una imagen reutilizada sea la última revisión. La actualización de un contenedor con configuración o imagen distinta requiere una decisión de mantenimiento explícita. No se ha ejecutado aún el ciclo positivo en el equipo distribuido.

## 10. Actualización de resultados locales — 05/12/2026

La revisión `9369756` amplió el mecanismo a siete scripts PowerShell, todos analizados sin errores de sintaxis en Windows PowerShell. Los diagnósticos Uvicorn (8000) y Docker (8002) cancelaron con código 1 ante la ausencia de infraestructura distribuida; la detención sin registro devolvió 0. No se creó `.env.int07.docker` en el equipo de Python y `/ready` del Docker local en 8001 continuó disponible. La validación estructural de Compose y la autoprueba del generador con datos ficticios resultaron satisfactorias. El verificador INT-04 compiló y detectó la ausencia de configuración privada. Tras corregir Ruff I001, los dos jobs Python de `b0b3fbf` concluyeron con éxito. Estos resultados no acreditan el arranque positivo ni la detención de recursos gestionados en el equipo distribuido.

Consultar el [informe técnico INT-07](../../docs/integracion/arranque_proyecto_int07.md) para la matriz de resultados, evidencias, limitaciones y actividades pendientes. PR #243 e Issue #240 permanecen abiertos al momento de esta actualización. Coordinar la validación con INT-08 (#242).

## Modalidad segura INT-08

La modalidad predeterminada ahora es Seguro (HTTPS 8443, Flutter 8082). Para Uvicorn HTTP historico especificar -ModoApi Uvicorn y en el verificador -UrlApi http://127.0.0.1:8000. Ver [guia segura](README_SEGURO.md).
