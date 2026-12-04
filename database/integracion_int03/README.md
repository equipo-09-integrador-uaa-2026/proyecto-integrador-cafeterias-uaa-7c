
# INT-03 — Consolidación de la infraestructura de Ingeniería de Datos

## 1. Información general

- **Proyecto:** Cafeterías UAA.
- **Asignatura:** Ingeniería de Datos I.
- **Entrega:** Final.
- **Responsable:** Vanessa Carolina Torres Rojas.
- **Periodo de implementación:** 03–04 de diciembre de 2026.
- **Issue:** #204.
- **Rama:** `feature/int03-consolidacion-ingenieria`.
- **Estado:** Infraestructura consolidada y validada experimentalmente; integración distribuida con FastAPI pendiente.

## 2. Objetivo

Consolidar las implementaciones desarrolladas durante las entregas anteriores de Ingeniería de Datos mediante una infraestructura PostgreSQL distribuida y un componente analítico MongoDB, verificando:

- Instalación del modelo relacional actualizado.
- Fragmentación horizontal y derivada por campus.
- Directorio de fragmentos.
- Reconstrucción lógica de datos.
- Replicación física.
- Disponibilidad y recuperación.
- Roles y privilegios.
- Autenticación SCRAM-SHA-256.
- Cifrado TLS.
- Respaldos y restauraciones.
- Alimentación analítica mediante Python.
- Conciliación de indicadores.
- Sincronización controlada de referencias.
- Conservación de los laboratorios anteriores.

## 3. Infraestructura utilizada

### 3.1. PostgreSQL

| Nodo | Contenedor | Base de integración | Puerto del host |
|---|---|---|---:|
| N0 | cafeterias-dat11-n0 | cafeterias_int_n0 | 5433 |
| N1 | cafeterias-dat11-n1 | cafeterias_int_n1 | 5434 |
| N2 | cafeterias-dat11-n2 | cafeterias_int_n2 | 5435 |
| N3 | cafeterias-dat11-n3 | cafeterias_int_n3 | 5436 |
| N1-R | cafeterias-dat12-n1r | cafeterias_int_n1 | Sin publicación directa |

### 3.2. Responsabilidades de los nodos

- N0: datos de referencia y directorio de fragmentos.
- N1: fragmento correspondiente a Campus Central.
- N2: fragmento correspondiente a Posta Zootécnica.
- N3: fragmento correspondiente a Campus Sur.
- N1-R: réplica física asíncrona de N1.

Cada fragmento contiene el modelo relacional actualizado y las referencias necesarias para conservar la integridad local.

El nodo N0 se protege mediante una restricción que impide registrar pedidos directamente.

### 3.3. MongoDB

| Componente | Configuración |
|---|---|
| Versión | MongoDB 8.0.38 |
| Contenedor | cafeterias-analitica-mongodb-1 |
| Base | cafeterias_uaa_analitica |
| Colección | eventos_consulta |
| Puerto publicado | 127.0.0.1:27018 |
| Persistencia | Volumen Docker |
| Arquitectura | Standalone |
| Cliente Python | PyMongo |
| Procesamiento | Pandas |
| Visualización | Matplotlib |

## 4. Arquitectura lógica

```mermaid
flowchart TD
    FL[Flutter]
    API[FastAPI]
    N0[N0 - Referencias y directorio]
    N1[N1 - Campus Central]
    N2[N2 - Posta Zootecnica]
    N3[N3 - Campus Sur]
    R1[N1-R - Replica fisica]
    ETL[ETL Python]
    MONGO[(MongoDB)]
    PD[Pandas]
    MPL[Matplotlib]

    FL --> API
    API -. Integracion pendiente .-> N0
    API -. Enrutamiento pendiente .-> N1
    API -. Enrutamiento pendiente .-> N2
    API -. Enrutamiento pendiente .-> N3

    N0 -->|Sincronizacion manual de menus| N1
    N0 -->|Sincronizacion manual de menus| N2
    N0 -->|Sincronizacion manual de menus| N3

    N1 -->|Streaming WAL TLS| R1

    ETL --> MONGO
    MONGO --> PD
    PD --> MPL
```

Las conexiones punteadas representan la integración distribuida pendiente con FastAPI, no conexiones funcionales acreditadas por INT-03.

## 5. Requisitos

- Windows con PowerShell.
- Docker Desktop.
- Docker Compose.
- PostgreSQL 18.
- MongoDB 8.0.
- OpenSSL disponible en los contenedores PostgreSQL.
- Python y entorno virtual del proyecto.
- Dependencias del backend instaladas.
- Credenciales privadas de los servicios.
- Infraestructura previa DAT-11 y DAT-12.

Los comandos deben ejecutarse desde la raíz del repositorio.

