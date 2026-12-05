# INT-06 — Carga integral de datos sintéticos para demostración final

## 1. Información general

- Proyecto: Cafeterías Universitarias UAA.
- Issue: #226.
- Responsable: @carii-tr.
- Rama: `feature/int06-carga-datos-demostracion`.
- Materia principal: Ingeniería de Datos I.
- Materias relacionadas: Programación en Python, Programación de Dispositivos Móviles y Seguridad en Sistemas de Cómputo.
- Periodo de implementación: 04/12/2026 al 05/12/2026.

## 2. Objetivo

Preparar un conjunto de datos sintéticos representativo para la demostración final del proyecto, utilizando la infraestructura distribuida de PostgreSQL integrada mediante INT-04.

La carga permite demostrar la navegación del catálogo universitario, autenticación, perfiles, pedidos, historial, administración de establecimientos, indicadores y publicaciones en foros.

Los datos son exclusivamente de demostración y no corresponden a información comercial, personal, alimentaria o financiera real.

## 3. Infraestructura requerida

| Nodo | Contenedor | Base de datos | Puerto local |
|---|---|---|---|
| N0 | cafeterias-dat11-n0 | cafeterias_int_n0 | 5433 |
| N1 | cafeterias-dat11-n1 | cafeterias_int_n1 | 5434 |
| N2 | cafeterias-dat11-n2 | cafeterias_int_n2 | 5435 |
| N3 | cafeterias-dat11-n3 | cafeterias_int_n3 | 5436 |
| N1-R | cafeterias-dat12-n1r | cafeterias_int_n1 | Interno |

### Distribución lógica

- N0: referencias centrales, autenticación, autorización y publicaciones.
- N1: fragmento transaccional de Campus Central.
- N2: fragmento transaccional de Posta Zootécnica.
- N3: fragmento transaccional de Campus Sur.
- N1-R: réplica física de N1.

La réplica no recibe cargas de escritura directamente.

## 4. Requisitos previos

- Infraestructura PostgreSQL distribuida de INT-04 configurada.
- Docker Desktop en ejecución.
- Contenedores disponibles.
- Esquema relacional previamente instalado.
- Python 3.11 o superior.
- Entorno virtual `.venv` disponible.
- Dependencias del backend instaladas.
- Configuración privada `backend/.env.int04`.
- Permisos correspondientes para ejecutar las cargas.
- Disponibilidad de los registros experimentales utilizados como base de INT-06.

Los scripts están diseñados para el entorno previamente preparado del proyecto. No constituyen un instalador de PostgreSQL desde cero.

Antes de ejecutar cualquier carga, deben generarse respaldos de las bases de datos involucradas.

No ejecutar las cargas sobre bases de datos de producción.

## 5. Archivos de implementación

| Archivo | Función |
|---|---|
| `01_catalogo.sql` | Carga de cafeterías, establecimientos, categorías, productos y menús. |
| `02_cargar_usuarios.py` | Generación de clientes, gestores, roles y asignaciones. |
| `03_cargar_pedidos.py` | Generación distribuida de pedidos, detalles, historiales, pagos y cargos. |
| `04_cargar_foros.py` | Generación de preguntas y respuestas en N0. |
| `05_verificar_integracion.py` | Verificación de integridad, referencias, conciliación y replicación. |
| `06_sincronizar_referencias.py` | Sincronización de referencias experimentales entre N0 y los fragmentos. |
| `07_mejorar_catalogo.py` | Enriquecimiento de descripciones, ingredientes y alérgenos simulados. |

## 6. Orden recomendado de ejecución

Ejecutar los comandos desde la raíz del repositorio.

### 6.1. Carga inicial del catálogo

```powershell
$ErrorActionPreference = "Stop"

foreach ($n in 0..3) {

    $contenedor = "cafeterias-dat11-n$n"
    $base = "cafeterias_int_n$n"

    docker cp `
        database/integracion_int06/01_catalogo.sql `
        "${contenedor}:/tmp/01_catalogo.sql"

    if ($LASTEXITCODE -ne 0) {
        throw "Error copiando SQL a N$n"
    }

    docker exec $contenedor psql `
        -X `
        -U dat11 `
        -d $base `
        -v ON_ERROR_STOP=1 `
        -f /tmp/01_catalogo.sql

    if ($LASTEXITCODE -ne 0) {
        throw "Error cargando catalogo N$n"
    }
}
```

### 6.2. Carga de usuarios y roles

```powershell
& ".\.venv\Scripts\python.exe" `
    ".\database\integracion_int06\02_cargar_usuarios.py"
```

