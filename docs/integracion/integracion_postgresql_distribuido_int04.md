# INT-04 · Integración de FastAPI con PostgreSQL distribuido

- Código interno: INT-04.
- Issue: #215.
- Pull Request: #223.
- Rama: `feature/int04-integracion-postgresql-distribuido`.
- Decisión técnica: DEC-059.
- Responsable: @carii-tr.
- Fecha de pruebas: 4 de diciembre de 2026 (hora de México).
- Área: integración de Ingeniería de Datos, Python y Seguridad.
- Estado: implementación y validación realizadas; pendiente de integración en main.

## 1. Objetivo y alcance

Integrar el backend existente con los nodos consolidados en INT-03, conservando las modalidades de ejecución anteriores y reutilizando los repositorios transaccionales de Python. El catálogo, la identidad y la autorización central se consultan en N0; los pedidos se almacenan en el fragmento correspondiente al campus del establecimiento, no al campus de origen del consumidor.

## 2. Arquitectura

| Nodo | Base | Puerto local | Función |
|---|---|---:|---|
| N0 | `cafeterias_int_n0` | 5433 | Catálogo, identidad, directorio, funciones centrales |
| N1 | `cafeterias_int_n1` | 5434 | Campus Central |
| N2 | `cafeterias_int_n2` | 5435 | Posta Zootécnica |
| N3 | `cafeterias_int_n3` | 5436 | Campus Sur |
| N1-R | Réplica de N1 | Sin puerto publicado | Replicación de INT-03, no utilizada como destino de escritura de la API |

```mermaid
flowchart TD
    A[FastAPI] --> B[N0: catálogo y directorio]
    A --> C[N1: Campus Central]
    A --> D[N2: Posta Zootécnica]
    A --> E[N3: Campus Sur]
    C -. Replicación existente .-> F[N1-R]
```

## 3. Implementación

- `backend/.env.example`: variables de conexión por función y nodo, sin credenciales reales.
- `dependencies.py`: selección de dependencias según el modo configurado.
- `repositories/conexiones_distribuidas.py`: resolución del nodo por establecimiento mediante el directorio de fragmentos y selección de DSN.
- `repositories/pedidos.py`: creación dirigida al fragmento, listado propio consolidado y búsqueda del detalle en los fragmentos.
- `repositories/sincronizacion_distribuida.py`: actualización de referencias de catálogo e identidad necesarias para las operaciones; consulta de permisos en N0 y sincronización de roles/asignaciones requeridos por la operación administrativa. Las credenciales centrales no se copian al crear referencias de usuarios (marcador `!`); se conservan los hashes ya existentes.
- `repositories/administracion_distribuida.py`: consultas del gestor e indicadores por establecimiento, búsqueda y actualización de estados por identificador de pedido.
- `routers/health.py`: reconocimiento de los tres modos y comprobación de disponibilidad representativa de N0–N3.
- `backend/scripts/verificar_conexiones_int04.py`: comprobación de las 20 conexiones, identidad de sesión y TLS.
- `database/integracion_int04/postgresql/`: seis scripts SQL de permisos y un script PowerShell de reglas HBA.

## 4. Seguridad y configuración

Se reutilizaron los certificados de INT-03, con `sslmode=verify-full`, autenticación SCRAM y cuentas separadas por función. La prueba de conectividad confirmó TLS 1.3 y cifrado `TLS_AES_256_GCM_SHA384` en las 20 sesiones. El archivo privado `backend/.env.int04` permanece fuera de Git; contiene los DSN, la ruta de la CA y el secreto JWT. La API se ejecutó localmente en `127.0.0.1:8000` (HTTP de laboratorio; TLS verificado corresponde al enlace PostgreSQL).

Se utilizaron cuentas sintéticas con correos `@example.invalid`. La asignación de administrador general y gestor se preparó directamente mediante SQL en el laboratorio, no mediante el flujo de asignación de responsables de la aplicación.

## 5. Resultados de pruebas

