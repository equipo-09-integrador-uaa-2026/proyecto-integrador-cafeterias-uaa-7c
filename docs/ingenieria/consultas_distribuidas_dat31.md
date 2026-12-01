# DAT-31 — Validación de consultas distribuidas PostgreSQL

**Materia:** Ingeniería de Datos I. **Entrega:** Final (04/12/2026). **Issue:** #128. **Rama:** `feature/dat31-consultas-distribuidas`. **Responsable:** @carii-tr. **Ejecución:** 01/12/2026.

## Objetivo y alcance

Documentar casos de prueba y resultados de lectura local/global, disponibilidad y conciliación de datos. Se reutilizaron los laboratorios PostgreSQL de fragmentación DAT-11/DAT-32 y resincronización DAT-18. DAT-17 aporta antecedentes históricos de partición de red. No se modificaron tablas ni datos operativos, no se crearon contenedores ni se eliminaron volúmenes.

## Infraestructura

| Nodo | Contenedor | Base | Puerto local |
|---|---|---|---:|
| N0 | cafeterias-dat11-n0 | cafeterias_n0 | 5433 |
| N1 | cafeterias-dat11-n1 | cafeterias_n1 | 5434 |
| N2 | cafeterias-dat11-n2 | cafeterias_n2 | 5435 |
| N3 | cafeterias-dat11-n3 | cafeterias_n3 | 5436 |

Cada nodo utiliza su volumen `cafeterias-uaa-dat11_dat11_n0` a `n3`, montado en `/var/lib/postgresql`. N0 contiene el directorio y una copia de referencia de los eventos DAT-30. N1 corresponde a Campus Central, N2 a Posta Zootécnica y N3 a Campus Sur. Las cuatro instancias son independientes (`pg_is_in_recovery() = false`). Las consultas se coordinan mediante PowerShell, Docker y psql, no mediante un coordinador SQL nativo.

DAT-18 es un laboratorio separado: `cafeterias-dat18-n1r` es primario y `cafeterias-dat18-n1` es réplica; base `dat18_lab`. DAT-17 permaneció detenido. MongoDB no se modificó.

## Casos de prueba y resultados

| ID | Precondición y procedimiento | Resultado esperado | Resultado observado | Evidencias |
|---|---|---|---|---|
| P01 | Inspeccionar Docker, montajes, conexiones y directorio N0 | Cuatro nodos disponibles, seis fragmentos | Satisfactorio | 01–06 |
| P02 | Ejecutar consultas dirigidas para campus 1, 2, 3 y 99 | Un pedido y detalle por campus; rechazo del 99 | Códigos 0, 0, 0, 2 | 07–10 |
| P03 | Ejecutar reconstrucción y consultas de integridad | Tres pedidos, tres detalles, total 270.00, sin huérfanos | Satisfactorio; reconstrucción código 0 | 11–13 |
| P04 | Comparar conteos y MD5 ordenados por id_evento en UTC | 100000 eventos y coincidencia por campus | Tres hashes coincidentes, cero duplicados por nodo | 14–16 |
| P05 | Detener N2 y consultar N1, N2, N3 y reconstrucción | N1/N3 disponibles, N2 y global fallan | Códigos 0, 1, 0 y 1 respectivamente | 17–21 |
| P06 | Iniciar N2, comprobar volumen, repetir consultas y conciliación | Recuperación y conservación | Satisfactorio; cuatro nodos saludables al final | 22–28 |
| P07 | Reutilizar experimento DAT-17 de partición de red | Documentar disponibilidad, desfase y convergencia | Satisfactorio histórico, no repetido | Issue #66 |
| P08 | Consultar DAT-18 y ejecutar verificador existente | Cuatro registros coincidentes y streaming | 20 aprobadas, 0 fallidas, código 0 | 29–31 |

## Lecturas locales y globales

El directorio `public.directorio_fragmentos` contiene seis registros: tres fragmentos horizontales de `pedido` y tres derivados de `detalle_pedido`. `04_consultas_dirigidas.ps1` localiza los fragmentos en N0 y consulta cada nodo mediante transacciones de solo lectura. El campus 99 no tiene fragmentos y devuelve 2 sin consultar nodos de campus.

