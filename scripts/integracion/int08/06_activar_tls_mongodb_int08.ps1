$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$python = Join-Path $root '.venv/Scripts/python.exe'
if (!(Test-Path $python)) { throw 'No se encuentra .venv.' }
$env:INT08_REPO_ROOT = $root
@'
import os, json, pathlib, subprocess, hashlib, datetime, time, ipaddress
from cryptography import x509
from cryptography.x509.oid import NameOID, ExtendedKeyUsageOID
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from pymongo import MongoClient

root=pathlib.Path(os.environ['INT08_REPO_ROOT'])
base=root/'backend'/'mongodb'
certdir=root/'backend'/'generated'/'int08'/'mongodb'
ca=certdir/'ca.crt'; pem=certdir/'server.pem'
overlay=base/'compose.int08.tls.yaml'
container='cafeterias-analitica-mongodb-1'
compose=['compose','--project-directory',str(base),'-p','cafeterias-analitica','-f',str(base/'compose.yaml')]
expected_volume='cafeterias-analitica_mongo_datos_analiticos'

def run(*args):
    p=subprocess.run(['docker',*args],capture_output=True,text=True,encoding='utf-8',errors='replace')
    if p.returncode: raise RuntimeError('Docker: '+ ' '.join(args[:2])+' codigo '+str(p.returncode))
    return p.stdout.strip()

def inspect(): return json.loads(run('inspect',container))[0]
def volume(i): return next(m['Name'] for m in i['Mounts'] if m['Destination']=='/data/db' and m['Type']=='volume')
def client(user,password,db,tls=False):
    opts=dict(username=user,password=password,authSource=db,serverSelectionTimeoutMS=4000,connectTimeoutMS=4000,tls=tls)
    if tls: opts['tlsCAFile']=str(ca)
    return MongoClient('127.0.0.1',27018,**opts)
def snapshot(c):
    out=[]
    for name in c.list_database_names():
        if name in ('admin','local','config'): continue
        db=c[name]
        for item in db.list_collections():
            n=item['name']
            if n.startswith('system.') or item['type']!='collection': continue
            coll=db[n]; out.append(dict(base=name,coleccion=n,documentos=coll.count_documents({}),indices=len(list(coll.list_indexes()))))
    return sorted(out,key=lambda x:(x['base'],x['coleccion']))
def generate():
    if certdir.exists(): raise RuntimeError('Directorio criptografico ya existe: no se sobrescribe.')
    certdir.mkdir(parents=True)
    now=datetime.datetime.now(datetime.timezone.utc)
    def key(): return rsa.generate_private_key(public_exponent=65537,key_size=3072)
    def name(cn): return x509.Name([x509.NameAttribute(NameOID.COMMON_NAME,cn)])
    def builder(subject,issuer,pub): return x509.CertificateBuilder().subject_name(subject).issuer_name(issuer).public_key(pub).serial_number(x509.random_serial_number()).not_valid_before(now-datetime.timedelta(minutes=5)).not_valid_after(now+datetime.timedelta(days=30))
    k=key(); n=name('Cafeterias UAA INT08 MongoDB local CA')
    cac=builder(n,n,k.public_key()).add_extension(x509.BasicConstraints(ca=True,path_length=0),critical=True).add_extension(x509.KeyUsage(False,False,False,False,False,True,True,False,False),critical=True).sign(k,hashes.SHA256())
    sk=key(); sc=builder(name('localhost'),n,sk.public_key()).add_extension(x509.BasicConstraints(ca=False,path_length=None),critical=True).add_extension(x509.SubjectAlternativeName([x509.DNSName('localhost'),x509.DNSName('mongodb'),x509.IPAddress(ipaddress.ip_address('127.0.0.1'))]),critical=False).add_extension(x509.ExtendedKeyUsage([ExtendedKeyUsageOID.SERVER_AUTH,ExtendedKeyUsageOID.CLIENT_AUTH]),critical=False).sign(k,hashes.SHA256())
    ca.write_bytes(cac.public_bytes(serialization.Encoding.PEM))
    pem.write_bytes(sc.public_bytes(serialization.Encoding.PEM)+sk.private_bytes(serialization.Encoding.PEM,serialization.PrivateFormat.PKCS8,serialization.NoEncryption()))
    # CA private key is intentionally not persisted; renew by generating a new local CA.