| Prueba | Resultado observado |
|---|---|
| Conexiones PostgreSQL | 20/20, cero fallos |
| Health y ready | Modo distribuido configurado y disponible |
| Catálogo | 3 campus, 3 cafeterías, 3 establecimientos y 3 productos |
| Registro, login y perfil | Correctos; JWT emitido y perfil recuperado |
| Creación de pedidos | 3/3 |
| Ubicación física | N0: 0; N1, N2 y N3: 1 pedido del cliente de prueba cada uno |
| Historial global y detalle | 3/3, cantidades, importes y estados correctos |
| Referencia de usuario | Mismo UUID en N0, N1, N2 y N3 |
| Consultas administrativas | 18/18 resultados esperados entre los tres perfiles |
| Actualización de estados | 3/3 de PENDIENTE a ACEPTADO, persistidos en su nodo |
| Historial de transiciones | 2 movimientos por pedido |
| Actualización no autorizada | 3/3 HTTP 403 para usuario general |
| Regresión Python | 683 aprobadas, 0 fallidas, 1 advertencia, 23.21 s |
| Reconocimiento de modos anteriores | HTTP 200 en demo, postgres y postgres_distribuido |

### 5.1 Conciliación de pedidos INT-04

| Nodo | UUID del pedido | Producto | Cantidad | Total MXN |
|---|---|---|---:|---:|
| N1 | `1d8eecc0-37b5-44a2-b73a-b23b94a9cc17` | Molletes INT03 | 2 | 71.00 |
| N2 | `3c3a2f30-d5e2-4b33-af02-cbac18b93c5e` | Torta INT03 | 2 | 100.00 |
| N3 | `2f34aa4e-bb71-4585-ad58-df4528ecd124` | Ensalada INT03 | 2 | 90.00 |
| | | Total | 6 | **261.00** |

Los importes de la API en centavos coinciden con los importes SQL. Los pedidos se crearon con efectivo simulado. Las fechas de la API están expresadas en UTC (5 de diciembre a las 00:07 y 00:18), equivalentes al 4 de diciembre a las 18:07 y 18:18 en México.

### 5.2 Autorización de consultas administrativas

| Campus | Usuario general (pedidos/indicadores) | Admin general | Gestor asignado a Central |
|---|---|---|---|
| Central | 403/403 | 200/200 | 200/200 |
| Posta | 403/403 | 200/200 | 403/403 |
| Sur | 403/403 | 200/200 | 403/403 |

Los indicadores recuperaron dos pedidos por establecimiento (uno de INT-03 y uno de INT-04). No se comprobó el ranking de productos vendidos con pedidos entregados; los pedidos estaban pendientes al consultar los indicadores.

## 6. Incidencias resueltas

- Autenticación de cuentas PostgreSQL: se configuraron contraseñas y acceso de los roles hasta obtener 20/20 conexiones.
- Inicio de FastAPI: faltaba `python-multipart` en el entorno virtual; se instaló la dependencia ya declarada.
- Health: no reconocía `postgres_distribuido`; se incorporó el nuevo modo sin eliminar los anteriores.
- Login: el secreto JWT inicial tenía 23 bytes, por debajo del mínimo de 32; se generó un secreto privado de 64 caracteres y se reinició la API.
- Pytest: una advertencia de obsolescencia de Starlette/httpx, sin fallos de pruebas; no se modificaron dependencias por esa advertencia.

## 7. Evidencias

Ruta: [`evidencias/int04/`](evidencias/int04/). Se dispone de 60 evidencias PNG: 50 correspondientes a la implementación inicial y 10 correspondientes a las comprobaciones adicionales. Las capturas 15 y 17 se excluyeron por contener información potencialmente sensible. Los resultados de pytest y Ruff se respaldan mediante las salidas de terminal registradas durante las pruebas.

| Evidencias | Contenido |
|---|---|
| 01–14, 16 | Permisos SQL, HBA, TLS y preparación del entorno |
| 18–19 | Conectividad TLS 20/20 |
| 20–27 | Inicio de API, catálogo, salud, registro y autenticación |
| 28–33 | Pedidos, historial, ubicación, detalle, sincronización y rechazo de consultas |
| 34–44 | Preparación del administrador, salud, pedidos e indicadores |
| 45–48 | Actualización de estados, persistencia, historial y rechazo de modificaciones |
| 49–52 | Gestor y autorización por establecimiento |
| 54 | Compatibilidad de los modos de configuración |
| 57 | Renovación de sesión del cliente |
| 60–61 | Pedido con precio actualizado, sincronización y persistencia |
| 64–65 | Rechazo de producto no disponible y sincronización |
| 66–68 | Comprobación de idempotencia |
| 69 | Restauración del precio y disponibilidad originales |

## 8. Límites y trabajo posterior

