# INT07/INT08: reuse the validated host security configuration.
function Test-Int07SeguridadPrevia {
    param($Config)
    foreach ($rel in @('backend/generated/tls/localhost-cert.pem','backend/generated/tls/localhost-key.pem','backend/generated/int08/mongodb/ca.crt')) {
        if (-not (Test-Path -LiteralPath (Join-Path $Config.Raiz $rel) -PathType Leaf)) { throw "Material TLS local faltante: $rel" }
    }
    $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2 (Join-Path $Config.Raiz 'backend/generated/tls/localhost-cert.pem')
    if ($cert.NotAfter -le (Get-Date) -or $cert.NotBefore -gt (Get-Date)) { throw 'Certificado HTTPS fuera de vigencia.' }
    if (-not (Test-Path "Cert:\CurrentUser\Root\$($cert.Thumbprint)") -and -not (Test-Path "Cert:\LocalMachine\Root\$($cert.Thumbprint)")) { throw 'Certificado local no confiado; revisar SEG-08, no omitir validacion.' }
    $argsMongo = @(& docker inspect --format '{{json .Args}}' cafeterias-analitica-mongodb-1 2>$null)
    if ($LASTEXITCODE -ne 0 -or ($argsMongo -join '') -notmatch '"requireTLS"') { throw 'MongoDB no conserva requireTLS. No se recreara.' }
    Test-Int07PuenteSsh -SoloDiagnostico
}
function Test-Int07PuenteSsh {
    param([switch]$SoloDiagnostico,[switch]$SoloLectura)
    $route = (wsl.exe -d Ubuntu -- ip -4 route show default) -join ' '
    if ($LASTEXITCODE -ne 0 -or $route -notmatch 'default via (\d+\.\d+\.\d+\.\d+)') { throw 'Gateway WSL no disponible.' }
    $gateway = $Matches[1]
    $eth = (wsl.exe -d Ubuntu -- ip -4 -o addr show dev eth0) -join ' '
    if ($LASTEXITCODE -ne 0 -or $eth -notmatch 'inet (\d+\.\d+\.\d+\.\d+)/') { throw 'IPv4 WSL no disponible.' }
    $ipUbuntu = $Matches[1]
    $iface = @(Get-NetIPAddress -AddressFamily IPv4 -IPAddress $gateway | Where-Object InterfaceAlias -like 'vEthernet*WSL*')
    if ($iface.Count -ne 1) { throw 'Interfaz virtual WSL no confirmada.' }
    $conf = '/etc/ssh/sshd_config_int08'
    $sshd = @(wsl.exe -d Ubuntu -u root -- /usr/sbin/sshd -T -f $conf)
    if ($LASTEXITCODE -ne 0) { throw 'Configuracion SSH INT08 no disponible.' }
    foreach ($setting in @('port 2223','listenaddress 127.0.0.1:2223','permitrootlogin no','pubkeyauthentication yes','passwordauthentication no','kbdinteractiveauthentication no','authenticationmethods publickey','allowtcpforwarding local',"permitopen ${gateway}:18001",'permitlisten none','x11forwarding no','allowagentforwarding no')) {
        if ($sshd -notcontains $setting) { throw "SSH INT08 no coincide: $setting. Revisar configuracion; no se sobrescribira." }
    }
    $proxy = @(netsh interface portproxy show v4tov4)
    $entries = @($proxy | Where-Object { $_ -match '^\s*\S+\s+18001\s+\S+\s+\d+\s*$' })
    $expected = '^\s*' + [regex]::Escape($gateway) + '\s+18001\s+127\.0\.0\.1\s+8000\s*$'
    if ($LASTEXITCODE -ne 0 -or $entries.Count -ne 1 -or $entries[0] -notmatch $expected) { throw 'Puente WSL existente no coincide. Revisar IP; no se abrira otro puerto.' }
    $regla = Get-NetFirewallRule -Name 'INT08-WSL-FastAPI' -ErrorAction Stop
    $af = $regla | Get-NetFirewallAddressFilter
    $pf = $regla | Get-NetFirewallPortFilter
    $inf = $regla | Get-NetFirewallInterfaceFilter
    if ($regla.Enabled -ne 'True' -or $regla.Direction -ne 'Inbound' -or $regla.Action -ne 'Allow' -or @($af.LocalAddress).Count -ne 1 -or @($af.RemoteAddress).Count -ne 1 -or $af.LocalAddress -ne $gateway -or $af.RemoteAddress -ne $ipUbuntu -or $pf.LocalPort -ne '18001' -or $pf.Protocol -notin @('TCP',6) -or @($inf.InterfaceAlias).Count -ne 1 -or $inf.InterfaceAlias -ne $iface[0].InterfaceAlias) { throw 'Regla INT08 no coincide con WSL actual; no se modificara.' }
    if (@(Get-NetFirewallProfile | Where-Object { $_.Enabled -ne 'True' -or $_.DefaultInboundAction -eq 'Allow' }).Count -gt 0) { throw 'Firewall no cumple politica restrictiva.' }
    if ($SoloDiagnostico) { Write-Host '[OK] Configuracion persistente SSH, firewall y puente WSL'; return }
    $listeners = @(wsl.exe -d Ubuntu -- ss -H -lnt)
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo consultar escucha WSL.' }
    if (-not ($listeners -match '127\.0\.0\.1:2223\s')) {
        if ($SoloLectura -or ($listeners -match ':2223\s')) { throw 'SSH INT08 no disponible o puerto ocupado.' }
        wsl.exe -d Ubuntu -u root -- /usr/sbin/sshd -t -f $conf
        if ($LASTEXITCODE -ne 0) { throw 'Configuracion SSH invalida.' }
        wsl.exe -d Ubuntu -u root -- /usr/sbin/sshd -f $conf
        if ($LASTEXITCODE -ne 0) { throw 'No se pudo reactivar SSH INT08.' }
        Write-Host '[INICIADO] SSH INT08 persistente; se conserva al detener aplicaciones.'
    }
    $h = wsl.exe -d Ubuntu -- curl -fsS --max-time 6 "http://${gateway}:18001/health"
    if ($LASTEXITCODE -ne 0 -or (($h -join '') | ConvertFrom-Json).modo -ne 'postgresql_distribuido') { throw 'Puente WSL no disponible.' }
    Write-Host '[OK] Puente WSL y SSH local; no acredita autenticacion nueva.'
}
function Start-Int07PuenteApi {
    param($Config,$Estado,[string]$RutaEstado,[int]$Espera)
    $url = 'http://127.0.0.1:8000'
    if (@(Get-Int07Escuchas 8000).Count -eq 0) {
        $apiScript = Join-Path $PSScriptRoot 'iniciar_api_int07.py'
        $argsProceso = @(('"' + $apiScript + '"'),'--env-file',('"' + (Resolve-Path -LiteralPath $Config.EnvApi).Path + '"'),'--port','8000')
        $registro = Start-Int07Proceso -Servicio 'FastAPI-Puente' -Ejecutable $Config.Python -Argumentos $argsProceso -Carpeta $Config.Raiz -Puerto 8000 -UrlApi $url -Estado $Estado -RutaEstado $RutaEstado
        $prueba = Wait-Int07Servicio -Segundos $Espera -Prueba {
            if (-not (Test-Int07ProcesoRegistrado $registro)) { throw 'API puente termino.' }
            if (-not (Test-Int07PuertoGestionado 8000 $registro)) { return [pscustomobject]@{Disponible=$false;Detalle='Esperando puente'} }
            Test-Int07ApiDistribuida -Url $url -SinFlutter
        }
    } else { $prueba = Test-Int07ApiDistribuida -Url $url -SinFlutter }
    if (-not $prueba.Disponible) { throw 'API HTTP del puente no confirmada.' }
    if (@(Get-Int07Escuchas 8000 | Where-Object LocalAddress -notin @('127.0.0.1','::1')).Count -gt 0) { throw 'API puente escucha fuera de loopback.' }
    Write-Host '[OK] FastAPI HTTP restringida para puente WSL.'
}
