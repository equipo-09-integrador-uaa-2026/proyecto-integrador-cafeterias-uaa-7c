# INT-08 / P4 - Windows PowerShell 5.1 or later, elevated.
$ErrorActionPreference = 'Stop'
$regla = 'INT08-WSL-FastAPI'
$puerto = 18001
$creada = $false
$proxyCreado = $false
try {
    $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $admin) { throw 'Ejecutar en PowerShell como administrador.' }
    $ruta = @(wsl.exe -d Ubuntu -- ip -4 route show default)
    if ($LASTEXITCODE -ne 0 -or ($ruta -join ' ') -notmatch 'default via (\d+\.\d+\.\d+\.\d+)') { throw 'No se pudo determinar gateway WSL.' }
    $ipWindows = $Matches[1]
    $eth = @(wsl.exe -d Ubuntu -- ip -4 -o addr show dev eth0)
    if ($LASTEXITCODE -ne 0 -or ($eth -join ' ') -notmatch 'inet (\d+\.\d+\.\d+\.\d+)/') { throw 'No se pudo determinar IPv4 Ubuntu.' }
    $ipUbuntu = $Matches[1]
    $iface = @(Get-NetIPAddress -AddressFamily IPv4 -IPAddress $ipWindows | Where-Object { $_.InterfaceAlias -like 'vEthernet*WSL*' })
    if ($iface.Count -ne 1) { throw 'Gateway no corresponde a una interfaz virtual WSL unica.' }
    $salud = Invoke-RestMethod -Uri 'http://127.0.0.1:8000/health' -TimeoutSec 5
    if ($salud.estado -ne 'ok' -or $salud.modo -ne 'postgresql_distribuido') { throw 'FastAPI local no esta listo en modo distribuido.' }
    Write-Host '===== INT08 P4: PUENTE TCP ====='
    Write-Host "Windows WSL: $ipWindows | Ubuntu: $ipUbuntu"
    Write-Host 'FastAPI local: OK'
    $existente = Get-NetFirewallRule -Name $regla -ErrorAction SilentlyContinue
    $proxies = @(netsh interface portproxy show v4tov4)
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo consultar portproxy.' }
    $entradas = @($proxies | Where-Object { $_ -match '^\s*\S+\s+18001\s+\S+\s+\d+\s*$' })
    $escucha = @(Get-NetTCPConnection -LocalPort $puerto -State Listen -ErrorAction SilentlyContinue)
    if ($existente -or $entradas.Count -or $escucha.Count) {
        if (-not $existente -or $entradas.Count -ne 1) { throw 'Configuracion previa o puerto ocupado; no se sobrescribira.' }
        $esperado = '^\s*' + [regex]::Escape($ipWindows) + '\s+18001\s+127\.0\.0\.1\s+8000\s*$'
        $af = $existente | Get-NetFirewallAddressFilter
        $pf = $existente | Get-NetFirewallPortFilter
        $inf = $existente | Get-NetFirewallInterfaceFilter
        if ($entradas[0] -notmatch $esperado -or $existente.Enabled -ne 'True' -or $existente.Direction -ne 'Inbound' -or $existente.Action -ne 'Allow' -or @($af.LocalAddress).Count -ne 1 -or @($af.RemoteAddress).Count -ne 1 -or $af.LocalAddress -ne $ipWindows -or $af.RemoteAddress -ne $ipUbuntu -or $pf.LocalPort -ne '18001' -or $pf.Protocol -notin @('TCP',6) -or @($inf.InterfaceAlias).Count -ne 1 -or $inf.InterfaceAlias -ne $iface[0].InterfaceAlias) { throw 'Configuracion previa distinta; no se sobrescribira.' }
        Write-Host 'Configuracion existente compatible: reutilizada.'
    } else {
        New-NetFirewallRule -Name $regla -DisplayName 'INT08 - FastAPI desde Ubuntu WSL' -Direction Inbound -Action Allow -Protocol TCP -LocalAddress $ipWindows -LocalPort $puerto -RemoteAddress $ipUbuntu -InterfaceAlias $iface[0].InterfaceAlias -Profile Any | Out-Null
        $creada = $true
        netsh interface portproxy add v4tov4 "listenaddress=$ipWindows" "listenport=$puerto" connectaddress=127.0.0.1 connectport=8000 protocol=tcp
        if ($LASTEXITCODE -ne 0) { throw 'Fallo al crear portproxy.' }
        $proxyCreado = $true
    }
    Write-Host "Puente: ${ipWindows}:$puerto -> 127.0.0.1:8000"
    Get-NetFirewallRule -Name $regla | Get-NetFirewallAddressFilter | Format-Table LocalAddress,RemoteAddress -AutoSize
    $respuesta = $null
    for ($i=0; $i -lt 3; $i++) {
        $respuesta = wsl.exe -d Ubuntu -- curl -sS -f --connect-timeout 3 --max-time 5 "http://${ipWindows}:$puerto/health"
        if ($LASTEXITCODE -eq 0) { break }
        Start-Sleep -Seconds 1
    }
    if ($LASTEXITCODE -ne 0) { throw 'Ubuntu no pudo acceder al puente.' }
    $obj = ($respuesta -join '') | ConvertFrom-Json
    if ($obj.estado -ne 'ok' -or $obj.modo -ne 'postgresql_distribuido') { throw 'Respuesta inesperada desde Ubuntu.' }
    Write-Host ($respuesta -join '')
    Write-Host 'RESULTADO: PUENTE OK. TUNEL SSH AUN PENDIENTE.' -ForegroundColor Green
} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    if ($proxyCreado) {
        netsh interface portproxy delete v4tov4 "listenaddress=$ipWindows" "listenport=$puerto" protocol=tcp
        if ($LASTEXITCODE -ne 0) { Write-Warning 'No se pudo retirar portproxy; revisar manualmente.' }
    }
    if ($creada) { Remove-NetFirewallRule -Name $regla -ErrorAction Continue }
    Write-Host 'Se intento revertir solo los cambios creados por esta ejecucion. No se modifico SSH.'
    exit 1
}