Los tres pedidos tienen identificadores `60000000-0000-4000-8000-000000000001` a `000000000003` (mismo prefijo), estado PENDIENTE y total 90.00 cada uno. Cada detalle tiene dos unidades a 45.00. La reconstrucción existente confirmó completitud, disyunción y ubicación correcta. Las consultas complementarias mostraron cero detalles huérfanos y cero pedidos fuera de su fragmento en cada nodo. Se observaron tres detalles y seis unidades en conjunto.

## Conciliación DAT-30

| Campus | Eventos en N0 y fragmento | MD5 inicial y final |
|---|---:|---|
| 1 | 33334 | `4b985d81380a2a18f42e19286e8ae13d` |
| 2 | 33333 | `fcf2f366e74992f89032ffbf109ebde7` |
| 3 | 33333 | `6049839a2521759e03b7c1d898d06b90` |

N0 contiene 100000 identificadores únicos; cada fragmento contiene exclusivamente su campus y cero duplicados locales. Se comparó MD5 de JSON ordenado por `id_evento` con zona UTC. Los hashes y conteos coincidieron antes y después de detener y restablecer N2. La suma de fragmentos es 100000; N0 es una referencia, no un conjunto adicional de eventos independientes. La unicidad global se infiere de la coincidencia con la referencia, no de una unión explícita de identificadores de los tres nodos.

## Disponibilidad y recuperación

Se ejecutó `docker stop cafeterias-dat11-n2`. N2 terminó con Exited (0); N0, N1 y N3 permanecieron saludables. El directorio siguió localizando los fragmentos de N2, pero Docker rechazó la ejecución en el contenedor detenido. La consulta dirigida devolvió 1. N1 y N3 devolvieron sus pedidos y detalles con código 0. La reconstrucción global se detuvo en N2 con código 1, sin consultar N3 ni devolver un resultado parcial como completo. La disponibilidad de N3 se comprobó por separado.

Se ejecutó `docker start cafeterias-dat11-n2`; inicialmente apareció health: starting y posteriormente healthy. Conservó el volumen original. La consulta dirigida y reconstrucción global volvieron a finalizar con código 0; se observaron los mismos identificadores e importes, seis entradas del directorio y hashes DAT-30. No se midió tiempo de recuperación. No se demostró failover automático de fragmentos.

## Partición de red histórica (DAT-17)

Issue #66, DEC-019: durante la interrupción de comunicación, el primario conservó escrituras y pasó de dos a tres registros; la réplica conservó dos y rechazó escritura. La diferencia WAL observada pasó de 0 a 776 bytes y volvió a 0 tras reconectar; ambos nodos terminaron con tres registros. Se obtuvieron 15 verificaciones satisfactorias. No se repitió el experimento en DAT-31. La lectura local mediante Docker no acredita disponibilidad para todos los clientes.

## Conciliación de réplicas DAT-18

Ambos nodos estaban saludables. N1-R presentó recovery false y N1 true. Se observaron cuatro registros con identificadores, descripciones y fechas coincidentes. La consulta manual utilizó BEGIN READ ONLY, por lo que ambos mostraron transaction_read_only on dentro de esa transacción. El verificador existente confirmó fuera de ella que N1-R permite escritura y N1 es de solo lectura.

El script `03_verificar_resincronizacion.ps1` aprobó 20 verificaciones: salud, roles, modos, identidad de clúster, timeline 2, streaming asíncrono, igualdad de registros completos, ausencia del registro 5, atributos de usuarios, revocación de permisos y alcance de WAL de referencia. Código 0. No se realizó nueva promoción ni escritura de prueba.

## Reproducción, evidencias y limitaciones

Ver [README DAT-31](../../database/postgresql/consultas_distribuidas_dat31/README.md). Los archivos complementarios consolidan las consultas manuales y reutilizan scripts previos. Sus ejecuciones independientes se registran a continuación.