No deben incorporarse al repositorio contraseñas, claves privadas, archivos `.env` reales, respaldos de bases de datos ni configuraciones que contengan secretos.

## 6. Estructura de archivos

```text
database/integracion_int03/
├── README.md
├── postgresql/
│   ├── 01_instalar_modelo.ps1
│   ├── 02_configurar_fragmentacion.ps1
│   ├── 03_directorio_fragmentos.sql
│   ├── 04_proteger_nodo_central.sql
│   ├── 05_cargar_datos_prueba.ps1
│   ├── 06_configurar_roles.sql
│   ├── 07_aplicar_seguridad.ps1
│   ├── 08_generar_certificados.ps1
│   ├── 09_habilitar_tls.ps1
│   ├── 10_configurar_hba.ps1
│   ├── 11_configurar_autenticacion.ps1
│   ├── 12_cifrar_replicacion.ps1
│   ├── 13_exigir_tls_wal.ps1
│   ├── 14_verificar_referencias.sql
│   ├── 15_verificar_diferencias_referencias.sql
│   └── 16_sincronizar_menu.ps1
├── mongodb/
│   ├── 01_verificar_mongodb.js
│   └── 02_verificar_restauracion.js
└── pruebas/
    ├── 01_verificar_rechazos.ps1
    ├── 02_reconstruccion_global.ps1
    ├── 03_verificar_autorizacion.ps1
    ├── 04_verificar_disponibilidad.ps1
    └── 05_verificar_sincronizacion_menu.ps1
```

Se incluyen 23 scripts técnicos y de verificación.

## 7. Preparación de la infraestructura

La consolidación reutiliza los contenedores y volúmenes de los laboratorios anteriores.

Antes de realizar modificaciones:

1. Comprobar contenedores, redes y volúmenes.
2. Verificar el estado de los primarios y la réplica.
3. Identificar las bases históricas.
4. Generar respaldos PostgreSQL mediante pg_dump.
5. Verificar la integridad SHA-256 de los respaldos.
6. Respaldar los archivos de configuración.
7. Mantener los respaldos fuera del repositorio.

No utilizar `docker compose down -v`, `docker volume prune` ni eliminar las bases históricas.

## 8. Orden de implementación PostgreSQL

| Orden | Script | Propósito |
|---:|---|---|
| 1 | 01_instalar_modelo.ps1 | Instalar el modelo relacional actualizado. |
| 2 | 02_configurar_fragmentacion.ps1 | Restringir los pedidos por campus. |
| 3 | 03_directorio_fragmentos.sql | Registrar los seis fragmentos. |
| 4 | 04_proteger_nodo_central.sql | Impedir pedidos en N0. |
| 5 | 05_cargar_datos_prueba.ps1 | Incorporar referencias y pedidos sintéticos. |
| 6 | 06_configurar_roles.sql | Definir roles y privilegios. |
| 7 | 07_aplicar_seguridad.ps1 | Aplicar la configuración de seguridad. |
| 8 | 08_generar_certificados.ps1 | Generar certificados individuales. |
| 9 | 09_habilitar_tls.ps1 | Habilitar TLS en las instancias. |
| 10 | 10_configurar_hba.ps1 | Restringir conexiones de servicio. |
| 11 | 11_configurar_autenticacion.ps1 | Habilitar cuentas representativas con SCRAM. |
| 12 | 12_cifrar_replicacion.ps1 | Cifrar la conexión WAL. |
| 13 | 13_exigir_tls_wal.ps1 | Rechazar replicación no cifrada. |
| 14 | 14_verificar_referencias.sql | Comparar conteos y huellas. |
| 15 | 15_verificar_diferencias_referencias.sql | Comparar equivalencia funcional. |
| 16 | 16_sincronizar_menu.ps1 | Propagar registros de menú desde N0. |

Los archivos 06 y 07 forman parte del mismo procedimiento: el script PowerShell aplica la configuración SQL.

La generación de certificados requiere una autoridad certificadora local previamente preparada. Sus claves privadas deben conservarse en almacenamiento protegido.

La instalación se realizó por etapas, con verificaciones intermedias. No existe un instalador único que automatice todo el procedimiento desde una infraestructura vacía.

Varios scripts son de ejecución inicial y rechazan configuraciones existentes. No deben ejecutarse nuevamente de manera indiscriminada sobre las instancias ya consolidadas.

## 9. Pruebas PostgreSQL

### 9.1. Rechazos de fragmentación

```powershell
powershell -ExecutionPolicy Bypass -File "database/integracion_int03/pruebas/01_verificar_rechazos.ps1"
```

Resultado observado: cinco pruebas negativas satisfactorias.

### 9.2. Reconstrucción global

