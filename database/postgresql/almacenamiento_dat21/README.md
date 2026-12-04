
# DAT-21 — Crecimiento de almacenamiento PostgreSQL

## Objetivo

Medir el tamaño y crecimiento de los fragmentos PostgreSQL y del laboratorio de replicación física mediante cargas sintéticas progresivas de hasta 100 000 eventos.

## Infraestructura

Se reutilizan los laboratorios existentes DAT-11 y DAT-17.

| Nodo | Contenedor | Base de datos | Usuario |
|---|---|---|---|
| N0 | cafeterias-dat11-n0 | cafeterias_n0 | dat11 |
| N1 | cafeterias-dat11-n1 | cafeterias_n1 | dat11 |
| N2 | cafeterias-dat11-n2 | cafeterias_n2 | dat11 |
| N3 | cafeterias-dat11-n3 | cafeterias_n3 | dat11 |
| Primario | cafeterias-dat17-n1 | dat17_lab | dat17 |
| Réplica | cafeterias-dat17-n1r | dat17_lab | dat17 |

El laboratorio de fragmentación y el laboratorio de replicación son independientes.

## Requisitos

- Docker y Docker Compose.
- PostgreSQL 18.
- PowerShell.
- Python 3.13.
- Matplotlib.
- Laboratorios DAT-11 y DAT-17 previamente configurados.

## Scripts

| Archivo | Función |
|---|---|
| `01_preparar_carga.sql` | Crear esquema y tabla experimental. |
| `02_generar_carga.sql` | Generar eventos deterministas por intervalo. |
| `03_medir_almacenamiento.sql` | Consultar métricas de almacenamiento. |
| `04_verificar_integridad.sql` | Validar registros, distribución y hashes. |
| `05_ejecutar_mediciones.ps1` | Registrar mediciones en CSV. |
| `06_ejecutar_carga.ps1` | Ejecutar cargas progresivas. |
| `07_ejecutar_serie.ps1` | Automatizar etapas M02–M05. |
| `08_analizar_crecimiento.py` | Consolidar resultados y generar gráficas. |
| `09_hash_intermotor.sql` | Generar hash canónico entre motores. |

## Procedimiento de reproducción

Ejecutar los comandos desde la raíz del repositorio.

### 1. Iniciar los contenedores existentes

```powershell
docker start cafeterias-dat11-n0 cafeterias-dat11-n1 cafeterias-dat11-n2 cafeterias-dat11-n3
docker start cafeterias-dat17-n1
docker start cafeterias-dat17-n1r
docker ps
```

### 2. Verificar la replicación

```powershell
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT pg_is_in_recovery();"

docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SELECT pg_is_in_recovery();"

docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT state, sync_state, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS retraso_bytes FROM pg_stat_replication;"
```

### 3. Preparar las estructuras experimentales

Ejecutar únicamente si el esquema `dat21_lab` no existe.

```powershell
foreach ($n in 0..3) {
    Get-Content database/postgresql/almacenamiento_dat21/01_preparar_carga.sql -Raw |
        docker exec -i "cafeterias-dat11-n$n" psql -U dat11 -d "cafeterias_n$n" -v ON_ERROR_STOP=1 -1

    if ($LASTEXITCODE -ne 0) {
        throw "Error preparando N$n"
    }
}
```

Aplicar las restricciones de fragmentación:

```powershell
foreach ($n in 1..3) {
    docker exec "cafeterias-dat11-n$n" psql -U dat11 -d "cafeterias_n$n" -v ON_ERROR_STOP=1 -c "ALTER TABLE dat21_lab.eventos_sinteticos ADD CONSTRAINT chk_campus_fragmento CHECK (id_campus = $n);"

    if ($LASTEXITCODE -ne 0) {
        throw "Error configurando N$n"
    }
}
```

Preparar exclusivamente el primario del laboratorio DAT-17:

```powershell
Get-Content database/postgresql/almacenamiento_dat21/01_preparar_carga.sql -Raw |
    docker exec -i cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -v ON_ERROR_STOP=1 -1
```

