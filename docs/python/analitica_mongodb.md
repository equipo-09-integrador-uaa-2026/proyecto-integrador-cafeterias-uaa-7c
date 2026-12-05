# PY-20/PY-27–30 — Analítica con MongoDB, pandas y Matplotlib

**Proyecto:** Cafeterías UAA  
**Responsable:** Valeria Bernal Salcedo  
**Issue:** #67  
**PR integrado:** #70 (`feature/python-analitica-mongodb-matplotlib`, fusión `db58f978`)  
**Estado al corte:** implementación local con **datos sintéticos**, no integración automática de eventos reales.

## 1. Objetivo

Agregar una base documental para eventos de consulta y un procesamiento reproducible de análisis, sin sustituir PostgreSQL como almacén principal del catálogo, usuarios y pedidos. La solución usa PyMongo, pandas, Matplotlib y servicios/repositores Python desacoplados.

## 2. Componentes implementados

| Ubicación | Propósito |
|---|---|
| `backend/mongodb/compose.yaml` | MongoDB en Docker, puerto local `127.0.0.1:27018` y volumen persistente. |
| `backend/mongodb/.env.example` | Plantilla de variables; las contraseñas reales permanecen fuera de Git. |
| `backend/src/cafeterias_api/repositories/mongodb.py` | Conexión, índices, validación, escritura idempotente y agregaciones. |
| `backend/src/cafeterias_api/etl/analitica_mongodb.py` | Lectura y transformación de eventos CSV por lotes con pandas. |
| `backend/src/cafeterias_api/etl/graficas_mongodb.py` | Producción de tres gráficas Matplotlib. |
| `backend/scripts/probar_conexion_mongodb.py` | Comprobación de conexión e índices. |
| `backend/scripts/ejecutar_analitica_mongodb.py` | Generación, importación, agregación y gráficas. |
| `backend/scripts/verificar_indicadores_mongodb.py` | Comparación de indicadores MongoDB contra pandas. |
| `backend/tests/test_analitica_mongodb.py` y `test_mongodb_repositorio.py` | Pruebas automatizadas de procesamiento y repositorio. |

Las operaciones de lote validan el documento antes de escribir y utilizan un índice único de eventos y `upsert`, para evitar duplicados en importaciones repetidas. Las agregaciones se hacen por tipo de evento, campus y duración.

## 3. Reproducción local del prototipo

1. Dentro de `backend/mongodb`, copiar la plantilla `.env.example` a `.env`, colocar contraseñas locales de desarrollo y **no subir el archivo**.
2. Desde `backend/mongodb`, ejecutar `docker compose up -d` y comprobar el estado de MongoDB.
3. Desde `backend` con el entorno virtual instalado, verificar la conexión:

   ```powershell
   python scripts/probar_conexion_mongodb.py
   ```

4. Ejecutar la analítica de referencia (genera archivos en `backend/generated/analitica_mongodb/`):

   ```powershell
   python scripts/ejecutar_analitica_mongodb.py --cantidad 100000 --semilla 2026
   python scripts/verificar_indicadores_mongodb.py
   ```

   **Nota:** el ejecutor exige que la colección contenga exactamente el conjunto generado; si el entorno tiene registros ajenos o de otra ejecución puede rechazar generar las gráficas. Utilizar una base de prueba preparada, sin eliminar datos de otras integrantes.

## 4. Gráficas y resultados reportados

| Gráfica | Evidencia versionada |
|---|---|
| Total de consultas por tipo de evento | `docs/python/evidencias_python/mongodb_analitica/consultas_por_tipo.png` |
| Porcentaje de consultas exitosas/fallidas por campus | `docs/python/evidencias_python/mongodb_analitica/resultados_por_campus.png` |
| Duración promedio por tipo de evento | `docs/python/evidencias_python/mongodb_analitica/duracion_promedio_por_tipo.png` |

El PR #70 documenta una prueba inicial con 1000 eventos, una repetición sin duplicados y una ampliación hasta **100 000 eventos sintéticos**. En ese corte del proyecto se registraron 189 pruebas pytest y 95.90 % de cobertura. Tras los desarrollos posteriores, la última suite global reportada para Python fue de **310 pruebas y 93.83 %** de cobertura; ambas cifras corresponden a momentos distintos.

## 5. Compatibilidad con datos reales y limitaciones

El generador usa dos campus de demostración y tres tipos de evento. Las agregaciones y gráficas pueden representar más campus si los documentos los contienen. Para datos reales habrá que acordar el contrato de eventos, UUID compatibles con PostgreSQL, estados, fechas y control de identificadores.

**No está implementada la captura automática de eventos reales desde Flutter/FastAPI.** Las métricas no equivalen a estadísticas oficiales de cafeterías universitarias ni prueban una transacción distribuida entre PostgreSQL y MongoDB. Las credenciales de MongoDB y los archivos generados se mantienen fuera del repositorio. El puerto de laboratorio se limita a la interfaz local de desarrollo.

**Referencia:** Issue #67 y PR #70; cierre general en [`cierre_tercera_entrega.md`](cierre_tercera_entrega.md).

## Actualización de cierre Python — 05/12/2026

El 05/12/2026 se ejecutó `python scripts/verificar_indicadores_mongodb.py` sobre main `b134dc0`. Coincidieron con pandas las consultas por tipo, resultados por campus y duraciones promedio; **100 000 eventos verificados**, comprobación aprobada. Se trata del conjunto sintético histórico, no de telemetría capturada automáticamente. Véase [cierre final](cierre_final_python.md).
