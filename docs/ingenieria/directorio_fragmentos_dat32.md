# DAT-32 — Directorio de fragmentos y consultas dirigidas PostgreSQL

**Materia:** Ingeniería de Datos I. **Entrega:** Segunda. **Ejecución local:** 29/11/2026. **Issue:** #113. **Antecedente:** Issue #44, PR #49, DEC-016. **Rama:** `feature/dat32-directorio-fragmentos`.

## Objetivo y alcance
Complementar la fragmentación horizontal operativa de pedidos y la fragmentación derivada de detalles ya implementadas en el Issue #44. Materializar el directorio en N0 y usar sus metadatos para dirigir consultas a los nodos. No sustituir los archivos ni los datos anteriores. Se reutiliza el laboratorio Docker PostgreSQL de DAT-11, actualmente asociado a DAT-32.

## Infraestructura y directorio
Los cuatro contenedores estaban saludables antes de la prueba. N0 tenía siete tablas de referencia y tres campus. Se creó `public.directorio_fragmentos` exclusivamente en `cafeterias_n0`. La tabla contiene diez campos: nombre_fragmento, tabla_logica, tipo_fragmentacion, id_campus, nodo, contenedor, base_datos, esquema, puerto_local y criterio_fragmentacion. La clave primaria identifica el fragmento; UNIQUE(tabla_logica,id_campus) evita duplicados lógicos; la FK referencia campus y los CHECK restringen tipos, nodos, puertos y coherencia entre tabla y tipo de fragmentación. No almacena contraseñas. Los nombres de fragmentos son lógicos; las tablas físicas conservan sus nombres.

| Campus | Fragmentos | Nodo | Contenedor | Base | Puerto local |
|---|---|---|---|---|---:|
| 1 Central | PEDIDO_1, DETALLE_PEDIDO_1 | N1 | cafeterias-dat11-n1 | cafeterias_n1 | 5434 |
| 2 Posta Zootécnica | PEDIDO_2, DETALLE_PEDIDO_2 | N2 | cafeterias-dat11-n2 | cafeterias_n2 | 5435 |
| 3 Sur | PEDIDO_3, DETALLE_PEDIDO_3 | N3 | cafeterias-dat11-n3 | cafeterias_n3 | 5436 |

N0 usa el puerto local 5433. El directorio pasó de cero a seis registros; se observaron dos fragmentos por campus y tres por tabla en tres nodos distintos. El criterio de pedidos es id_campus; el de detalles es el campus del pedido asociado.

## Consultas dirigidas
PowerShell recibe un campus entero, consulta el directorio de N0 y utiliza el contenedor y base devueltos para ejecutar las consultas mediante Docker y psql. Valida formato de metadatos y que ambos fragmentos apunten al mismo nodo, contenedor y base. El esquema y las tablas de consulta están restringidos a public, pedido y detalle_pedido. El puerto es informativo: docker exec conecta dentro del contenedor. Los pedidos y detalles se consultan en transacciones READ ONLY; los detalles se filtran mediante JOIN con pedido. N0 no ejecuta directamente SQL remoto.

## Reproducción
Desde la raíz del repositorio, con los cuatro contenedores existentes saludables, ejecutar solamente si el directorio aún no se ha instalado:

```powershell
Get-Content database/postgresql/fragmentacion/sql/06_directorio_fragmentos.sql -Raw | docker exec -i cafeterias-dat11-n0 psql -X -U dat11 -d cafeterias_n0 -v ON_ERROR_STOP=1
Get-Content database/postgresql/fragmentacion/sql/07_registrar_fragmentos.sql -Raw | docker exec -i cafeterias-dat11-n0 psql -X -U dat11 -d cafeterias_n0 -v ON_ERROR_STOP=1
```
La carga inicial no es idempotente; no repetirla sobre los seis registros existentes. Para verificar, sin modificar datos:

```powershell
Get-Content database/postgresql/fragmentacion/pruebas/03_verificar_directorio.sql -Raw | docker exec -i cafeterias-dat11-n0 psql -X -U dat11 -d cafeterias_n0 -v ON_ERROR_STOP=1
foreach ($n in 1..3) {
    powershell -ExecutionPolicy Bypass -File database/postgresql/fragmentacion/pruebas/04_consultas_dirigidas.ps1 -Campus $n
}
powershell -ExecutionPolicy Bypass -File database/postgresql/fragmentacion/pruebas/04_consultas_dirigidas.ps1 -Campus 99
$LASTEXITCODE
powershell -ExecutionPolicy Bypass -File database/postgresql/fragmentacion/pruebas/02_verificar_reconstruccion.ps1
```
El código 2 del campus 99 es intencional. No reinstalar el laboratorio ni eliminar volúmenes.

## Resultados observados
| Prueba | Resultado | Evidencias |
|---|---|---|
| P01 | Cuatro nodos saludables; tres pedidos y tres detalles iniciales | 01–04 |
| P02 | DDL ejecutado; estructura y restricciones; cero filas iniciales | 05–07 |
| P03 | INSERT 0 6; dos fragmentos por campus y tres por tabla | 08–10 |
| P04 | Un pedido PENDIENTE de 90.00 por campus, desde la base correspondiente | 11–13 |
| P05 | Un detalle de dos unidades a 45.00, subtotal 90.00, en cada nodo | 11–13 |
| P06 | Campus 99 sin fragmentos, no se consultaron nodos de campus, código 2 | 14 |
| P07 | Tres pedidos y tres detalles conservados según verificaciones; directorio exclusivo de N0 | 15–17 |

La reconstrucción existente devolvió completitud, disyunción y ubicación correcta True, tres pedidos y total 270.00. Cada nodo registró cero pedidos fuera del fragmento y cero detalles huérfanos. Se conservaron los identificadores conocidos de los tres pedidos. El directorio existe en N0 (t) y no en N1–N3 (f).

## Evidencias y limitaciones
17 capturas originales en `evidencias_ingenieria/issue_113/`. Se complementan las 13 del Issue #44 (30 en conjunto). No hay captura independiente de la consulta completa del directorio: las consultas dirigidas muestran las seis entradas. La captura de rama no muestra el resultado de git status. El archivo 03_verificar_directorio.sql consolida consultas realizadas manualmente; no se ejecutó como archivo independiente durante estas pruebas. Los archivos 06, 07 y 04 se crearon y ejecutaron localmente por la responsable y deben conservarse sin sustitución. La conservación se verificó mediante identificadores, conteos, importes e integridad referencial, no mediante hashes completos. Las consultas no demuestran actualización automática de metadatos, tolerancia a fallos, coordinación distribuida completa, integración FastAPI ni despliegue en servidores físicos independientes. Las comprobaciones del directorio no equivalen a un mecanismo de autenticación ni a una garantía contra metadatos alterados. El laboratorio utiliza cuentas locales existentes.

## Conclusión
Las siete pruebas esenciales del complemento fueron satisfactorias en el alcance documentado. El Issue #44 aporta DDL, fragmentación física y reconstrucción; el Issue #113 aporta el directorio central y consultas dirigidas mediante sus metadatos, completando el alcance técnico identificado de DAT-32.
