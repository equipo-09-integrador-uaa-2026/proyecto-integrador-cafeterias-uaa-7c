# DAT-20 — Usuarios y sesiones PostgreSQL

**Proyecto:** Cafeterías UAA | **Materia:** Ingeniería de Datos I | **Entrega:** Segunda (18/11/2026)  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr) | **Issue:** #79

## 1. Objetivo

Comprobar usuarios y sesiones de clientes antes, durante y después de una carga concurrente controlada, sin modificar los registros ni la configuración del laboratorio DAT-17.

## 2. Requisitos y recursos

Docker Desktop, Windows PowerShell, PostgreSQL 18 (laboratorio DAT-17, versión previamente observada 18.7). Se requiere el laboratorio previamente inicializado y su réplica configurada; para una instalación nueva consultar [README DAT-17](../particion_red_dat17/README.md).

| Recurso | Identificador |
|---|---|
| Primario | `cafeterias-dat17-n1` |
| Réplica | `cafeterias-dat17-n1r` |
| Base | `dat17_lab` |
| Administrador | `dat17` |
| Rol de replicación | `dat17_replica` |

No repetir la inicialización ni borrar volúmenes existentes. Ejecutar los comandos desde la raíz del repositorio. No imprimir credenciales.

## 3. Archivos

- `pruebas/01_consultar_sesiones.sql`: consulta de roles, sesiones de clientes y resumen; excluye la sesión de monitoreo.
- `pruebas/02_generar_carga.ps1`: cuatro conexiones mediante trabajos PowerShell, dos por nodo, con `pg_sleep()`.

## 4. Preparación

```powershell
docker start cafeterias-dat17-n1
docker start cafeterias-dat17-n1r
docker ps --filter name=cafeterias-dat17
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT pg_is_in_recovery();"
docker exec cafeterias-dat17-n1r psql -U dat17 -d dat17_lab -c "SELECT pg_is_in_recovery();"
docker exec cafeterias-dat17-n1 psql -U dat17 -d dat17_lab -c "SELECT application_name, state, sync_state FROM pg_stat_replication;"
```

Esperar ambos nodos saludables, recuperación `f`/`t` y replicación `streaming / async`.

## 5. P01 — Estado inicial

En terminal 2:

```powershell
Get-Content -Raw .\database\postgresql\sesiones_dat20\pruebas\01_consultar_sesiones.sql | docker exec -i cafeterias-dat17-n1 psql -X -U dat17 -d dat17_lab -v ON_ERROR_STOP=1
Get-Content -Raw .\database\postgresql\sesiones_dat20\pruebas\01_consultar_sesiones.sql | docker exec -i cafeterias-dat17-n1r psql -X -U dat17 -d dat17_lab -v ON_ERROR_STOP=1
```

Resultado observado: dos roles identificados y cero sesiones de clientes adicionales en cada nodo.

## 6. P02 — Carga concurrente

En terminal 1:

```powershell
.\database\postgresql\sesiones_dat20\pruebas\02_generar_carga.ps1
```

Mientras se ejecuta (90 segundos por defecto), repetir las consultas de P01 en terminal 2. Se observaron dos sesiones `active` por nodo, con usuario `dat17`, nombres `DAT20_N1_01`, `DAT20_N1_02`, `DAT20_N1R_01`, `DAT20_N1R_02` y espera `Timeout / PgSleep`. La ejecución terminó correctamente.

## 7. P03 — Autenticación incorrecta

La conexión desde el propio primario a `127.0.0.1` fue aceptada con contraseña inválida (código 0) debido a la regla `trust`. Se consultaron las reglas sin modificarlas:

```powershell
docker exec cafeterias-dat17-n1 psql -X -U dat17 -d dat17_lab -c "SELECT rule_number, type, database, user_name, address, auth_method FROM pg_hba_file_rules ORDER BY rule_number;"
```

Prueba válida desde la réplica hacia el primario, mediante la red Docker y la regla `scram-sha-256`:

```powershell
docker exec -e PGPASSWORD=DAT20_PASSWORD_INVALIDA cafeterias-dat17-n1r psql -X -h n1 -U dat17 -d dat17_lab -w -c "SELECT current_user;"
$LASTEXITCODE
```

Resultado observado: `FATAL: password authentication failed for user "dat17"`, código 2. La contraseña del comando es deliberadamente ficticia.

## 8. P04 — Finalización

Una vez terminada la carga, repetir las dos consultas de P01. Resultado observado: cero sesiones DAT-20 en ambos nodos. Mantener los contenedores existentes; no se requiere detenerlos ni borrar datos.

## 9. Alcance y límites

Los cuatro casos manuales se verificaron satisfactoriamente tras corregir la ruta de autenticación de P03. Se simuló concurrencia con esperas, no estrés ni rendimiento. Las consultas no realizan escrituras de negocio; no se hizo una comparación independiente de integridad mediante checksum. Se utilizaron cuentas existentes, no se implementó separación nueva de privilegios. La regla local `trust` permanece como limitación de laboratorio.

Evidencias: `docs/ingenieria/evidencias_ingenieria/issue_79/` (01–08). Las reglas HBA se respaldan mediante salida textual de terminal.
