$ErrorActionPreference = 'Stop'
Write-Host '===== INT08 P6: FIREWALL, NAT Y ACL ====='
$fail = 0
function Check($name, [bool]$ok) {
    if ($ok) { Write-Host "[OK] $name" } else { Write-Host "[REVISAR] $name"; $script:fail++ }
}
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { throw 'Ejecutar desde PowerShell como administrador.' }
$rt = @(wsl -d Ubuntu -- ip route show default)
if ($LASTEXITCODE -ne 0 -or $rt.Count -ne 1 -or $rt[0] -notmatch '^default via (\S+)') { throw 'No se pudo determinar gateway WSL.' }
$gateway = $Matches[1]
$addr = (wsl -d Ubuntu -- ip -4 -brief addr show eth0) -join ' '
if ($LASTEXITCODE -ne 0 -or $addr -notmatch '(\d+\.\d+\.\d+\.\d+)/\d+') { throw 'No se pudo determinar IP Ubuntu.' }
$ubuntu = $Matches[1]
$mode = (wsl -d Ubuntu -- wslinfo --networking-mode) -join ''
Check 'WSL en modo NAT' ($mode.Trim() -eq 'nat')
Write-Host "Gateway WSL: $gateway | Ubuntu: $ubuntu"
$profiles = @(Get-NetFirewallProfile -PolicyStore ActiveStore)
$profiles | Select-Object Name,Enabled,DefaultInboundAction | Format-Table -AutoSize
Check 'Perfiles firewall habilitados' (@($profiles | Where-Object { -not $_.Enabled }).Count -eq 0 -and $profiles.Count -eq 3)
$rule = Get-NetFirewallRule -PolicyStore ActiveStore -Name 'INT08-WSL-FastAPI' -ErrorAction SilentlyContinue
if ($rule) {
    $a = $rule | Get-NetFirewallAddressFilter
    $p = $rule | Get-NetFirewallPortFilter
    $i = $rule | Get-NetFirewallInterfaceFilter
    $a | Select-Object LocalAddress,RemoteAddress | Format-Table -AutoSize
    Check 'Regla activa, entrada TCP 18001 y origen WSL exacto' ($rule.Enabled -eq 'True' -and $rule.Direction -eq 'Inbound' -and $rule.Action -eq 'Allow' -and $p.Protocol -eq 'TCP' -and ($p.LocalPort -join ',') -eq '18001' -and ($a.LocalAddress -join ',') -in @($gateway,"$gateway/32") -and ($a.RemoteAddress -join ',') -in @($ubuntu,"$ubuntu/32") -and ($i.InterfaceAlias -join ',') -eq 'vEthernet (WSL (Hyper-V firewall))')
} else { Check 'Regla INT08 presente' $false }
$proxy = netsh interface portproxy show v4tov4
Check 'Portproxy restringido a interfaz WSL' ([bool]($proxy -match ('^\s*'+[regex]::Escape($gateway)+'\s+18001\s+127\.0\.0\.1\s+8000\s*$')))
foreach ($port in @(5433,5434,5435,5436,27018,8000,8443,8082,2223,18001)) {
    $listeners = @(Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue)
    $allowed = if ($port -eq 18001) { @($gateway) } else { @('127.0.0.1','::1') }
    $actual = @($listeners | Select-Object -ExpandProperty LocalAddress -Unique)
    Check "Puerto $port escucha restringida ($($actual -join ', '))" ($actual.Count -gt 0 -and @($actual | Where-Object { $_ -notin $allowed }).Count -eq 0)
}
Write-Host '===== PRUEBAS DE CONECTIVIDAD ====='
$out = wsl -d Ubuntu -- curl -sS --connect-timeout 3 --max-time 6 "http://${gateway}:18001/health"
$ok = $LASTEXITCODE -eq 0
Check 'Ubuntu accede al puente autorizado' ($ok -and ($out -join '') -match 'postgresql_distribuido')
Write-Host '===== RESULTADO ====='
Write-Host "Controles con observaciones: $fail"
Write-Host 'Solo lectura. No se modificaron reglas ni servicios.'
Write-Host 'No prueba bloqueo desde otro dispositivo ni todas las ACL de red.'
if ($fail -gt 0) { exit 1 }
