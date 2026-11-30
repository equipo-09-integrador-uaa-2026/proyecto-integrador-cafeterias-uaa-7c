# DAT-30 — Carga PostgreSQL

Ejecutar desde la raíz del repositorio en PowerShell. Laboratorios existentes DAT-11 y DAT-17; no recrear ni borrar volúmenes. Los scripts de preparación y carga se ejecutan una sola vez en tablas nuevas. No repetir sobre el laboratorio ya cargado.

```powershell
cd backend
$env:PYTHONPATH = (Resolve-Path .\src).Path
New-Item -ItemType Directory -Force generated/dat30
python scripts/generar_datos_sinteticos.py --cantidad 100000 --semilla 2026 --salida generated/dat30/eventos_originales.csv | Tee-Object generated/dat30/generacion.log
python ../database/postgresql/carga_dat30/generar_dat30.py | Tee-Object generated/dat30/validacion.log
cd ..
python database/postgresql/carga_dat30/separar_fragmentos.py | Tee-Object backend/generated/dat30/fragmentacion.log
```

Comprobar hashes de ambos CSV con Get-FileHash. Levantar N0–N3 DAT-11 con docker start, comprobar estado healthy y conexiones. Para cada nodo ejecutar preparar_carga.sql por stdin con psql -v ON_ERROR_STOP=1 -1. En N1–N3 agregar `ALTER TABLE dat30_lab.eventos_sinteticos ADD CONSTRAINT chk_campus_fragmento CHECK (id_campus = n);` sustituyendo n por el número del nodo. Verificar conteos cero. Copiar CSV completo a N0 y eventos_n1.csv a N1, etc., siempre a /tmp/eventos_dat30.csv. Ejecutar cargar_sinteticos.sql por stdin, medir con Stopwatch y comprobar COPY y código de salida. Usuario dat11, bases cafeterias_n0–n3.

Ejemplo de verificación (solo lectura):

```powershell
foreach ($n in 0..3) {
    Get-Content database/postgresql/carga_dat30/verificar_carga.sql -Raw | docker exec -i "cafeterias-dat11-n$n" psql -U dat11 -d "cafeterias_n$n" -v ON_ERROR_STOP=1
}
```

Prueba negativa ejecutada en N1: `BEGIN; INSERT INTO dat30_lab.eventos_sinteticos VALUES (100001,CURRENT_TIMESTAMP,2,20,1,'consulta_menu',100,'ok'); ROLLBACK;` con ON_ERROR_STOP; debe rechazar chk_campus_fragmento. Una conexión psql separada evita dejar transacciones abiertas.

Para replicación, iniciar cafeterias-dat17-n1 y cafeterias-dat17-n1r, confirmar roles y streaming. Usuario dat17, base dat17_lab. Ejecutar preparar_carga.sql y cargar_sinteticos.sql solamente en primario, copiar CSV exclusivamente al primario. Antes de cargar, verificar tabla vacía en réplica. Después comparar conteos, hashes y métricas mediante verificar_carga.sql y verificar_replicacion.sql en ambos nodos. La carga es independiente de la fragmentación. Los scripts consolidados no se ejecutaron como archivos independientes; reproducen consultas manuales.
