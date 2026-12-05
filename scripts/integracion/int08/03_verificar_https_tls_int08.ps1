# INT-08 P5: HTTPS local con persistencia distribuida. No modifica confianza Windows.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$python = Join-Path $root '.venv\Scripts\python.exe'
$backend = Join-Path $root 'backend'
$cert = Join-Path $backend 'generated\tls\localhost-cert.pem'
$key = Join-Path $backend 'generated\tls\localhost-key.pem'
$envfile = Join-Path $backend '.env.int04'
$proc = $null
try {
    Write-Host '===== INT08 P5: HTTPS DISTRIBUIDO ====='
    foreach ($p in @($python,$envfile)) { if (!(Test-Path $p)) { throw "Archivo requerido ausente: $p" } }
    $baseline = Invoke-RestMethod 'http://127.0.0.1:8000/health' -TimeoutSec 5
    if ($baseline.modo -ne 'postgresql_distribuido') { throw 'FastAPI original no esta en modo distribuido.' }
    if ((Test-Path $cert) -ne (Test-Path $key)) { throw 'Par TLS incompleto; no se sobrescribe.' }
    if (!(Test-Path $cert)) {
        Push-Location $backend
        try { & $python scripts/generar_certificado_tls.py; if ($LASTEXITCODE -ne 0) { throw 'Generador TLS fallo.' } } finally { Pop-Location }
    }
    foreach ($p in @($cert,$key)) {
        & git -C $root check-ignore --quiet -- $p
        if ($LASTEXITCODE -ne 0) { throw 'Material TLS no excluido por Git.' }
    }
    $inspect = @'
import sys, ssl
from datetime import datetime, timezone
from cryptography import x509
from cryptography.hazmat.primitives import serialization
from pathlib import Path
c=x509.load_pem_x509_certificate(Path(sys.argv[1]).read_bytes())
k=serialization.load_pem_private_key(Path(sys.argv[2]).read_bytes(),password=None)
assert c.not_valid_before_utc <= datetime.now(timezone.utc) < c.not_valid_after_utc, 'Certificado fuera de vigencia'
assert c.public_key().public_numbers()==k.public_key().public_numbers(), 'Llave no corresponde'
ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); ctx.load_cert_chain(sys.argv[1],sys.argv[2])
print('Certificado vigente y llave correspondiente. Vence UTC:',c.not_valid_after_utc)
'@
    & $python -c $inspect $cert $key
    if ($LASTEXITCODE -ne 0) { throw 'Validacion del certificado fallo. No se sobrescribe.' }
    if (Get-NetTCPConnection -LocalPort 8443 -State Listen -ErrorAction SilentlyContinue) { throw 'Puerto 8443 ocupado; no se detiene ningun proceso.' }
    $env:PYTHONPATH = Join-Path $backend 'src'
    $env:CAFETERIAS_CORS_ORIGINS = 'http://localhost:8081,http://localhost:8082'
    $argsLine = '-m uvicorn cafeterias_api.main:app --env-file "{0}" --host 127.0.0.1 --port 8443 --ssl-keyfile "{1}" --ssl-certfile "{2}"' -f $envfile,$key,$cert
    $proc = Start-Process -FilePath $python -ArgumentList $argsLine -WorkingDirectory $root -PassThru
    $verify = @'
import sys, ssl, socket, json, urllib.request, urllib.error, time
ctx=ssl.create_default_context(cafile=sys.argv[1]); base='https://127.0.0.1:8443'
for i in range(30):
    try:
        with urllib.request.urlopen(base+'/health',context=ctx,timeout=2) as r: health=json.load(r)
        break
    except (OSError, urllib.error.URLError): time.sleep(1)
else: raise RuntimeError('HTTPS no disponible')
assert health['modo']=='postgresql_distribuido',health
print('HTTPS /health:',json.dumps(health,ensure_ascii=True))
with urllib.request.urlopen(base+'/ready',context=ctx,timeout=15) as r:
    print('HTTPS /ready:',r.status); assert r.status==200
with socket.create_connection(('127.0.0.1',8443),timeout=5) as s:
    with ctx.wrap_socket(s,server_hostname='localhost') as t: print('TLS:',t.version(),t.cipher()[0])
for origin,expected in [('http://localhost:8082',200),('http://localhost:9090',400)]:
    req=urllib.request.Request(base+'/health',method='OPTIONS',headers={'Origin':origin,'Access-Control-Request-Method':'GET','Access-Control-Request-Headers':'authorization'})
    try:
        with urllib.request.urlopen(req,context=ctx,timeout=5) as r: code=r.status; allow=r.headers.get('Access-Control-Allow-Origin')
    except urllib.error.HTTPError as e: code=e.code; allow=e.headers.get('Access-Control-Allow-Origin')
    assert code==expected and (allow==origin if expected==200 else allow is None),(origin,code,allow)
    print('CORS',origin,code,'OK')
try:
    with socket.create_connection(('127.0.0.1',8443),timeout=5) as s:
        with ctx.wrap_socket(s,server_hostname='incorrecto.invalid'): pass
except ssl.SSLCertVerificationError: print('Identidad incorrecta: rechazada')
else: raise RuntimeError('Identidad incorrecta aceptada')
print('RESULTADO: HTTPS DISTRIBUIDO OK')
'@
    & $python -c $verify $cert
    if ($LASTEXITCODE -ne 0) { throw 'Prueba HTTPS fallo.' }
    Write-Host "Uvicorn HTTPS iniciado. PID inicial: $($proc.Id). Flutter HTTPS pendiente."
    Write-Host 'HTTP 8000 y SSH no modificados. No se instalo confianza en Windows.'
} catch {
    if ($proc -and !( $proc.HasExited )) { Stop-Process -Id $proc.Id -ErrorAction SilentlyContinue }
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
