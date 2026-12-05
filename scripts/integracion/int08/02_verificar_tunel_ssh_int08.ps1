# INT08 P4 - Windows PowerShell 5.1. Independent SSH instance; no admin Windows needed.
$ErrorActionPreference = 'Stop'
$port = 2223
$local = 18000
$conf = '/etc/ssh/sshd_config_int08'
$pidfile = '/run/sshd-int08.pid'
$key = "$env:USERPROFILE\.ssh\int08_uaa_ed25519"
$expectedHost = 'SHA256:X8JuSxeHNtDLD0VLegQJVr1Rac6xNqnDApEfH4wU5M8'
$started = $false
$created = $false
$job = $null
$known = $null
$sshLog = $null
try {
    Write-Host '===== INT08 P4: TUNEL SSH (REVISION 3) ====='
    if (-not (Test-Path (Split-Path $key))) { New-Item -ItemType Directory -Path (Split-Path $key) | Out-Null }
    if (-not (Test-Path $key)) {
        if (Test-Path "$key.pub") { throw 'Existe una llave publica INT08 sin su privada. No se sobrescribira.' }
        Write-Host 'Crea una frase de proteccion nueva y escribela dos veces. No la compartas.'
        & ssh-keygen.exe -t ed25519 -C cafeterias-uaa-int08 -f $key
        if ($LASTEXITCODE -ne 0) { throw 'Generacion de llave INT08 fallida.' }
    }
    if (-not (Test-Path "$key.pub")) { throw 'Falta la llave publica INT08.' }
    $route = (wsl.exe -d Ubuntu -- ip -4 route show default) -join ' '
    if ($route -notmatch 'default via (\d+\.\d+\.\d+\.\d+)') { throw 'Gateway WSL no detectado.' }
    $dest = $Matches[1] + ':18001'
    $health = wsl.exe -d Ubuntu -- curl -fsS --max-time 5 "http://$dest/health"
    if ($LASTEXITCODE -ne 0 -or (($health -join '') | ConvertFrom-Json).estado -ne 'ok') { throw 'Puente TCP no disponible.' }
    foreach ($p in @($port,$local,18002)) {
        if (Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue) { throw "Puerto Windows $p ocupado; no se modificara." }
    }
    $listeners = wsl.exe -d Ubuntu -- ss -H -lnt
    if ($LASTEXITCODE -ne 0 -or ($listeners -match ':2223\s')) { throw 'Puerto Ubuntu 2223 ocupado o consulta fallida.' }
    wsl.exe -d Ubuntu -u root -- test -e $conf
    if ($LASTEXITCODE -eq 0) { throw 'Configuracion INT08 ya existe; no se sobrescribira.' }
    wsl.exe -d Ubuntu -u root -- test -e $pidfile
    if ($LASTEXITCODE -eq 0) { throw 'PID INT08 previo; revisar antes de continuar.' }
    $hostpub = (wsl.exe -d Ubuntu -- cat /etc/ssh/ssh_host_ed25519_key.pub) -join ''
    if ($LASTEXITCODE -ne 0 -or $hostpub -notmatch '^ssh-ed25519\s+\S+') { throw 'Llave publica del servidor no disponible.' }
    $fp = (wsl.exe -d Ubuntu -- ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub) -join ''
    if ($LASTEXITCODE -ne 0 -or ($fp -split '\s+')[1] -ne $expectedHost) { throw 'Huella del servidor distinta de P3.' }
    $known = [IO.Path]::GetTempFileName()
    Set-Content -LiteralPath $known -Encoding Ascii -Value ("[127.0.0.1]:$port " + (($hostpub -split '\s+')[0..1] -join ' '))
    $auth = '/home/vanessa/.ssh/authorized_keys_int08'
    $pub = (Get-Content -LiteralPath "$key.pub" -Raw).Trim()
    if ($pub -notmatch '^ssh-ed25519 [A-Za-z0-9+/=]+(?: [^\r\n]+)?$') { throw 'Formato de llave publica invalido.' }
    wsl.exe -d Ubuntu -- test -e $auth
    if ($LASTEXITCODE -eq 0) {
        $existing = (wsl.exe -d Ubuntu -- cat $auth) -join ''
        if ($LASTEXITCODE -ne 0 -or $existing.Trim() -ne $pub) { throw 'Archivo de autorizacion INT08 distinto. No se sobrescribira.' }
    } else {
        $pubPath = (wsl.exe -d Ubuntu -- wslpath -a ("$key.pub".Replace('\','/'))) -join ''
        if ($LASTEXITCODE -ne 0 -or -not $pubPath) { throw 'Ruta de llave publica invalida.' }
        wsl.exe -d Ubuntu -- install -m 600 -- $pubPath $auth
        if ($LASTEXITCODE -ne 0) { throw 'No se pudo instalar la llave publica INT08.' }
    }
    Write-Host 'Llave INT08 autorizada en archivo independiente. SEG09 intacta.'
    $config = @(
        "Port $port", 'ListenAddress 127.0.0.1', "PidFile $pidfile",
        'HostKey /etc/ssh/ssh_host_ed25519_key', 'PermitRootLogin no',
        'PubkeyAuthentication yes', 'PasswordAuthentication no', 'KbdInteractiveAuthentication no',
        'AuthenticationMethods publickey', 'AuthorizedKeysFile /home/vanessa/.ssh/authorized_keys_int08',
        'AllowUsers vanessa', 'AllowTcpForwarding local', "PermitOpen $dest", 'PermitListen none',
        'GatewayPorts no', 'X11Forwarding no', 'AllowAgentForwarding no', 'LogLevel VERBOSE', 'UsePAM yes'
    )
    # Local WSL owner invokes root for this independent configuration only.
    # Normalize separators before passing the Windows path through wsl.exe.
    $tmp = [IO.Path]::GetTempFileName()
    try {
        [IO.File]::WriteAllText($tmp, (($config -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false)))
        $winTmp = $tmp.Replace('\', '/')
        $linuxTmp = (wsl.exe -d Ubuntu -- wslpath -a $winTmp) -join ''
        if ($LASTEXITCODE -ne 0 -or -not $linuxTmp) { throw 'No se pudo convertir ruta temporal.' }
        wsl.exe -d Ubuntu -- test -f $linuxTmp
        if ($LASTEXITCODE -ne 0) { throw 'Archivo temporal no accesible desde WSL.' }
        wsl.exe -d Ubuntu -u root -- install -m 600 -o root -g root -- $linuxTmp $conf
        if ($LASTEXITCODE -ne 0) { throw 'No se pudo instalar configuracion INT08.' }
        $created = $true
    } finally { Remove-Item -LiteralPath $tmp -ErrorAction SilentlyContinue }
    wsl.exe -d Ubuntu -u root -- /usr/sbin/sshd -t -f $conf
    if ($LASTEXITCODE -ne 0) { throw 'Configuracion SSH invalida.' }
    wsl.exe -d Ubuntu -u root -- /usr/sbin/sshd -f $conf
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo iniciar instancia INT08.' }
    $started = $true
    Write-Host "SSH INT08: 127.0.0.1:$port | PermitOpen $dest"
    Write-Host "Huella servidor: $expectedHost"
    # A single SSH session checks allowed and forbidden forwarding, then exits.
    # curl tests run in a background PowerShell job while SSH runs in foreground for passphrase input.
    $job = Start-Job -ArgumentList $local -ScriptBlock {
        param($p)
        $ok = $false; $msg = ''
        for ($i=0; $i -lt 90; $i++) {
            $msg = & curl.exe -fsS --connect-timeout 1 --max-time 2 "http://127.0.0.1:$p/health" 2>$null
            if ($LASTEXITCODE -eq 0) { $ok = $true; break }
            Start-Sleep -Seconds 1
        }
        $deny = $false
        if ($ok) {
            & curl.exe -fsS --connect-timeout 2 --max-time 4 'http://127.0.0.1:18002/health' 2>$null | Out-Null
            $deny = ($LASTEXITCODE -ne 0)
        }
        [pscustomobject]@{Allowed=$ok; Denied=$deny; Health=($msg -join '')}
    }
    Write-Host 'Introduce la frase de la llave SSH si se solicita. Espera a que termine la sesion.'
    $sshLog = [IO.Path]::GetTempFileName()
    & ssh.exe -E $sshLog -v -p $port -i $key -o IdentitiesOnly=yes -o PreferredAuthentications=publickey -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no -o StrictHostKeyChecking=yes -o "UserKnownHostsFile=$known" -o GlobalKnownHostsFile=NUL -o HostKeyAlgorithms=ssh-ed25519 -o ExitOnForwardFailure=yes -o ConnectTimeout=5 -L "127.0.0.1:${local}:$dest" -L "127.0.0.1:18002:$($dest.Split(':')[0]):8000" vanessa@127.0.0.1 'sleep 30'
    if ($LASTEXITCODE -ne 0) { throw 'Sesion SSH fallida.' }
    $r = Receive-Job -Job $job -Wait
    $denial = Select-String -LiteralPath $sshLog -Pattern 'administratively prohibited' -Quiet
    if (-not $denial -or -not $r.Allowed -or -not $r.Denied -or ($r.Health | ConvertFrom-Json).modo -ne 'postgresql_distribuido') { throw 'Validacion del tunel incompleta.' }
    Write-Host "FastAPI por tunel: $($r.Health)"
    Write-Host 'Destino permitido: OK'
    Write-Host 'Destino no autorizado: rechazado (administratively prohibited).'
    Write-Host 'RESULTADO: TUNEL AUTORIZADO OK. SESION DE PRUEBA CERRADA.' -ForegroundColor Green
    Write-Host 'Instancia SSH INT08 permanece activa. SEG09 y puerto 22 intactos.'
} catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    if ($started) {
        $pidText = (wsl.exe -d Ubuntu -u root -- cat $pidfile) -join ''
        if ($pidText -match '^\d+$') { wsl.exe -d Ubuntu -u root -- kill -TERM $pidText }
    }
    if ($created) { wsl.exe -d Ubuntu -u root -- rm -f -- $conf }
    exit 1
} finally {
    if ($job) { Stop-Job $job -ErrorAction SilentlyContinue; Remove-Job $job -Force -ErrorAction SilentlyContinue }
    if ($sshLog) { Remove-Item -LiteralPath $sshLog -ErrorAction SilentlyContinue }
    if ($known) { Remove-Item -LiteralPath $known -ErrorAction SilentlyContinue }
}
