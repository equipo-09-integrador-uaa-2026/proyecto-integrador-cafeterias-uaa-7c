# INT-07 — Automatización del arranque, verificación y detención del proyecto

## Información general

- **Proyecto:** Cafeterías Universitarias UAA.
- **Código interno:** INT-07.
- **Issue:** [#240](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/issues/240).
- **Responsable:** Valeria Bernal Salcedo (@vabersal05).
- **Materias relacionadas:** Programación en Python, Ingeniería de Datos I, Programación de Dispositivos Móviles y Seguridad en Sistemas de Cómputo I.
- **Rama:** `feature/int07-arranque-proyecto`.
- **Fecha de actualización:** 05/12/2026.
- **Pull Request:** [#243](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/243).
- **Decisión técnica:** DEC-061 (propuesta, pendiente de revisión del equipo).
- **Estado:** Implementación publicada; pruebas locales satisfactorias dentro de su alcance; validación positiva distribuida pendiente.

## 1. Contexto y objetivo

INT-03 consolidó la infraestructura de datos, INT-04 integró FastAPI con PostgreSQL distribuido e INT-06 preparó el catálogo, usuarios, pedidos y publicaciones sintéticos sobre las bases existentes. INT-07 separa la operación habitual del entorno de su inicialización y carga de datos. Busca reducir los pasos manuales de la demostración final, identificar fallos antes del arranque y detener únicamente recursos gestionados, conservando la información ya preparada.

El equipo de desarrollo de Python dispone de PostgreSQL local, FastAPI Docker y MongoDB. La computadora designada para la demostración, a cargo de @carii-tr, conserva la infraestructura distribuida. Las pruebas de ambos entornos no son equivalentes; los resultados locales no acreditan el ciclo distribuido completo.

## 2. Alcance y arquitectura

| Servicio | Contenedor o proceso | Base / puerto | Persistencia |
|---|---|---|---|
| N0 | `cafeterias-dat11-n0` | `cafeterias_int_n0` / 5433 | `cafeterias-uaa-dat11_dat11_n0` |
| N1 | `cafeterias-dat11-n1` | `cafeterias_int_n1` / 5434 | `cafeterias-uaa-dat11_dat11_n1` |
| N2 | `cafeterias-dat11-n2` | `cafeterias_int_n2` / 5435 | `cafeterias-uaa-dat11_dat11_n2` |
| N3 | `cafeterias-dat11-n3` | `cafeterias_int_n3` / 5436 | `cafeterias-uaa-dat11_dat11_n3` |
| N1-R | `cafeterias-dat12-n1r` | `cafeterias_int_n1` / interno | `cafeterias_dat12_n1r` |
| MongoDB | `cafeterias-analitica-mongodb-1` | `cafeterias_uaa_analitica` / 27018 | `cafeterias-analitica_mongo_datos_analiticos` |
| FastAPI Uvicorn | Python local | 127.0.0.1:8000 | PostgreSQL distribuido y directorio de imágenes |
| FastAPI Docker | `cafeterias-int07-api-1` | 127.0.0.1:8002 → 8000 | PostgreSQL distribuido y montaje de imágenes |
| Flutter Web | Chrome | 127.0.0.1:8081 | Cliente con `URL_API` configurable |

```mermaid
flowchart TD
    F[Flutter Web] --> A{Modalidad API}
    A --> U[Uvicorn local :8000]
    A --> D[FastAPI Docker :8002]
    U -->|TLS, puertos publicados 5433-5436| P[PostgreSQL N0-N3]
    D -->|TLS, red Docker, puerto 5432| P
    P -->|Replicación física de N1| R[N1-R]
    V[Verificador INT-07] --> P
    V --> R
    V --> M[MongoDB analítico]
    U --> I[Directorio persistente de imágenes]
    D --> I
```

MongoDB se conserva como componente analítico independiente; no se presupone que FastAPI lo utilice para persistir cada operación. La comprobación de N1-R es de lectura; no hay promoción ni failover automático. El backend Docker local del puerto 8001 y su volumen nombrado son independientes del modo Docker distribuido.

## 3. Implementación y responsabilidades de los archivos

| Archivo | Función |
|---|---|
| `scripts/arranque/comun.ps1` | Localización del repositorio y entorno virtual; inventario Docker; validación de montajes; consultas de PostgreSQL y MongoDB. |
| `scripts/arranque/aplicaciones.ps1` | Detección de puertos, identificación de procesos, disponibilidad API y Flutter. |
| `scripts/arranque/estado_int07.ps1` | Registro local de identidad y persistencia de servicios gestionados. |
| `scripts/arranque/iniciar_api_int07.py` | Validación privada de modo, CA, TLS, CORS e inicio Uvicorn. |
| `scripts/arranque/iniciar_proyecto.ps1` | Diagnóstico previo, inicio ordenado de infraestructura y aplicaciones, modos Uvicorn/Docker. |
| `scripts/arranque/verificar_proyecto.ps1` | Comprobación independiente de dependencias, nodos, réplica, MongoDB, health, ready, catálogo y Flutter. |
| `scripts/arranque/detener_proyecto.ps1` | Plan y detención controlada de contenedores gestionados. |
| `scripts/arranque/docker_int07.ps1` | Preparación de Compose, verificación TLS, construcción e inicio/reutilización de FastAPI Docker. |
| `scripts/arranque/preparar_docker_int07.py` | Conversión y validación de las conexiones privadas, sin sobrescribir el origen. |
| `backend/compose.int07.yaml` | Overlay distribuido con red externa, CA de solo lectura, imágenes compartidas y puerto independiente. |
| `backend/scripts/verificar_conexiones_int04.py` | Verificación de las 20 conexiones y alias central, desde Windows o entorno Docker. |
| `scripts/arranque/README.md` | Guía operativa, requisitos, recuperación y limitaciones. |

### 3.1. Secuencia de ejecución

```mermaid
flowchart TD
    A[Diagnóstico previo] --> B{Requisitos críticos correctos}
    B -->|No| C[Cancelar sin iniciar servicios]
    B -->|Sí| D[Iniciar o reutilizar N0-N3 y N1-R]
    D --> E[Comprobar MongoDB]
    E --> F[Iniciar o reutilizar API seleccionada]
    F --> G[Health, ready, catálogo y CORS]
    G --> H[Iniciar Flutter si se solicita]
    H --> I[Verificación y diagnóstico final]
```

El inicio de contenedores de datos utiliza recursos existentes; no recrea bases. Se valida su identidad y montaje, y se consulta la base esperada, el rol primario o de réplica y el estado de recepción WAL cuando corresponde. MongoDB se comprueba mediante conexión autenticada y lectura, sin crear índices. Los fallos críticos interrumpen el arranque; la analítica no disponible se informa como degradación.

### 3.2. Modalidad Docker distribuida

Los certificados generados por INT-03 contemplan SAN con los nombres internos de los nodos; su vigencia y presencia reales deben confirmarse en el equipo de demostración. Se transforma el destino de los DSN de Windows (puertos 5433–5436) a `cafeterias-dat11-n0` … `cafeterias-dat11-n3`, puerto interno 5432, en la red externa `cafeterias-uaa-dat11_default`.

El generador conserva roles y bases, credenciales y el alias central; utiliza `.env.int04` como origen y `.env.int07.docker` como destino independiente excluido por Git. Rechaza destinos, parámetros TLS y archivos existentes incompatibles. Exige una CA pública y un directorio de imágenes existente; no publica valores de credenciales. El overlay mantiene `PGSSLMODE=verify-full`, `PGGSSENCMODE=disable`, CA `/run/int07/ca.crt` en lectura, usuario 10001:10001, raíz de solo lectura, capacidades eliminadas, no elevación de privilegios, límites de 1 GiB y 128 procesos, y publicación local. Requiere Compose >= 2.30.

Antes del inicio de una API nueva, la imagen dedicada se utiliza en un contenedor temporal sin publicación de puertos ni dependencias para verificar permisos, 20 sesiones técnicas y el alias central. El verificador consulta identidad, base, TLS y condición de primario; las consultas no modifican registros. El inicio de una API existente comprueba compatibilidad; un cambio de configuración o imagen requiere mantenimiento explícito y no provoca recreación automática. La verificación de permisos del montaje no equivale a una prueba real de escritura de imágenes.

### 3.3. Registro, cierre y recuperación

El registro `estado.json` queda en `%LOCALAPPDATA%/CafeteriasUAA/INT07/<hash-de-raiz>/`, con bloqueo `gestion.lock`. Registra identificadores de contenedores, hora de inicio, PID y fecha de inicio de procesos, puertos observados y estado de gestión. No contiene DSN ni tokens. Los servicios preexistentes no se registran como iniciados por INT-07. Un registro pendiente o una identidad distinta impide autorizar la detención automática.

Para cerrar se confirma que no hay otros clientes activos. Flutter y Uvicorn se cierran ordenadamente con Ctrl+C; la API Docker gestionada puede detenerse automáticamente antes de los contenedores de datos gestionados. La réplica se detiene antes de su primario si corresponde; no se corta N1 si una réplica activa ajena depende de él. El cierre no elimina contenedores, redes o volúmenes. No se ejecuta rollback destructivo si el inicio falla parcialmente. El registro no es una barrera frente a manipulación local ni coordina operaciones externas de Docker.

## 4. Plan de trabajo y estado

| Etapa | Actividad | Estado al 05/12/2026 |
|---|---|---|
| P0 | Diagnóstico y coordinación | Realizado |
| P1 | Compatibilidad Docker, imágenes | Docker local e imágenes comprobados; Docker distribuido implementado, pendiente de ejecución real |
| P2 | PostgreSQL, réplica y MongoDB | Funciones implementadas; inventario y MongoDB comprobados localmente; nodos distribuidos pendientes |
| P3 | FastAPI y Flutter | Implementados ambos modos; pruebas locales de sintaxis y rechazo; ejecución integrada pendiente |
| P4 | Arranque, verificación y detención | Implementados; comprobaciones negativas locales satisfactorias |
| P5 | Pruebas y conservación | Pruebas locales realizadas; ciclo positivo pendiente |
| P6 | Equipo de demostración | Pendiente de resultados de @carii-tr |
| P7 | Documentación, trazabilidad y revisión | En curso mediante PR #243 |

## 5. Resultados comprobados y matriz de pruebas

El 05/12/2026, @vabersal05 ejecutó las comprobaciones en Windows PowerShell. La ausencia de los cinco contenedores distribuidos y de `.env.int04` es una condición conocida de ese equipo. Un código 1 en estas pruebas negativas significa que el mecanismo detectó correctamente el entorno no preparado, no que se haya validado el arranque positivo.

| Prueba | Resultado observado | Alcance / límite |
|---|---|---|
| Reconstrucción de FastAPI local | Imagen construida en 42.6 s; contenedor healthy | PostgreSQL local, puerto 8001; no distribuido |
| PNG INT-06 | 5/5: cafe, combo, comida, postre y refresco; HTTP 200, image/png | Docker local reconstruido |
| WebP existente | HTTP 200, image/webp antes y después; mismo volumen montado en `/app/uploads/productos`; archivo de 39 312 bytes visible | No acredita escritura desde Docker distribuido |
| Dependencias y rutas | Detección del entorno `backend/.venv`, Docker y Flutter | Windows local |
| MongoDB | Volumen esperado en `/data/db`; conexión autenticada y lectura de evento correctas | Sin escrituras |
| Verificador | Rechazo de nodos ausentes; rechazo de API local en 8001; `-SinFlutter` omite cliente; código 1 | No acredita readiness distribuida |
| Protección del inicio | Cancelación previa a modificaciones; comparación de ID, nombre y estado de contenedores sin diferencias | Entorno incompleto |
| Puertos | 8000 libre, 8001 ocupado, 8081 libre en el momento de la prueba | No equivale a validación de inicio de procesos |
| Python y PowerShell | Compilación Python; 7/7 scripts PowerShell analizados sin errores de sintaxis | No acredita todos los caminos de ejecución |
| Compose distribuido | `config --no-env-resolution --quiet` código 0; red externa, puerto 8002, montajes, UID y límites correctos | Validación estructural, no conectividad ni rutas reales |
| Generador Docker | Autoprueba código 0; 20 conexiones y alias ficticios, caracteres reservados, origen intacto y rechazo de sobrescritura, TLS débil y hostaddr | Sin conexiones reales; `.env.int07.docker` no creado en el repositorio |
| Verificador INT-04 ampliado | Compilación correcta; ayuda de parámetros; ausencia de `.env.int04` detectada con código 1 | 20 sesiones reales desde Docker pendientes |
| Selección de modalidad | Uvicorn 8000 y Docker 8002; ambos cancelan con código 1 en entorno incompleto | No se generan configuraciones privadas |
| Detención sin registro | Código 0; comparación anterior de contenedores y volúmenes sin cambios; `/ready` local sigue disponible | No acredita detención de recursos realmente gestionados |
| CI Python | Dos comprobaciones `Calidad, pruebas y seguridad Python` concluyeron con éxito en `b0b3fbf` | No se atribuyen nuevos conteos de pytest o cobertura sin consultar el detalle del job |

### 5.1. Incidencias resueltas

| Incidencia | Resolución |
|---|---|
| PowerShell bloqueó el script descargado sin firma | `Unblock-File` aplicado individualmente; sin cambio permanente de políticas. |
| MongoDB: dependencia Python ausente | Se verificaron las dependencias del entorno virtual y se obtuvo posteriormente conexión autenticada y lectura correctas. |
| Inspección de montajes no verificaba volumen | Se corrigió la consulta Docker y se confirmó nombre, tipo y destino del montaje. |
| CI: Ruff I001 en `verificar_conexiones_int04.py` | Reordenamiento de imports; nueva revisión `b0b3fbf` con CI satisfactorio. |

## 6. Reproducción y criterios de aceptación pendientes

La guía operativa se mantiene en [scripts/arranque/README.md](../../scripts/arranque/README.md). No es necesario repetir cargas de INT-06. Los comandos de referencia desde la raíz son:

```powershell
& .\scripts\arranque\iniciar_proyecto.ps1 -ModoApi Uvicorn -SoloDiagnostico
& .\scripts\arranque\iniciar_proyecto.ps1 -ModoApi Uvicorn
& .\scripts\arranque\verificar_proyecto.ps1
```

Cerrar ordenadamente Flutter y Uvicorn y coordinar la detención antes de cambiar de modalidad:

```powershell
& .\scripts\arranque\detener_proyecto.ps1 -SoloDiagnostico
& .\scripts\arranque\detener_proyecto.ps1
```

Solo continuar si el diagnóstico positivo y la detención correspondiente lo permiten. Para Docker:

```powershell
& .\scripts\arranque\iniciar_proyecto.ps1 -ModoApi Docker -SoloDiagnostico
& .\scripts\arranque\iniciar_proyecto.ps1 -ModoApi Docker -SinFlutter
& .\scripts\arranque\verificar_proyecto.ps1 -UrlApi http://127.0.0.1:8002 -SinFlutter
& .\scripts\arranque\iniciar_proyecto.ps1 -ModoApi Docker
& .\scripts\arranque\verificar_proyecto.ps1 -UrlApi http://127.0.0.1:8002
```

Inicio y verificación: 0 correcto dentro del alcance solicitado, 1 error crítico, 2 analítica degradada. Detención: 0 completada o sin recursos gestionados, 1 no completada. Si hay un error, revisar antes de avanzar; no modificar TLS ni eliminar recursos para forzar el resultado.

| Validación en el equipo de demostración | Estado |
|---|---|
| Diagnóstico positivo de N0–N3, N1-R y MongoDB | Pendiente |
| Arranque Uvicorn, `/health`, `/ready`, catálogo y Flutter con datos INT-06 | Pendiente |
| Reutilización sin duplicados y conservación de servicios preexistentes | Pendiente |
| Docker: 20/20 conexiones TLS y alias, API disponible | Pendiente |
| Flutter con Docker y lectura de imágenes PNG/WebP existentes | Pendiente |
| Escritura de imagen de prueba, si procede y se coordina | Pendiente |
| Ciclo positivo de arranque, detención y nuevo arranque de contenedores gestionados, en ventana acordada | Pendiente |
| Comparación de identificadores, volúmenes y datos de lectura antes/después | Pendiente |
| Revisión del equipo, actualización documental y merge del PR #243 | Pendiente |

No detener bases activas para una prueba sin coordinar una ventana de mantenimiento, confirmar respaldos y ausencia de clientes. Los respaldos de INT-06 no constituyen una restauración ensayada ni incluyen todos los roles globales; INT-07 no amplía su alcance a respaldo y restauración automática.

## 7. Evidencias y trazabilidad

Se incorporan extractos de salidas reales de terminal aportadas por la responsable. Se omitieron rutas personales de los prompts y partes no necesarias; no se generaron resultados de ejecución nuevos. No representan una transcripción completa de todas las sesiones.

- [01 — Docker local, imágenes y disponibilidad](evidencias/int07/01_docker_local_imagenes.txt).
- [02 — Diagnóstico final de ambas modalidades y detención sin registro](evidencias/int07/02_diagnostico_local_final.txt).
- [CI Python — ejecución 47518684374](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47518684374/job/145669889864).
- [CI Python — ejecución 47518679165](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47518679165/job/145669874688).

Las demás comprobaciones locales están descritas en la matriz de la sección 5 a partir de las salidas comunicadas durante el desarrollo. Las evidencias positivas de @carii-tr se incorporarán después de su ejecución. No incluir `.env`, DSN completos, tokens, contraseñas, llaves privadas ni respaldos.

Commits principales: `116dd10` (mecanismo base), `151dbdd` (Compose, generador y verificador), `9369756` (automatización de ambas modalidades), `b0b3fbf` (corrección Ruff). PR #243 abierto. Issue #240 abierto. Decisión DEC-061. Uso de IA registrado en [bitácora](../bitacora_ia.md).

## 8. Límites y coordinación con INT-08

Uvicorn es la modalidad predeterminada. Docker distribuido es opcional y su ejecución positiva está pendiente. El generador requiere las URI y configuraciones contempladas, CA válida y directorio existente; el origen Flutter predeterminado debe estar permitido explícitamente. No se acredita HTTPS cliente-API, TLS de MongoDB, firewall, NAT, ACL, SSH ni la aplicación definitiva de controles transversales por estas pruebas. INT-08 (Issue #242) integra y verifica esos controles y los permisos complementarios de pedidos del gestor, sin duplicar cargas ni alterar la réplica directamente. El mecanismo no prueba todos los endpoints ni plataformas móviles, no proporciona failover automático y las esperas limitan reintentos, no necesariamente comandos externos bloqueados. PowerShell 7 no está acreditado. La detención de aplicaciones locales es semiautomática y requiere coordinación humana.

## 9. Conclusiones

INT-07 dispone de una implementación reproducible publicada para operar el entorno previamente poblado en dos modalidades. Las comprobaciones locales respaldan el diagnóstico preventivo, conservación de recursos, disponibilidad del backend local e imágenes, configuración estructural y transformación privada con datos ficticios. El cumplimiento final del Issue #240 se determinará con la validación positiva en el equipo de demostración, la revisión del PR y las evidencias correspondientes. No se declara cerrado el ciclo distribuido ni la integración definitiva de Seguridad.

## 10. Referencias internas

- [INT-06: carga de datos de demostración](carga_datos_demostracion_int06.md) — Issue #226, PR #236, DEC-060.
- [INT-04: configuración distribuida](../../database/integracion_int04/postgresql/README.md) — Issue #215, PR #223, DEC-059.
- INT-03 — Issue #204, PR #212, DEC-058.
- [Cierre de Seguridad](../seguridad/cierre_final_seguridad.md) — PR #239.
- Docker FastAPI local — Issue #156, PR #157.
- [Registro de decisiones](../registro_decisiones.md).