```powershell
powershell -ExecutionPolicy Bypass -File "database/integracion_int03/pruebas/02_reconstruccion_global.ps1"
```

Resultado observado:

| Nodo | Pedidos | Importe |
|---|---:|---:|
| N1 | 1 | 71.00 |
| N2 | 1 | 150.00 |
| N3 | 1 | 180.00 |
| Total | 3 | 401.00 |

- Identificadores duplicados: 0.
- Pedidos fuera de su fragmento: 0.
- Totales incorrectos: 0.

### 9.3. Autorización

```powershell
powershell -ExecutionPolicy Bypass -File "database/integracion_int03/pruebas/03_verificar_autorizacion.ps1"
```

Resultado observado: 20/20 verificaciones satisfactorias mediante SET ROLE.

Se realizaron adicionalmente cinco conexiones autenticadas mediante SCRAM y TLS, así como cuatro pruebas negativas de autenticación en N0.

### 9.4. Disponibilidad y recuperación

```powershell
powershell -ExecutionPolicy Bypass -File "database/integracion_int03/pruebas/04_verificar_disponibilidad.ps1"
```

Se detuvo controladamente N2, comprobando la disponibilidad independiente de N1 y N3.

Después de recuperar N2 se reconstruyeron los tres pedidos originales por un importe de 401.00.

La prueba debe ejecutarse exclusivamente en un entorno autorizado, sin operaciones concurrentes que dependan de N2.

### 9.5. Sincronización de menú

```powershell
powershell -ExecutionPolicy Bypass -File "database/integracion_int03/pruebas/05_verificar_sincronizacion_menu.ps1"
```

Se comprobó la propagación de un cambio de disponibilidad desde N0 hacia N1, N2 y N3, así como su recepción mediante replicación física en N1-R.

El estado original fue restaurado satisfactoriamente.

## 10. Verificación de MongoDB

Identificar el contenedor:

```powershell
$mongo = docker compose -f backend/mongodb/compose.yaml ps -q mongodb
```

Copiar y ejecutar el verificador:

```powershell
docker cp "database/integracion_int03/mongodb/01_verificar_mongodb.js" "${mongo}:/tmp/01_verificar_mongodb.js"

docker exec $mongo mongosh --quiet --file /tmp/01_verificar_mongodb.js
```

La colección debe existir antes de consultar sus índices.

El script permite verificar la autenticación, conteos, índices, distribución de eventos y ausencia de identificadores duplicados.

## 11. Alimentación analítica mediante Python

Se reutiliza el código existente del backend sin modificar sus módulos funcionales.

### 11.1. Conexión e índices

```powershell
& .venv/Scripts/python.exe backend/scripts/probar_conexion_mongodb.py
```

### 11.2. Carga sintética

```powershell
& .venv/Scripts/python.exe backend/scripts/ejecutar_analitica_mongodb.py --cantidad 100000 --semilla 2026
```

La ejecución debe realizarse sobre la colección experimental preparada, evitando mezclar conjuntos de eventos diferentes.

### 11.3. Conciliación

```powershell
& .venv/Scripts/python.exe backend/scripts/verificar_indicadores_mongodb.py
```

### 11.4. Resultados observados

- Documentos almacenados: 100 000.
- Índices: 3.
- Identificadores duplicados: 0.
- Documentos nuevos durante la segunda carga: 0.
- Documentos existentes reconocidos: 100 000.
- Conciliación mediante Pandas: satisfactoria.
- Gráficas generadas mediante Matplotlib: 3.

### 11.5. Limitación de cobertura

El generador sintético utilizado contempla actualmente los campus 1 y 2, produciendo 50 000 eventos para cada uno.

Campus Sur debe incorporarse posteriormente en coordinación con la responsable de Python.

## 12. Respaldos y restauraciones

### 12.1. PostgreSQL

Se generaron cinco respaldos lógicos mediante pg_dump:

- Cuatro bases históricas de los nodos N0 a N3.
- Base local de desarrollo cafeterias_uaa_dev.

Se comprobó su legibilidad e integridad SHA-256.

La base de desarrollo se restauró en una base independiente, obteniendo:

- 20 tablas.
- 13 funciones.
- 1 procedimiento.
- 13 triggers.
- 39 índices totales.
- 162 restricciones.
- Coincidencia de conteos y huellas de las 20 tablas.

### 12.2. MongoDB

Se generó un respaldo comprimido mediante mongodump y se restauró en:

`cafeterias_int03_recovery`

Resultados:

- 100 000 documentos originales.
- 100 000 documentos restaurados.
- Cero documentos fallidos.
- Tres índices coincidentes.
- Huellas de datos coincidentes.

El archivo de respaldo tuvo un tamaño de 1 638 059 bytes.

SHA-256:

