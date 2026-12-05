# INT08 P7 - IDS offline sobre conexiones reales y controladas a FastAPI.
# No modifica reglas de red, servicios ni bases. No usa captura de payload HTTP.
$ErrorActionPreference = 'Stop'
Write-Host '===== INT08 P7: IDS SURICATA (REVISION 2) ====='
$work = Join-Path ([IO.Path]::GetTempPath()) ('int08-ids-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
try {
    $image = docker image inspect jasonish/suricata:7.0 --format '{{.Id}}'
    if ($LASTEXITCODE -ne 0 -or -not $image) { throw 'Imagen Suricata no disponible.' }
    Write-Host "Imagen local: $image"
    $python = @'
import base64, json, pathlib, socket, subprocess, tempfile, time, signal

def source_port():
    with socket.socket() as s:
        s.bind(('0.0.0.0', 0))
        return s.getsockname()[1]

route = subprocess.check_output(['ip','-4','route','show','default'], text=True).splitlines()[0].split()
gateway, iface = route[route.index('via')+1], route[route.index('dev')+1]
positive, negative = source_port(), source_port()
while negative == positive:
    negative = source_port()
with tempfile.TemporaryDirectory(prefix='int08-ids-') as tmp:
    pcap = pathlib.Path(tmp) / 'syn.pcap'
    # SYN only, no ACK; restrict to two test source ports and real bridge.
    filt = f'dst host {gateway} and tcp dst port 18001 and (tcp src port {positive} or tcp src port {negative}) and (tcp[13] & 0x12 = 0x02)'
    capture = subprocess.Popen(['tcpdump','-i',iface,'-nn','-s','96','-U','-w',str(pcap),'-c','2',filt], stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    try:
        time.sleep(2)
        if capture.poll() is not None:
            raise RuntimeError('tcpdump no inicio')
        codes = []
        for port in (positive, negative):
            code = subprocess.check_output(['curl','--noproxy','*','--local-port',str(port),'-sS','-o','/dev/null','-w','%{http_code}','--connect-timeout','3','--max-time','5',f'http://{gateway}:18001/health'], text=True)
            codes.append(code)
        _, err = capture.communicate(timeout=12)
        if capture.returncode or codes != ['200','200']:
            raise RuntimeError('Captura o HTTP no satisfactorios')
        print(json.dumps({'gateway':gateway,'iface':iface,'positive':positive,'negative':negative,'http':codes,'pcap':base64.b64encode(pcap.read_bytes()).decode('ascii')}))
    finally:
        if capture.poll() is None:
            capture.send_signal(signal.SIGINT)
            try:
                capture.communicate(timeout=5)
            except subprocess.TimeoutExpired:
                capture.kill(); capture.communicate()
'@
    $raw = ($python -replace "`r", '') | wsl.exe -d Ubuntu -u root -- python3 -
    if ($LASTEXITCODE -ne 0) { throw 'No se completo la captura controlada.' }
    $data = ($raw -join "`n") | ConvertFrom-Json
    if ($data.http.Count -ne 2 -or @($data.http | Where-Object { $_ -ne '200' }).Count -ne 0) { throw 'HTTP no satisfactorio.' }
    [IO.File]::WriteAllBytes((Join-Path $work 'syn.pcap'), [Convert]::FromBase64String($data.pcap))
    Write-Host "Interfaz: $($data.iface) | Destino: $($data.gateway):18001"
    Write-Host "HTTP positivo: 200 | HTTP control negativo: 200"
    Write-Host "Puerto origen positivo: $($data.positive) | Control: $($data.negative)"
    $rule = 'alert tcp any ' + $data.positive + ' -> ' + $data.gateway + ' 18001 (msg:"INT08 conexion TCP de prueba"; flags:S; flow:stateless; sid:1000081; rev:1;)'
    Set-Content -LiteralPath (Join-Path $work 'int08.rules') -Value $rule -Encoding Ascii
    $mount = "type=bind,source=$work,target=/int08"
    # Offline: root inside disposable container, only DAC_OVERRIDE for file access.
    # No network, no privileged mode, no host service mounts.
    docker run --rm --network none --user 0:0 --cap-drop ALL --cap-add DAC_OVERRIDE --security-opt no-new-privileges --mount $mount --entrypoint suricata $image -c /etc/suricata/suricata.yaml -T -S /int08/int08.rules -l /int08
    if ($LASTEXITCODE -ne 0) { throw 'Regla IDS no validada.' }
    # Ignore checksum offloading artifacts in this offline header-only test.
    docker run --rm --network none --user 0:0 --cap-drop ALL --cap-add DAC_OVERRIDE --security-opt no-new-privileges --mount $mount --entrypoint suricata $image -c /etc/suricata/suricata.yaml -r /int08/syn.pcap -S /int08/int08.rules -l /int08 --runmode single -k none
    if ($LASTEXITCODE -ne 0) { throw 'Analisis offline no completado.' }
    $eve = Join-Path $work 'eve.json'
    if (-not (Test-Path $eve)) { throw 'No se encontro eve.json.' }
    $alerts = @(Get-Content -LiteralPath $eve | ForEach-Object { $_ | ConvertFrom-Json } | Where-Object { $_.event_type -eq 'alert' -and $_.alert.signature_id -eq 1000081 })
    $pos = @($alerts | Where-Object { $_.src_port -eq $data.positive -and $_.dest_port -eq 18001 -and $_.dest_ip -eq $data.gateway })
    $neg = @($alerts | Where-Object { $_.src_port -eq $data.negative })
    Write-Host "Alertas esperadas: $($pos.Count) | Alertas control negativo: $($neg.Count)"
    if ($pos.Count -lt 1 -or $neg.Count -ne 0 -or $alerts.Count -ne $pos.Count) { throw 'Resultados IDS no satisfactorios.' }
    $pos | Select-Object timestamp,src_ip,src_port,dest_ip,dest_port,@{n='sid';e={$_.alert.signature_id}},@{n='alerta';e={$_.alert.signature}} | Format-List
    Write-Host 'RESULTADO: IDS OFFLINE SOBRE TRAFICO REAL OK.' -ForegroundColor Green
    Write-Host 'Regla de prueba deliberada; no acredita ataque real, IDS continuo, IPS ni NFLOG.'
    Write-Host 'Checksum desactivado solo en analisis offline por posible offloading. Sin cambios de infraestructura.'
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