changed=False
try:
    print('===== INT08 P5: MONGODB TLS TRANSICION =====',flush=True)
    i=inspect(); assert i['State']['Running'] and volume(i)==expected_volume,'Contenedor/volumen inesperado'
    assert not overlay.exists() and not certdir.exists(),'Configuracion INT08 existente: no sobrescribir'
    assert (base/'.env').is_file(),'Falta .env MongoDB'
    secrets=dict(x.split('=',1) for x in i['Config']['Env'] if '=' in x)
    user=secrets['MONGO_INITDB_ROOT_USERNAME']; password=secrets['MONGO_INITDB_ROOT_PASSWORD']
    appuser=secrets['MONGO_APP_USER']; apppass=secrets['MONGO_APP_PASSWORD']; appdb='cafeterias_uaa_analitica'
    folders=pathlib.Path.home()/'Respaldos_CafeteriasUAA'/'INT08'
    candidates=sorted((p for p in folders.iterdir() if (p/'mongodb.archive.gz').is_file() and (p/'mongodb.sha256').is_file() and (p/'linea_base.json').is_file()),reverse=True)
    assert candidates,'No hay respaldo completo'; backup=candidates[0]
    with (backup/'mongodb.archive.gz').open('rb') as f: digest=hashlib.file_digest(f,'sha256').hexdigest()
    assert digest==(backup/'mongodb.sha256').read_text().split()[0],'Hash respaldo no coincide'
    print('Respaldo SHA256: OK',flush=True)
    with client(user,password,'admin') as c:
        opts=c.admin.command('getCmdLineOpts')['parsed']; assert not opts.get('net',{}).get('tls',{}),'MongoDB ya tiene TLS: detener'
        baseline=snapshot(c)
    expected=sorted(json.loads((backup/'linea_base.json').read_text(encoding='utf-8')),key=lambda x:(x['base'],x['coleccion']))
    assert baseline==expected,'Datos cambiaron desde respaldo; no se modifica MongoDB'
    with client(appuser,apppass,appdb) as c: c[appdb]['eventos_consulta'].find_one({}, {'_id':1})
    print('Linea base y cliente analitico: OK',flush=True)
    for p in (ca,pem):
        if subprocess.run(['git','-C',str(root),'check-ignore','-q',str(p)]).returncode: raise RuntimeError('Material criptografico no excluido de Git')
    run(*compose,'config','--quiet')
    generate()
    overlay.write_text('''# INT08: transitional TLS; legacy clients still supported.\nservices:\n  mongodb:\n    command: ["mongod", "--tlsMode", "preferTLS", "--tlsCertificateKeyFile", "/run/int08-tls/server.pem", "--tlsCAFile", "/run/int08-tls/ca.crt", "--tlsAllowConnectionsWithoutCertificates"]\n    volumes:\n      - ../generated/int08/mongodb:/run/int08-tls:ro\n''',encoding='ascii')
    tlscompose=compose+['-f',str(overlay)]
    run(*tlscompose,'config','--quiet')
    print('Recreando solo MongoDB, preservando volumen...',flush=True)
    changed=True
    run(*tlscompose,'up','-d','--no-deps','--force-recreate','--pull','never','mongodb')
    for attempt in range(15):
        try:
            with client(user,password,'admin',True) as c: c.admin.command('ping')
            break
        except Exception:
            if attempt==14: raise RuntimeError('MongoDB TLS no disponible')
            time.sleep(2)
    assert volume(inspect())==expected_volume,'Volumen inesperado tras recreacion'
    with client(user,password,'admin',True) as c:
        opts=c.admin.command('getCmdLineOpts')['parsed']; assert opts['net']['tls']['mode']=='preferTLS','Modo TLS inesperado'
        assert opts['security']['authorization']=='enabled','Autenticacion no habilitada'
        assert snapshot(c)==baseline,'Inventario distinto'
    with client(appuser,apppass,appdb,True) as c: assert c[appdb]['eventos_consulta'].find_one({}, {'_id':1}),'Coleccion analitica vacia'
    with client(appuser,apppass,appdb) as c: assert c[appdb]['eventos_consulta'].find_one({}, {'_id':1}),'Cliente anterior no funciona'
    print('TLS con CA y verificacion de identidad: OK')
    print('Autenticacion y lectura analitica TLS: OK')
    print('Compatibilidad cliente anterior sin TLS: OK (transitoria)')
    print('Volumen, conteos e indices: iguales a linea base')
    print('RESULTADO: TLS MONGODB OPERATIVO EN preferTLS. requireTLS PENDIENTE.')
except Exception as e:
    print('ERROR:',str(e) if isinstance(e,(RuntimeError,AssertionError)) else type(e).__name__,flush=True)
    if changed:
        try:
            run(*compose,'up','-d','--no-deps','--force-recreate','--pull','never','mongodb')
            for attempt in range(15):
                try:
                    with client(user,password,'admin') as c: c.admin.command('ping')
                    break
                except Exception:
                    if attempt==14: raise RuntimeError('Servicio original no responde')
                    time.sleep(2)
            print('Reversion al Compose original: conexion OK. Archivos TLS conservados para diagnostico.')
        except Exception: print('Reversion no verificada: revisar MongoDB antes de continuar.')
    raise SystemExit(1)
'@ | & $python -
if ($LASTEXITCODE -ne 0) { throw 'Activacion transitoria MongoDB no completada.' }