Comprobar que la tabla fue replicada antes de continuar.

### 4. Ejecutar la medición inicial

```powershell
.\database\postgresql\almacenamiento_dat21\05_ejecutar_mediciones.ps1 -Medicion M00
```

### 5. Ejecutar la primera carga

```powershell
.\database\postgresql\almacenamiento_dat21\06_ejecutar_carga.ps1 -Medicion M01
```

Verificar que la réplica contiene 10 000 eventos y que el retraso WAL es cero antes de registrar M01.

```powershell
docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SELECT COUNT(*) FROM dat21_lab.eventos_sinteticos;"

docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT state, sync_state, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) AS retraso_bytes FROM pg_stat_replication;"

.\database\postgresql\almacenamiento_dat21\05_ejecutar_mediciones.ps1 -Medicion M01
```

### 6. Ejecutar las etapas restantes

```powershell
.\database\postgresql\almacenamiento_dat21\07_ejecutar_serie.ps1
```

### 7. Registrar la medición final

```powershell
.\database\postgresql\almacenamiento_dat21\05_ejecutar_mediciones.ps1 -Medicion M06
```

### 8. Generar resultados y gráficas

```powershell
.venv\Scripts\Activate.ps1
python -m pip show matplotlib
python database/postgresql/almacenamiento_dat21/08_analizar_crecimiento.py
```

Si Matplotlib no está disponible, instalarlo en el entorno virtual utilizado para el laboratorio.

### 9. Verificar integridad

```powershell
foreach ($n in 0..3) {
    Get-Content database/postgresql/almacenamiento_dat21/04_verificar_integridad.sql -Raw |
        docker exec -i "cafeterias-dat11-n$n" psql -X -U dat11 -d "cafeterias_n$n" -v ON_ERROR_STOP=1

    if ($LASTEXITCODE -ne 0) {
        throw "Error verificando N$n"
    }
}
```

```powershell
foreach ($Nodo in @("cafeterias-dat17-n1", "cafeterias-dat17-n1r")) {
    Get-Content database/postgresql/almacenamiento_dat21/04_verificar_integridad.sql -Raw |
        docker exec -i $Nodo psql -X -U dat17 -d dat17_lab -v ON_ERROR_STOP=1

    if ($LASTEXITCODE -ne 0) {
        throw "Error verificando $Nodo"
    }
}
```

### 10. Generar hash intermotor

```powershell
Get-Content database/postgresql/almacenamiento_dat21/09_hash_intermotor.sql -Raw |
    docker exec -i cafeterias-dat11-n0 psql -X -U dat11 -d cafeterias_n0 -v ON_ERROR_STOP=1
```

## Resultados obtenidos

- 42 mediciones de almacenamiento.
- 25 operaciones de carga satisfactorias.
- 100 000 eventos sintéticos.
- Distribución final de 33 334, 33 333 y 33 333 eventos.
- Coincidencia de los tres hashes de fragmentos.
- Coincidencia SHA-256 entre N0, primario y réplica.
- Diferencia de tamaño de relación primario-réplica de cero bytes en las siete mediciones.
- Retraso WAL final de cero bytes.
- Cuatro gráficas PostgreSQL.
- Conservación de los conteos históricos DAT-30.

## Precauciones

- No ejecutar nuevamente la preparación sobre esquemas existentes.
- No repetir una carga confirmada.
- No ejecutar escrituras directamente en la réplica.
- No eliminar volúmenes ni datos de actividades anteriores.
- Si una carga falla parcialmente, verificar cada nodo antes de continuar.
- La reproducción completa requiere un espacio experimental nuevo y archivos de resultados independientes.
- Los scripts de integridad dependen de los datos históricos DAT-30.

## Documentación

- [Documento principal DAT-21](../../../docs/ingenieria/crecimiento_almacenamiento_dat21.md)
- [Resultados](../../../docs/ingenieria/resultados/dat21/)
- [Evidencias](../../../docs/ingenieria/evidencias_ingenieria/issue_195/)
- Issue #195.