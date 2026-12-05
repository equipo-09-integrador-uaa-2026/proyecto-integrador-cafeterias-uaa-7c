$ErrorActionPreference = 'Stop'
Write-Host '===== INT08 P7: PROCESOS, ALMACENAMIENTO Y AUDITORIA ====='
$nodes = @('cafeterias-dat11-n0','cafeterias-dat11-n1','cafeterias-dat11-n2','cafeterias-dat11-n3','cafeterias-dat12-n1r','cafeterias-analitica-mongodb-1')
foreach ($n in $nodes) {
    Write-Host "--- $n ---"
    docker top $n -eo user,comm
    if ($LASTEXITCODE -ne 0) { Write-Warning 'No se pudo consultar procesos.' }
}
Write-Host "`n--- Ubicaciones registradas WSL ---"
Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss' -ErrorAction SilentlyContinue | ForEach-Object {
    Get-ItemProperty $_.PSPath | Select-Object DistributionName,BasePath
} | Format-Table -AutoSize
Write-Host "`n--- Discos virtuales Docker/WSL en rutas habituales ---"
$paths = @("$env:LOCALAPPDATA\Docker\wsl", "$env:LOCALAPPDATA\wsl")
foreach ($p in $paths) { if (Test-Path $p) { Get-ChildItem $p -Filter '*.vhdx' -Recurse -File -ErrorAction SilentlyContinue | Select-Object FullName,Length | Format-Table -AutoSize } }
Write-Host 'Revisar tambien la ubicacion Disk image location en Docker Desktop si no aparece el disco de datos.'
Write-Host "`n--- BitLocker ---"
try { Get-BitLockerVolume | Select-Object MountPoint,VolumeStatus,ProtectionStatus | Format-Table -AutoSize } catch { Write-Warning 'BitLocker no consultable.' }
Write-Host "`n--- IDS y reglas Ubuntu (sin instalar ni activar) ---"
wsl -d Ubuntu -- sh -c 'command -v suricata; command -v nft; command -v tcpdump; true'
wsl -d Ubuntu -- systemctl is-active suricata
wsl -d Ubuntu -u root -- nft list tables
Write-Host "`n--- Control negativo API HTTPS (sin credenciales) ---"
$cert = Join-Path (Get-Location) 'backend/generated/tls/localhost-cert.pem'
$code = curl.exe --silent --show-error --max-time 10 --cacert $cert --output NUL --write-out '%{http_code}' 'https://localhost:8443/api/v1/auth/me'
Write-Host "HTTP sin autenticacion: $code (esperado 401)"
if ($LASTEXITCODE -ne 0 -or "$code" -ne '401') { Write-Warning 'Control negativo no confirmado.' }
Write-Host 'Buscar evento autenticacion_rechazada en ventana Uvicorn HTTPS; no mostrar tokens.'
Write-Host 'FIN DIAGNOSTICO. No se modificaron servicios, reglas ni datos. IDS integrado y cobertura de discos requieren conciliacion.'