La prueba de compatibilidad de modos verifica `/health`, no una sesión real en la base PostgreSQL original. La regresión cubre la suite existente, no todos los escenarios distribuidos. No se verificaron en esta actividad la publicación de foros, las modificaciones de catálogo propagadas después de su creación, la revocación concurrente de permisos, ni la actualización de estados por un gestor de establecimiento. La sincronización es bajo demanda y utiliza transacciones separadas entre nodos, no una transacción distribuida atómica. La consulta global requiere disponibilidad de los fragmentos; no se implementó failover automático en FastAPI. MongoDB y la integración Flutter de extremo a extremo quedan fuera de estas pruebas. No se repiten los laboratorios de INT-03.

## 9. Conclusión

Se comprobó el flujo central de INT-04: FastAPI crea, consulta y actualiza pedidos en PostgreSQL fragmentado por campus, conserva referencias e historial, aplica autorización por perfil y reconstruye la consulta global con importes conciliados. El cierre del issue debe reflejar este alcance comprobado y sus límites, sin atribuir resultados a pruebas no realizadas.

## Pruebas complementarias y validación posterior a la integración de main

Fecha: 04/12/2026.

| Comprobación | Resultado |
|---|---|
| Regresión posterior al merge | 709 pruebas aprobadas, 0 fallidas y 5 advertencias |
| Análisis estático Ruff | All checks passed! |
| Sincronización automática de precio | N0 y N1 actualizaron el precio de $35.50 a $39.50 |
| Pedido con precio actualizado | 7900 centavos, persistidos en N1 como $79.00 |
| Sincronización de disponibilidad | Producto desactivado en N0 y sincronizado automáticamente en N1 |
| Rechazo de producto no disponible | HTTP 409 |
| Idempotencia de sincronización | Tres solicitudes rechazadas sin incrementar los registros |
| Aislamiento de fragmentos | N2 y N3 permanecieron sin modificaciones |
| Restauración de datos | Precio de $35.50 y disponibilidad activa restaurados en N0 y N1 |

### Evidencias

Se dispone de 60 capturas PNG en `docs/integracion/evidencias/int04/`, excluyendo las capturas con información potencialmente sensible.

### Limitaciones pendientes

- No se comprobó la recuperación del backend ante la caída de un nodo.
- No se implementaron reintentos automáticos ni conciliación integral de fallos parciales.
- No se ejecutaron pruebas específicas de enrutamiento inválido.
- No se incorporaron nuevas pruebas unitarias específicas de los repositorios distribuidos.
- La sincronización se realiza bajo demanda hacia el fragmento correspondiente; no constituye una propagación inmediata global.

## 11. Trazabilidad

### 11.1 Identificación de la actividad

| Elemento | Referencia |
|---|---|
| Código interno | INT-04 |
| Issue | #215 |
| Pull Request | #223 |
| Rama | `feature/int04-integracion-postgresql-distribuido` |
| Responsable | @carii-tr |
| Revisores solicitados | @valerroska, @vabersal05 |
| Decisión técnica | DEC-059 |
| Antecedente | INT-03, Issue #204, PR #212 y DEC-058 |
| Requisitos relacionados | DAT-13, DAT-24, DAT-25, DAT-31 y DAT-32 |
| Estado | Pendiente de integración en main |

### 11.2 Historial de commits principales

| Commit | Descripción |
|---|---|
| `856c948` | Implementación de FastAPI con PostgreSQL distribuido |
| `9dfd55b` | Incorporación de cambios recientes de main |
| `0bb5e6e` | Corrección de observaciones de Ruff |
| `5b6d1d1` | Consolidación de pruebas complementarias y evidencias |

### 11.3 Documentación relacionada

- `backend/.env.example`.
- `backend/scripts/verificar_conexiones_int04.py`.
- `database/integracion_int04/postgresql/README.md`.
- `docs/bitacora_ia.md`.
- `docs/registro_decisiones.md` — DEC-059.
- `docs/integracion/evidencias/int04/` — 60 evidencias PNG.

### 11.4 Referencias en GitHub

- [Issue #215](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/issues/215).
- [Pull Request #223](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/223).
- [Rama de implementación](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/tree/feature/int04-integracion-postgresql-distribuido).

### 11.5 Cierre

La implementación y las pruebas documentadas respaldan el funcionamiento de FastAPI con PostgreSQL distribuido dentro del alcance evaluado.

Las limitaciones y comprobaciones pendientes se mantienen explícitamente documentadas.

El commit definitivo de integración se registrará después del merge del PR #223.
