# INT-04 · Configuración de PostgreSQL distribuido para FastAPI

Issue #215. Esta guía parte de la infraestructura consolidada de INT-03 ya inicializada, incluidos el esquema, el directorio de fragmentos, los datos de prueba y TLS. No elimina contenedores, volúmenes ni datos. Ejecutar desde la raíz del repositorio en PowerShell.

## 1. Verificar infraestructura

```powershell
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
```

Los primarios `cafeterias-dat11-n0` a `cafeterias-dat11-n3` utilizan las bases `cafeterias_int_n0` a `cafeterias_int_n3` y los puertos 5433–5436. No ejecutar scripts de escritura sobre N1-R.

## 2. Aplicar permisos

```powershell
$p = 'database/integracion_int04/postgresql'
Get-Content "$p/01_permisos_n0.sql" -Raw | docker exec -i cafeterias-dat11-n0 psql -U dat11 -d cafeterias_int_n0 -v ON_ERROR_STOP=1
if ($LASTEXITCODE -ne 0) { throw 'Error en N0' }
foreach ($n in 1..3) {
    Get-Content "$p/02_permisos_fragmentos.sql" -Raw | docker exec -i "cafeterias-dat11-n$n" psql -U dat11 -d "cafeterias_int_n$n" -v ON_ERROR_STOP=1
    if ($LASTEXITCODE -ne 0) { throw "Error en N$n" }
}
foreach ($archivo in @('03_registro_usuarios_n0.sql','04_responsables_n0.sql','05_foros_n0.sql','06_publicaciones_foros_n0.sql')) {
    Get-Content "$p/$archivo" -Raw | docker exec -i cafeterias-dat11-n0 psql -U dat11 -d cafeterias_int_n0 -v ON_ERROR_STOP=1
    if ($LASTEXITCODE -ne 0) { throw "Error en $archivo" }
}
```

Asegurar que las cuentas nuevas estén habilitadas para login (si los SQL ya lo hacen, estas instrucciones son redundantes pero inocuas):

```powershell
docker exec cafeterias-dat11-n0 psql -U dat11 -d cafeterias_int_n0 -v ON_ERROR_STOP=1 -c 'ALTER ROLE cafeterias_sync LOGIN;'
foreach ($n in 1..3) {
    docker exec "cafeterias-dat11-n$n" psql -U dat11 -d "cafeterias_int_n$n" -v ON_ERROR_STOP=1 -c 'ALTER ROLE cafeterias_sync LOGIN; ALTER ROLE cafeterias_indicadores LOGIN;'
}
```

Configurar las reglas HBA adicionales con el script de INT-04, conservando las reglas de INT-03:

```powershell
& "$p/07_configurar_hba.ps1"
```

Asignar contraseñas SCRAM de manera interactiva solo a las cuentas que lo necesiten. Ejemplo:

```powershell
docker exec -it cafeterias-dat11-n2 psql -U dat11 -d cafeterias_int_n2
```

En psql: `\password cafeterias_sync`, confirmar la contraseña y salir con `\q`. No publicar contraseñas ni restablecer las cuentas compartidas sin coordinarlo.

## 3. Configuración privada

Crear `backend/.env.int04` a partir de `backend/.env.example`, sin sobrescribir un archivo privado existente. Completar los DSN con las credenciales reales de cada cuenta, codificando los caracteres reservados de URI de las contraseñas.

| Nodo | Variables |
|---|---|
| N0 | `DATABASE_URL_N0`, `DATABASE_URL_AUTH`, `DATABASE_URL_WRITE`, `DATABASE_URL_REGISTRO`, `DATABASE_URL_RESPONSABLES`, `DATABASE_URL_FOROS`, `DATABASE_URL_FOROS_WRITE`, `DATABASE_URL_SYNC_N0` |
| N1–N3 | `DATABASE_URL_PEDIDOS_N1`, `DATABASE_URL_WRITE_N1`, `DATABASE_URL_INDICADORES_N1`, `DATABASE_URL_SYNC_N1` y equivalentes N2/N3 |

Mantener `DATABASE_URL` como alias de la conexión central en la configuración distribuida utilizada. Los roles asociados son `cafeterias_api`, `cafeterias_auth`, `cafeterias_writer`, `cafeterias_registro`, `cafeterias_responsables`, `cafeterias_foros`, `cafeterias_foros_writer`, `cafeterias_sync`, `cafeterias_pedidos` y `cafeterias_indicadores`, según la variable.

```dotenv
CATALOGO_DATA_SOURCE=postgres_distribuido
PGSSLMODE=verify-full
PGSSLROOTCERT=C:/ruta/privada/ca.crt
PGCONNECT_TIMEOUT=5
```

Copiar únicamente el certificado público CA del laboratorio INT-03 a una ruta local privada y ajustar `PGSSLROOTCERT`. No copiar claves privadas del servidor. Configurar `CAFETERIAS_JWT_SECRET` con al menos 32 bytes, preferentemente un valor aleatorio generado localmente (`secrets.token_hex(32)`), y los orígenes CORS correspondientes. No publicar el archivo `.env.int04` ni imprimir sus valores.

## 4. Ejecutar y comprobar

Con el entorno virtual activo y las dependencias declaradas en `backend/pyproject.toml` instaladas:

```powershell
python backend/scripts/verificar_conexiones_int04.py
```

Resultado esperado: 20/20 sesiones correctas con TLS. Cargar las variables en el proceso de PowerShell que iniciará la API:

```powershell
Get-Content backend/.env.int04 | ForEach-Object {
    $linea = $_.Trim()
    if ($linea -and -not $linea.StartsWith('#') -and $linea.Contains('=')) {
        $partes = $linea -split '=', 2
        [Environment]::SetEnvironmentVariable($partes[0].Trim(), $partes[1].Trim(), 'Process')
    }
}
cd backend
python -m uvicorn cafeterias_api.main:app --host 127.0.0.1 --port 8000
```

En otra terminal:

```powershell
Invoke-RestMethod http://127.0.0.1:8000/health
Invoke-RestMethod http://127.0.0.1:8000/ready
Invoke-RestMethod http://127.0.0.1:8000/api/v1/campus
```

Usar `/docs` para registro, login y pedidos; comprobar el nodo mediante SQL y consultar `/api/v1/pedidos/mios`. Para regresión, ejecutar `python -m pytest -q` desde `backend` con el entorno virtual activo. La ejecución registrada obtuvo 683 pruebas aprobadas.

## 5. Referencias y límites

Consultar el [informe técnico INT-04](../../../docs/integracion/integracion_postgresql_distribuido_int04.md) y sus evidencias. El modo distribuido no implica failover automático, transacciones globales ni tolerancia comprobada a caídas de nodos. Conservar la configuración original de Python en su archivo `.env` independiente.
