# =====================================================
# DAT-17: Verificacion de particion de red PostgreSQL
# Ingenieria de Datos I
# Segunda entrega
#
# Ejecutar durante la particion de red y despues
# de insertar el registro C en el primario.
#
# Solo realiza consultas. No modifica datos.
# =====================================================

$ErrorActionPreference = "Stop"

$Primario = "cafeterias-dat17-n1"
$Replica = "cafeterias-dat17-n1r"
$Red = "cafeterias-uaa-dat17_red_dat17"

$script:Aprobadas = 0
$script:Fallidas = 0

function Invoke-Consulta {
    param(
        [string]$Contenedor,
        [string]$Consulta
    )

    $Resultado = docker exec $Contenedor `
        psql -X -v ON_ERROR_STOP=1 `
        -U dat17 -d dat17_lab `
        -At -c $Consulta

    if ($LASTEXITCODE -ne 0) {
        throw "Error al consultar $Contenedor."
    }

    return ($Resultado -join "`n").Trim()
}

function Assert-Resultado {
    param(
        [string]$Nombre,
        [string]$Actual,
        [string]$Esperado
    )

    if ($Actual -eq $Esperado) {
        Write-Host "[OK] $Nombre" -ForegroundColor Green
        $script:Aprobadas++
    }
    else {
        Write-Host "[ERROR] $Nombre" -ForegroundColor Red
        Write-Host "  Esperado: $Esperado"
        Write-Host "  Obtenido: $Actual"
        $script:Fallidas++
    }
}

Write-Host "`n========================================"
Write-Host "DAT-17: VERIFICACION DE PARTICION DE RED"
Write-Host "========================================"

# -----------------------------------------------------
# 1. Verificar estado de los contenedores
# -----------------------------------------------------

Write-Host "`n=== ESTADO DE CONTENEDORES ==="

$EstadoPrimario = docker inspect `
    --format '{{.State.Running}}' $Primario

if ($LASTEXITCODE -ne 0) {
    throw "No se pudo inspeccionar el primario."
}

$EstadoReplica = docker inspect `
    --format '{{.State.Running}}' $Replica

if ($LASTEXITCODE -ne 0) {
    throw "No se pudo inspeccionar la replica."
}

Assert-Resultado "Primario activo" $EstadoPrimario "true"
Assert-Resultado "Replica activa" $EstadoReplica "true"

# -----------------------------------------------------
# 2. Verificar particion de red
# -----------------------------------------------------

Write-Host "`n=== PARTICION DE RED ==="

$Miembros = docker network inspect $Red `
    --format '{{range .Containers}}{{println .Name}}{{end}}'

if ($LASTEXITCODE -ne 0) {
    throw "No se pudo inspeccionar la red DAT-17."
}

$PrimarioConectado = $Miembros -contains $Primario
$ReplicaConectada = $Miembros -contains $Replica

Assert-Resultado `
    "Primario conectado a la red" `
    "$PrimarioConectado" "True"

Assert-Resultado `
    "Replica desconectada de la red" `
    "$ReplicaConectada" "False"

# -----------------------------------------------------
# 3. Verificar roles PostgreSQL
# -----------------------------------------------------

Write-Host "`n=== ROLES POSTGRESQL ==="

$RolPrimario = Invoke-Consulta $Primario `
    "SELECT pg_is_in_recovery();"

$RolReplica = Invoke-Consulta $Replica `
    "SELECT pg_is_in_recovery();"

Assert-Resultado `
    "N1 conserva su rol de primario" `
    $RolPrimario "f"

Assert-Resultado `
    "N1-R conserva su rol de replica" `
    $RolReplica "t"

# -----------------------------------------------------
# 4. Verificar modos de lectura y escritura
# -----------------------------------------------------

Write-Host "`n=== MODOS DE OPERACION ==="

$ModoPrimario = Invoke-Consulta $Primario `
    "SHOW transaction_read_only;"

$ModoReplica = Invoke-Consulta $Replica `
    "SHOW transaction_read_only;"

Assert-Resultado `
    "Primario en modo lectura y escritura" `
    $ModoPrimario "off"

Assert-Resultado `
    "Replica en modo solo lectura" `
    $ModoReplica "on"

# -----------------------------------------------------
# 5. Verificar interrupcion de replicacion WAL
# -----------------------------------------------------

Write-Host "`n=== ESTADO DE REPLICACION ==="

$Emisores = Invoke-Consulta $Primario `
    "SELECT COUNT(*) FROM pg_stat_replication;"

$Receptores = Invoke-Consulta $Replica `
    "SELECT COUNT(*) FROM pg_stat_wal_receiver;"

Assert-Resultado `
    "Sin conexiones activas de replicacion en N1" `
    $Emisores "0"

Assert-Resultado `
    "Sin receptor WAL activo en N1-R" `
    $Receptores "0"

# -----------------------------------------------------
# 6. Verificar registros de prueba
# -----------------------------------------------------

Write-Host "`n=== COMPARACION DE REGISTROS ==="

$RegistrosPrimario = Invoke-Consulta $Primario `
    "SELECT string_agg(id::text, ',' ORDER BY id) FROM prueba_particion_dat17;"

$RegistrosReplica = Invoke-Consulta $Replica `
    "SELECT string_agg(id::text, ',' ORDER BY id) FROM prueba_particion_dat17;"

Assert-Resultado `
    "Primario contiene registros A, B y C" `
    $RegistrosPrimario "1,2,3"

Assert-Resultado `
    "Replica conserva solamente A y B" `
    $RegistrosReplica "1,2"

$RegistroCReplica = Invoke-Consulta $Replica `
    "SELECT COUNT(*) FROM prueba_particion_dat17 WHERE id = 3;"

Assert-Resultado `
    "Registro C aun no existe en replica" `
    $RegistroCReplica "0"

$RegistroDReplica = Invoke-Consulta $Replica `
    "SELECT COUNT(*) FROM prueba_particion_dat17 WHERE id = 4;"

Assert-Resultado `
    "Registro de escritura rechazada no existe" `
    $RegistroDReplica "0"

# -----------------------------------------------------
# 7. Verificar diferencia WAL
# -----------------------------------------------------

Write-Host "`n=== DIFERENCIA WAL ==="

$LsnPrimario = Invoke-Consulta $Primario `
    "SELECT pg_current_wal_lsn();"

$LsnReplica = Invoke-Consulta $Replica `
    "SELECT pg_last_wal_replay_lsn();"

$Diferencia = Invoke-Consulta $Primario `
    "SELECT pg_wal_lsn_diff('$LsnPrimario', '$LsnReplica');"

Write-Host "WAL primario: $LsnPrimario"
Write-Host "WAL replica: $LsnReplica"
Write-Host "Diferencia en bytes: $Diferencia"

$ExisteDiferencia = ([decimal]$Diferencia -gt 0)

Assert-Resultado `
    "Existe diferencia WAL durante la particion" `
    "$ExisteDiferencia" "True"

# -----------------------------------------------------
# 8. Resultado final
# -----------------------------------------------------

Write-Host "`n========================================"
Write-Host "RESULTADOS FINALES"
Write-Host "========================================"

Write-Host "Pruebas aprobadas: $script:Aprobadas"
Write-Host "Pruebas fallidas: $script:Fallidas"

if ($script:Fallidas -eq 0) {
    Write-Host `
        "PRUEBA APROBADA: particion de red DAT-17 verificada." `
        -ForegroundColor Green

    exit 0
}
else {
    Write-Host `
        "PRUEBA NO APROBADA: revisar resultados." `
        -ForegroundColor Red

    exit 1
}