Confirmar la operación mediante `CARGAR`.

Introducir las contraseñas de demostración cuando sean solicitadas.

No almacenar contraseñas ni hashes de autenticación en archivos versionados.

### 6.3. Sincronización de referencias

```powershell
& ".\.venv\Scripts\python.exe" `
    ".\database\integracion_int06\06_sincronizar_referencias.py"
```

Este script permite resolver las discrepancias detectadas en las asignaciones de roles y las fechas de registro de cuentas experimentales.

Se recomienda ejecutarlo después de la carga de usuarios y antes de continuar con la generación de transacciones.

### 6.4. Carga de pedidos

```powershell
& ".\.venv\Scripts\python.exe" `
    ".\database\integracion_int06\03_cargar_pedidos.py"
```

Confirmar mediante `CARGAR`.

La generación de pedidos utiliza fechas e identificadores asociados al conjunto de demostración. Los resultados de una reconstrucción pueden requerir revisar los valores de referencia del verificador.

### 6.5. Carga de publicaciones

```powershell
& ".\.venv\Scripts\python.exe" `
    ".\database\integracion_int06\04_cargar_foros.py"
```

Confirmar mediante `CARGAR`.

Las publicaciones se almacenan exclusivamente en N0.

### 6.6. Verificación integral

```powershell
& ".\.venv\Scripts\python.exe" `
    ".\database\integracion_int06\05_verificar_integracion.py"
```

El verificador realiza operaciones de lectura y comprueba los valores de referencia de la carga ejecutada durante INT-06.

El resultado satisfactorio obtenido fue:

```text
RESULTADO: P5 VERIFICACION DE LECTURA COMPLETADA SIN ERRORES
```

### 6.7. Enriquecimiento del catálogo

```powershell
& ".\.venv\Scripts\python.exe" `
    ".\database\integracion_int06\07_mejorar_catalogo.py"
```

Confirmar mediante `MEJORAR`.

El script actualiza exclusivamente las descripciones, ingredientes y alérgenos simulados de los productos identificados.

También verifica la conservación de campos protegidos y registros transaccionales, así como la actualización de la réplica física.

## 7. Resultados de la carga

### 7.1. Catálogo

| Elemento | Cantidad |
|---|---:|
| Campus | 3 |
| Cafeterías | 8 |
| Establecimientos | 34 |
| Categorías | 22 |
| Productos | 602 |
| Opciones de menú | 706 |

### 7.2. Distribución por campus

| Campus | Cafeterías | Establecimientos | Menús |
|---|---:|---:|---:|
| Campus Central | 6 | 26 | 538 |
| Posta Zootécnica | 1 | 4 | 84 |
| Campus Sur | 1 | 4 | 84 |
| Total | 8 | 34 | 706 |

### 7.3. Usuarios y administración

| Elemento | Cantidad |
|---|---:|
| Usuarios totales | 299 |
| Clientes sintéticos generados | 260 |
| Gestores de establecimientos | 34 |
| Administrador general | 1 |
| Asignaciones de roles | 331 |
| Asignaciones a establecimientos | 34 |

Los usuarios totales incluyen cuentas experimentales previas.

Los roles pueden coexistir en una misma cuenta, por lo que sus cantidades no representan necesariamente usuarios distintos.

### 7.4. Transacciones sintéticas

| Registro | N1 | N2 | N3 | Total |
|---|---:|---:|---:|---:|
| Pedidos | 2300 | 350 | 350 | 3000 |
| Detalles | 5784 | 879 | 890 | 7553 |
| Historial | 10709 | 1625 | 1605 | 13939 |
| Pagos | 2300 | 350 | 350 | 3000 |
| Cargos pendientes | 99 | 10 | 11 | 120 |

Importe acumulado de pedidos sintéticos: $498,059.50 MXN.

Este importe corresponde a datos simulados y no representa ingresos reales.

### 7.5. Estados de los pedidos

| Estado | Cantidad |
|---|---:|
| ENTREGADO | 2400 |
| CANCELADO | 300 |
| NO_RECOGIDO | 120 |
| PENDIENTE | 60 |
| ACEPTADO | 30 |
| EN_PREPARACION | 45 |
| LISTO_PARA_RECOGER | 45 |
| Total | 3000 |

### 7.6. Foros

| Ámbito | Foros | Preguntas | Respuestas |
|---|---:|---:|---:|
| Establecimientos | 34 | 170 | 290 |
| General | 1 | 30 | 60 |
| Total | 35 | 200 | 350 |

## 8. Integración con FastAPI

Desde la raíz del repositorio:

```powershell
$env:PYTHONPATH = (Resolve-Path "backend/src").Path

