# DAT-23 — PostgreSQL 18

Issue #92. Origen: `cafeterias_uaa_dev`. Destino de prueba: `cafeterias_uaa_recovery_dat23`. Mantener origen sin escrituras durante respaldo y comparación. No usar la base recuperada como base de aplicación.

1. En pgAdmin, Backup de la base original, formato Custom, compresión 6, UTF8, estructura y datos. Guardar fuera de Git: `../respaldos_dat23/postgresql/cafeterias_uaa_dev_dat23.backup`.
2. En PowerShell, calcular `Get-FileHash -Algorithm SHA256 -Path "../respaldos_dat23/postgresql/cafeterias_uaa_dev_dat23.backup"`. Conservar el valor y repetir antes de restaurar; comparar ambos.
3. Crear una base vacía con nombre de destino desde Query Tool conectado a `postgres`: `CREATE DATABASE cafeterias_uaa_recovery_dat23;`. Si existe, detenerse y elegir un destino nuevo; no borrar bases.
4. Restore sobre la base de destino, formato Custom or tar, seleccionar el archivo. No activar Clean ni Create database. Revisar estado y duración en View Processes.
5. Ejecutar `verificar_restauracion.sql` en ambas bases y comparar cantidades y huellas completas. Los conteos de objetos no prueban igualdad de todas sus definiciones.
6. Ejecutar `database/postgresql/pruebas_esquema_actualizado.sql` únicamente sobre destino. Esperar 10/10 y ROLLBACK.

Se utilizó pgAdmin porque la autenticación desde psql falló. No se cambiaron credenciales. No se respaldaron roles globales ni todos los nodos; no es una prueba de recuperación integral del clúster. El SQL adjunto consolida las consultas utilizadas y añade una transacción de lectura consistente con tabla temporal; esta variante no fue ejecutada independientemente.
