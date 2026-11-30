# DAT-30 — Carga de datos sintéticos de volumen significativo

**Materia:** Ingeniería de Datos I. **Entrega:** segunda (18/11/2026). **Ejecución local:** 29/11/2026. **Issue:** #110. **Rama:** `feature/dat30-carga-datos-sinteticos`.

## Objetivo y diseño
Reutilizar PY-36 (Issue #6, PR #13) para generar 100 000 eventos de consulta, distribuirlos en instancias PostgreSQL independientes DAT-11 y comprobar replicación física asíncrona en el laboratorio DAT-17. MongoDB 8.0.38 se reutilizó como instancia analítica standalone. Se crearon estructuras independientes dat30_lab y cafeterias_dat30_lab. No son pedidos reales ni identificadores del catálogo de producción. La adaptación local conserva el código versionado de Python sin modificarlo; redistribuye campus, establecimiento y producto de forma determinista. El mapeo de laboratorio es 1 Central, 2 Posta Zootécnica, 3 Sur.

## Generación y fragmentación
Python 3.13.15, semilla 2026, ocho campos. CSV original: 100000 eventos, 50000 por campus demo, 0.755 s, 6150735 bytes. SHA-256 original: `F13EEBAF42B40A407FF087DC98623BA1907ECDD8213CF6794D845A308167F940`. CSV adaptado: 100000 identificadores únicos, cero duplicados, 33334/33333/33333 eventos, 6150735 bytes y 1.085 s (captura 07). Hash adaptado: consultar evidencias 07 y 09. Fragmentos: 2050250, 2051101 y 2049586 bytes (incluyen encabezados). Se cargó el conjunto completo en N0 como referencia; N1–N3 recibieron únicamente su fragmento. La clave primaria impide duplicados por nodo y CHECK restringe el campus.

## Carga y métricas observadas
| Laboratorio / nodo | Registros | Segundos | Registros/s | Tabla | Índices | Total |
|---|---:|---:|---:|---|---|---|
| DAT-11 N0 | 100000 | 0.403 | 247930.65 | 8896 kB | 2208 kB | 11 MB |
| DAT-11 N1 | 33334 | 0.290 | 114798.00 | 2856 kB | 744 kB | 3632 kB |
| DAT-11 N2 | 33333 | 0.261 | 127636.89 | 2856 kB | 744 kB | 3632 kB |
| DAT-11 N3 | 33333 | 0.322 | 103557.26 | 2856 kB | 744 kB | 3632 kB |
| DAT-17 N1 | 100000 | 0.421 | 237482.08 | 8896 kB | 2208 kB | 11 MB |
| DAT-17 N1-R | 100000 | No medido | No medido | 8560 kB | 2208 kB | 11 MB |
| MongoDB | 100000 | 1.629 | 61387.35 (calculado) | 4136960 bytes | 2678784 bytes | 6815744 bytes |

PostgreSQL COPY con cronómetro PowerShell incluye invocación Docker. MongoDB mongoimport con date dentro del contenedor. No es un benchmark comparativo controlado. Tamaños PostgreSQL tal como fueron mostrados por pg_size_pretty.

## Distribución e integridad PostgreSQL
N0 contiene 33334/33333/33333 por campus; N1, N2 y N3 contienen exclusivamente su campus. Todos los conteos son únicos dentro de cada nodo. Los MD5 calculados sobre JSON ordenado por id_evento y zona UTC coinciden para cada campus entre N0 y su fragmento (evidencia 21). El intento de insertar evento de campus 2 en N1 fue rechazado por chk_campus_fragmento (22). La suma de fragmentos es 100000, no 200000 eventos nuevos.

## Replicación
DAT-17: primario N1 y réplica N1-R saludables, recovery false/true y read_only off/on. Streaming async. WAL inicial 0/3065008. Se creó tabla y se cargó el CSV únicamente en primario; la tabla vacía se observó en réplica antes de la carga. Ambos nodos terminaron con 100000 eventos, 0 duplicados y distribución idéntica. SHA-256 del contenido ordenado y normalizado a UTC coincide (31). WAL final 0/3D44A38, diferencia observado 0 bytes en ambos nodos (32). No se midió tiempo exacto de convergencia. El laboratorio de fragmentación y el de replicación son independientes.

## MongoDB
Colección eventos_sinteticos, tres índices (_id_, id_evento_1 único, id_campus_1). Instancia standalone según salida db.hello compartida en conversación; no se encontró captura específica de esa consulta. Importación tipada de 100000 documentos, cero fallidos, salida 0, 1629 ms. Distribución 33334/33333/33333, sin duplicados, mínimo 1, máximo 100000. Todos los documentos tienen tipos long/date/int/int/int/string/int/string. validate full: valid true, 0 inválidos, 0 no conformes, sin errores ni advertencias, tres índices válidos con 100000 entradas cada uno. Tamaño lógico 19197332 bytes, promedio 191 bytes, almacenamiento e índices según tabla. No se realizó comparación exhaustiva de contenido MongoDB contra CSV.

## Incidencias
- Comando docker start duplicado: nombres inexistentes; los cuatro nodos quedaron healthy.
- MongoDB: time no disponible (dos intentos), comillas alteradas por PowerShell, opción skipRows no admitida. Se solucionó ejecutando dentro de sh, cronometrando con date y creando un CSV auxiliar sin encabezado con tail. Los intentos fallidos no integran las métricas de carga.
- El intento db.hello en sh se corrigió entrando a mongosh (salida compartida, sin captura específica).

## Pruebas esenciales
| ID | Resultado | Evidencias |
|---|---|---|
| P01 | Diagnóstico y generación satisfactorios | 01–06 |
| P02 | Dataset adaptado validado | 07–09, 15 |
| P03 | Carga PostgreSQL satisfactoria | 10–18 |
| P04 | Distribución e integridad de fragmentos | 19–22 |
| P05 | Replicación comprobada | 23–33 |
| P06 | Carga MongoDB satisfactoria | 34–46 |
| P07 | Integridad dentro del alcance probado | 18–22, 29–32, 46–48, 50 |
| P08 | Métricas y logs de ejecución | 04, 07, 17, 20, 28, 32–33, 41, 49 |

## Evidencias y limitaciones
50 capturas originales en `evidencias_ingenieria/issue_110/`; índice con correspondencia de nombres. Los errores MongoDB se ordenaron por ejecución y no por fecha de captura. El ZIP original contiene imágenes, no los archivos de log ni CSV; las métricas se transcribieron de capturas y salidas compartidas. Conservar los logs locales; el resumen de métricas no sustituye logs originales. Los scripts consolidados reproducen los comandos manuales, no se ejecutaron independientemente. No se modificó el generador versionado de Python. No se acredita una coordinación personal adicional con Bernal, sino reutilización de PY-36. No se acredita replicación MongoDB, una arquitectura integrada con réplica por campus, rendimiento de producción, integración FastAPI ni revisión independiente. No se afirma coincidencia byte a byte de MongoDB con el CSV.

## Conclusión
Se verificó la carga de 100000 eventos sintéticos, su distribución por campus y nodo PostgreSQL, coincidencia de contenido de fragmentos, replicación física asíncrona y carga e integridad interna en MongoDB. Los ocho grupos de pruebas esenciales se consideran satisfactorios dentro del alcance documentado.
