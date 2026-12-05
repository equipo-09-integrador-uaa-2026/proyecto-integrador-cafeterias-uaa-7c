$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
Set-Location $root
$script:observaciones = 0
function Check([string]$name,[bool]$ok) {
    if ($ok) { Write-Host "[OK] $name" } else { Write-Host "[REVISAR] $name"; $script:observaciones++ }
}
Write-Host '===== INT08 P7: HARDENING Y SECRETOS ====='
Write-Host '--- Archivos privados (sin mostrar contenido) ---'
foreach ($p in @('backend/.env.int04','backend/mongodb/.env','backend/generated/tls/localhost-key.pem','backend/generated/int08/mongodb/ca.crt')) {
    $exists = Test-Path -LiteralPath $p
    git check-ignore -q -- $p
    $ignored = $LASTEXITCODE -eq 0
    $tracked = @(git ls-files -- $p)
    Check "$p : presente, ignorado y no rastreado" ($exists -and $ignored -and $tracked.Count -eq 0)
}
$trackedSecrets = @(git ls-files -- '*.key' '*.pem' '*.pfx' '*.p12' '*.env' '*.crt' '*/.env.*' | Where-Object { $_ -notmatch '\.env\.example$' })
Check 'Sin archivos criptograficos o env rastreados (patrones examinados)' ($trackedSecrets.Count -eq 0)
if ($trackedSecrets.Count) { Write-Host "Archivos a revisar: $($trackedSecrets.Count) (no se imprime contenido)" }
Write-Host '--- SSH INT08 ---'
$ssh = @(wsl -d Ubuntu -u root -- /usr/sbin/sshd -T -f /etc/ssh/sshd_config_int08)
if ($LASTEXITCODE -ne 0) { throw 'No se pudo consultar SSH INT08' }
foreach ($setting in @('permitrootlogin no','pubkeyauthentication yes','passwordauthentication no','kbdinteractiveauthentication no','allowtcpforwarding local','permitlisten none','x11forwarding no','allowagentforwarding no')) {
    Check "SSH $setting" ($ssh -contains $setting)
}
Write-Host '--- Contenedores operativos: configuracion declarada ---'
$names = @('cafeterias-dat11-n0','cafeterias-dat11-n1','cafeterias-dat11-n2','cafeterias-dat11-n3','cafeterias-dat12-n1r','cafeterias-analitica-mongodb-1')
foreach ($n in $names) {
    $data = docker inspect --format '{{.State.Running}}|{{.HostConfig.Privileged}}|{{.HostConfig.ReadonlyRootfs}}|{{.Config.User}}' $n
    if ($LASTEXITCODE -ne 0) { Check "Contenedor $n consultable" $false; continue }
    $parts = ($data -join '') -split '\|'
    Check "$n activo y no privilegiado" ($parts[0] -eq 'true' -and $parts[1] -eq 'false')
    $user = if ($parts[3]) {$parts[3]} else {'no declarado; entrypoint puede cambiar usuario'}
    Write-Host "  Raiz solo lectura: $($parts[2]); usuario declarado: $user"
}
Write-Host '--- Cifrado en reposo Windows (diagnostico) ---'
try {
    $drive = (Get-Item $root).PSDrive.Name + ':'
    $b = Get-BitLockerVolume -MountPoint $drive -ErrorAction Stop
    Write-Host "Unidad repositorio: $drive; proteccion: $($b.ProtectionStatus); cifrado: $($b.VolumeStatus)"
    Write-Host 'No acredita ubicacion ni cifrado de todos los discos virtuales Docker/WSL.'
} catch { Write-Host '[PENDIENTE] BitLocker no consultable con permisos o herramientas actuales.' }
Write-Host '===== RESULTADO P7 (DIAGNOSTICO PARCIAL) ====='
Write-Host "Controles con observaciones: $script:observaciones"
Write-Host 'Pendientes independientes: auditoria/IDS, cifrado efectivo del almacenamiento y revision de hardening del backend final.'
Write-Host 'Solo lectura. No se imprimieron secretos ni se modificaron servicios.'
if ($script:observaciones -gt 0) { exit 1 }