Las primeras 31 capturas nuevas se organizan en `evidencias_ingenieria/issue_128/` conforme a los rangos de la tabla de casos. P07 se respalda con `evidencias_ingenieria/issue_66/` y [documentación DAT-17](particion_red_dat17.md). Antecedentes adicionales: [DAT-32](directorio_fragmentos_dat32.md), [DAT-30](carga_datos_sinteticos_dat30.md), [DAT-33](promocion_resincronizacion_dat33.md). No hay captura independiente de creación de rama; existe salida de terminal compartida.

Los laboratorios se ejecutan en una sola computadora y son independientes. No se acredita réplica por campus, SQL distribuido nativo, instantánea global, consistencia fuerte permanente, resolución de conflictos entre primarios, integración distribuida con FastAPI/Flutter ni disponibilidad de producción. MD5 se usa para comparación experimental, no como garantía criptográfica contra alteraciones maliciosas. La conservación de pedidos y detalles se comprueba mediante los campos y conteos consultados, no hashes completos de esas tablas.

## Validaciones complementarias e incidencia INC-01

| Archivo | Resultado observado | Evidencias |
|---|---|---|
| `01_verificar_integridad.sql` | N1–N3: un pedido, un detalle, dos unidades, importe y subtotal 90.00; cero huérfanos y cero pedidos fuera del fragmento; sin error SQL | 32–33 |
| `02_verificar_conciliacion.ps1` | Primer intento: código 1; después de corregir INC-01: seis comprobaciones N0/campus y N1–N3 satisfactorias, 100000 eventos, código 0 | 34, 38 |
| `03_verificar_disponibilidad.ps1 -Escenario Normal` | Tres consultas dirigidas y reconstrucción global satisfactorias; código 0 | 34–37 |

### INC-01 — Falso negativo en conciliación PowerShell

El primer intento del script 02 validó los tres grupos de N0, pero informó una diferencia en N1 aun cuando la fila y el hash coincidían. La expresión original `$campuses = if ($n -eq 0) { @('1','2','3') } else { @([string]$n) }` podía producir un escalar al emitir un único campus. Se sustituyó por `$campuses = @(if ($n -eq 0) { '1'; '2'; '3' } else { [string]$n })`, conservando el resultado como arreglo. La segunda ejecución aprobó las seis comparaciones y devolvió 0. No se modificaron registros ni se recargó el dataset. No hay captura independiente de la edición; las salidas inicial y corregida respaldan el resultado. El escenario N2Detenido del script 03 no se ejecutó independientemente; la indisponibilidad está respaldada por P05 mediante los scripts originales.

### Evidencias adicionales

| Archivo | Contenido |
|---|---|
| `issue128_32_verificacion_integridad_1.png` | Integridad, primera parte |
| `issue128_33_verificacion_integridad_2.png` | Integridad, segunda parte |
| `issue128_34_fallo_conciliacion_inicio_disponibilidad.png` | INC-01 e inicio de escenario normal |
| `issue128_35_disponibilidad_normal_campus_2.png` | Escenario normal, campus 2 |
| `issue128_36_disponibilidad_normal_campus_3.png` | Escenario normal, campus 3 |
| `issue128_37_disponibilidad_normal_global.png` | Reconstrucción global normal |
| `issue128_38_conciliacion_corregida.png` | Conciliación satisfactoria tras corrección |

Total: 38 capturas nuevas; 31 de pruebas esenciales actuales y 7 de verificaciones complementarias. Las capturas de una misma ejecución no constituyen pruebas independientes. P07 conserva sus referencias históricas sin duplicar archivos.

## Conclusión

Ocho grupos de pruebas cubiertos: siete ejecutados actualmente y uno histórico. No se observaron incidencias inesperadas en las ocho pruebas esenciales; los errores durante la detención de N2 fueron esperados. En las verificaciones complementarias se detectó y corrigió INC-01. Se demuestra lectura local, reconstrucción global, disponibilidad parcial, recuperación y conciliación dentro del alcance experimental. El cierre de DAT-31 requiere versionar documentación, evidencias y trazabilidad.