`33FCAC7DE535CDC48047EA58F40F34AB215D255BBA0F97F73B73D8BDA0946E5C`

La huella del archivo dentro del contenedor coincidió con la copia externa en Windows.

### 12.3. Verificador de restauración MongoDB

```powershell
docker cp "database/integracion_int03/mongodb/02_verificar_restauracion.js" "${mongo}:/tmp/02_verificar_restauracion.js"

docker exec $mongo mongosh --quiet --file /tmp/02_verificar_restauracion.js
```

Esta comprobación requiere que la base de recuperación haya sido creada previamente mediante mongorestore.

## 13. Seguridad

Se implementaron los siguientes controles PostgreSQL:

- Cinco tipos de roles de servicio.
- Separación de privilegios por nodo.
- Revocación de permisos públicos seleccionados.
- Vistas analíticas restringidas.
- Cinco cuentas representativas habilitadas con LOGIN.
- Autenticación SCRAM-SHA-256.
- Autoridad certificadora local.
- Cinco certificados individuales.
- Protección de claves privadas mediante permisos 600.
- TLS habilitado en cinco instancias.
- Validación de identidad mediante verify-full.
- Restricciones de conexión mediante pg_hba.conf.
- Replicación WAL cifrada mediante TLS 1.3.
- Rechazo de replicación sin cifrado para dat12_replica.

Las pruebas observaron negociaciones TLS 1.3 mediante TLS_AES_256_GCM_SHA384.

Los controles se limitan a los roles, conexiones y operaciones evaluados. No constituyen una auditoría integral de seguridad.

## 14. Sincronización de referencias

Se compararon ocho tablas:

- campus
- cafeteria
- establecimiento
- categoria
- producto
- menu
- usuario
- rol

Se comprobó equivalencia funcional en las ocho tablas.

Inicialmente se encontraron diferencias temporales en `menu.actualizado_en` y `usuario.fecha_registro`.

La sincronización controlada de menú permitió obtener huellas idénticas en los cuatro nodos y N1-R.

El procedimiento utiliza INSERT ON CONFLICT DO UPDATE y se ejecuta manualmente.

No se implementó sincronización automática de usuarios, roles ni de todas las referencias compartidas.

## 15. Limitaciones y actividades pendientes

- Integración efectiva de FastAPI con los nodos distribuidos.
- Enrutamiento de pedidos según campus.
- Conciliación de los permisos adicionales requeridos por Python.
- Gestión distribuida de usuarios, roles, foros, pagos y cargos pendientes.
- Sincronización automática y completa de referencias.
- Incorporación de Campus Sur al generador analítico de Python.
- Alimentación MongoDB mediante eventos reales de la aplicación.
- Replicación física individual de N0, N2 y N3.
- Failover automático.
- Alta disponibilidad integral.
- Transacciones distribuidas entre nodos.
- Cifrado integral en reposo de los volúmenes de integración.
- Cifrado TLS de MongoDB dentro de INT-03.
- Revisión independiente y validación final conjunta.

La disponibilidad comprobada corresponde a un laboratorio local. La replicación asíncrona no garantiza pérdida de datos cero.

Los antecedentes de failover, partición de red, resincronización, cifrado en reposo y enmascaramiento permanecen documentados en sus actividades DAT originales.

## 16. Trazabilidad

- Issue: #204.
- Rama: `feature/int03-consolidacion-ingenieria`.
- Commit de infraestructura: `6f4eeb6`.
- Commit de seguridad, MongoDB y sincronización: `6d7bae6`.
- Incorporación de main: `01c9caf`.
- Pull Request: pendiente.
- Documento técnico: `docs/ingenieria/consolidacion_ingenieria_int03.md`.
- Evidencias: `docs/ingenieria/evidencias_ingenieria/issue_204/`.
- Bitácora IA: `docs/bitacora_ia.md`.
- Registro de decisiones: `docs/registro_decisiones.md`.


Se incorporaron 182 evidencias PNG originales, clasificadas y renombradas de manera consecutiva del 001 al 182.
Las evidencias se encuentran disponibles en la [carpeta de evidencias del Issue #204](../../docs/ingenieria/evidencias_ingenieria/issue_204/).


## 17. Conclusión

INT-03 permitió consolidar experimentalmente los componentes PostgreSQL y MongoDB desarrollados durante Ingeniería de Datos.

Se comprobaron la fragmentación, reconstrucción lógica, replicación física, controles de seguridad, disponibilidad parcial, recuperación, integridad de respaldos, alimentación analítica y sincronización manual de menús.

La infraestructura constituye una base técnica para continuar la integración con Python y Flutter.

No se acredita todavía una implementación distribuida completa de Cafeterías UAA, debido a las dependencias de integración pendientes.