& ".\.venv\Scripts\python.exe" -m uvicorn `
    cafeterias_api.main:app `
    --env-file "backend/.env.int04" `
    --host 127.0.0.1 `
    --port 8000
```

La configuración privada debe existir previamente y no debe incorporarse al repositorio.

### Comprobación de disponibilidad

```powershell
Invoke-RestMethod "http://127.0.0.1:8000/health"

Invoke-RestMethod "http://127.0.0.1:8000/ready"
```

El modo comprobado durante INT-06 fue `postgresql_distribuido`.

### Pruebas de imágenes

```powershell
& ".\.venv\Scripts\python.exe" -m pytest `
    backend/tests/test_imagenes_base_int06.py `
    backend/tests/test_api_imagenes.py -q
```

Resultado observado: 17 pruebas satisfactorias y una advertencia de depreciación.

Las cinco imágenes PNG de demostración están ubicadas en:

```text
backend/src/cafeterias_api/static/productos_base/
```

## 9. Integración con Flutter

Con FastAPI y PostgreSQL disponibles:

```powershell
cd app_flutter

flutter pub get

flutter run -d chrome --web-port=8081 --dart-define=URL_API=http://127.0.0.1:8000
```

Se comprobó la navegación del catálogo, visualización de productos, autenticación, pedidos históricos, foros, paneles administrativos e indicadores.

Adicionalmente, se registró un pedido desde Flutter por $22.00 MXN correspondiente a Agua mineral 600 ml, del establecimiento Jugos Naturales Sol.

Se comprobó su persistencia en:

- `pedido`
- `detalle_pedido`
- `historial_pedido`

También se verificó la presencia de los registros correspondientes en N1-R.

Este pedido es adicional al conjunto de 3000 pedidos sintéticos generados mediante el script.

## 10. Respaldos

Durante INT-06 se generaron respaldos iniciales y finales de los cuatro nodos principales mediante `pg_dump` en formato personalizado.

Los respaldos finales fueron generados el 05/12/2026.

| Archivo | Tamaño en bytes |
|---|---:|
| int06_final_n0.dump | 237304 |
| int06_final_n1.dump | 1019538 |
| int06_final_n2.dump | 279870 |
| int06_final_n3.dump | 279438 |

Se verificó la lectura del índice mediante `pg_restore -l` y se generaron hashes SHA-256.

Los archivos de respaldo permanecen fuera del repositorio por contener información interna y datos de autenticación.

La restauración completa, los respaldos de roles globales y la automatización de recuperación se mantienen como actividades posteriores.

## 11. Precauciones y limitaciones

- No ejecutar `docker compose down -v`.
- No eliminar volúmenes ni contenedores con información persistente.
- No publicar contraseñas, tokens, archivos `.env` ni respaldos de bases de datos.
- No ejecutar las cargas sobre el entorno final ya poblado sin revisar su estado.
- La idempotencia fue comprobada para pedidos, publicaciones y sincronización de referencias.
- La idempotencia completa del catálogo y usuarios no fue comprobada.
- Los escenarios adicionales de liquidación y anulación de cargos no fueron ejecutados.
- Las recetas, ingredientes y alérgenos son ficticios y no están verificados para consumo real.
- No se incorporaron valores nutrimentales cuantitativos.
- Se detectó una incidencia visual en Flutter relacionada con la imagen en el detalle de producto.
- La navegación interior de Posta Zootécnica y Campus Sur no cuenta con evidencia visual específica; sus catálogos fueron comprobados mediante FastAPI.
- La integración completa de Seguridad y la automatización del arranque de las cuatro materias quedan fuera del alcance de INT-06.

## 12. Documentación y evidencias

- [Documento técnico de INT-06](../../docs/integracion/carga_datos_demostracion_int06.md)
- [Índice de evidencias](../../docs/integracion/evidencias/int06/INDICE_EVIDENCIAS.md)
- [Bitácora de IA](../../docs/bitacora_ia.md)
- [Registro de decisiones](../../docs/registro_decisiones.md)

Se organizaron 109 evidencias PNG correspondientes a las etapas P0–P9, sin duplicados exactos según SHA-256.

## 13. Consideraciones finales

INT-06 proporciona un conjunto de datos sintéticos integrado con la infraestructura distribuida, FastAPI y Flutter para la demostración final del proyecto.

La automatización del arranque, detención, recuperación y comprobación conjunta de las cuatro materias se abordará mediante una integración independiente.