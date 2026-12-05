$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$python = Join-Path $root '.venv/Scripts/python.exe'
if (!(Test-Path $python)) { throw 'No se encuentra .venv.' }
$env:INT08_REPO_ROOT = $root
$env:PYTHONPATH = Join-Path $root 'backend/src'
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
from urllib.parse import urlencode
import sys, importlib
from pymongo.errors import ServerSelectionTimeoutError
from cafeterias_api.repositories.mongodb import RepositorioEventosMongo
sys.path.insert(0,str(root/'backend/scripts'))
files=[root/'backend/scripts/probar_conexion_mongodb.py',root/'backend/scripts/ejecutar_analitica_mongodb.py']
originals={}; old_overlay=None; changed=False

def verify_repo():
    import ejecutar_analitica_mongodb as a
    import probar_conexion_mongodb as b
    importlib.reload(b); importlib.reload(a)
    repo=RepositorioEventosMongo(a.obtener_uri_local())
    try:
        repo.verificar_conexion(); n=repo.contar_eventos()
        assert n==100000 and sum(x['total'] for x in repo.eventos_por_tipo())==n
        assert sum(x['total'] for x in repo.resultados_por_campus())==n
        assert repo.duracion_promedio_por_tipo()
    finally: repo.cerrar()

def wait_tls():
    for attempt in range(15):
        try:
            with client(user,password,'admin',True) as c: c.admin.command('ping')
            return
        except Exception:
            if attempt==14: raise RuntimeError('MongoDB TLS no disponible')
            time.sleep(2)

def recreate():
    run(*compose,'-f',str(overlay),'config','--quiet')
    run(*compose,'-f',str(overlay),'up','-d','--no-deps','--force-recreate','--pull','never','mongodb')
    wait_tls()

try:
    print('===== INT08 P5: MONGODB requireTLS =====',flush=True)
    i=inspect(); assert i['State']['Running'] and volume(i)==expected_volume
    secrets=dict(x.split('=',1) for x in i['Config']['Env'] if '=' in x)
    user=secrets['MONGO_INITDB_ROOT_USERNAME']; password=secrets['MONGO_INITDB_ROOT_PASSWORD']
    assert ca.is_file() and overlay.is_file()
    with client(user,password,'admin',True) as c:
        assert c.admin.command('getCmdLineOpts')['parsed']['net']['tls']['mode']=='preferTLS'
        baseline=snapshot(c)
    folders=pathlib.Path.home()/'Respaldos_CafeteriasUAA'/'INT08'
    backup=sorted((x for x in folders.iterdir() if all((x/n).is_file() for n in ('mongodb.archive.gz','mongodb.sha256','linea_base.json'))),reverse=True)[0]
    with (backup/'mongodb.archive.gz').open('rb') as f: digest=hashlib.file_digest(f,'sha256').hexdigest()
    assert digest==(backup/'mongodb.sha256').read_text().split()[0]
    assert baseline==sorted(json.loads((backup/'linea_base.json').read_text(encoding='utf-8')),key=lambda x:(x['base'],x['coleccion']))
    print('Respaldo y linea base: OK',flush=True)
    # Require exact original source patterns; never overwrite unexpected edits.
    a,b=files
    sa=a.read_text(encoding='utf-8'); sb=b.read_text(encoding='utf-8')
    anchor='    repositorio = RepositorioEventosMongo(uri)'
    assert sa.count(anchor)==1 and sb.count('"?authSource=cafeterias_uaa_analitica"')==1
    helper='def aplicar_tls_local(uri: str) -> str:\n    """Use INT08 local CA when present; legacy isolated labs remain usable."""\n    from urllib.parse import urlencode\n\n    ca = Path(__file__).resolve().parents[1] / "generated/int08/mongodb/ca.crt"\n    if ca.is_file():\n        return uri + "&" + urlencode({"tls": "true", "tlsCAFile": str(ca)})\n    return uri\n\n\n'
    assert 'def aplicar_tls_local(' not in sa and sa.count('def main() -> None:')==1
    na=sa.replace('def main() -> None:',helper+'def main() -> None:').replace(anchor,'    repositorio = RepositorioEventosMongo(aplicar_tls_local(uri))')
    assert sb.count('from probar_conexion_mongodb import cargar_variables_locales')==1
    nb=sb.replace('from probar_conexion_mongodb import cargar_variables_locales','from probar_conexion_mongodb import aplicar_tls_local, cargar_variables_locales').replace('    return (\n        f"mongodb://','    uri = (\n        f"mongodb://',1)
    assert nb!=sb and nb.count('\n\n\ndef main()')==1
    nb=nb.replace('\n\n\ndef main()','\n    return aplicar_tls_local(uri)\n\n\ndef main()',1)
    compile(na,str(a),'exec'); compile(nb,str(b),'exec')
    for f,s in ((a,na),(b,nb)):
        originals[f]=f.read_bytes(); f.write_text(s,encoding='utf-8')
    verify_repo(); print('Clientes vigentes adaptados; analitica TLS previa: OK',flush=True)
    old_overlay=overlay.read_bytes(); assert old_overlay.count(b'preferTLS')==1
    overlay.write_bytes(old_overlay.replace(b'preferTLS',b'requireTLS'))
    changed=True; print('Recreando solo MongoDB con volumen existente...',flush=True); recreate()
    assert volume(inspect())==expected_volume
    with client(user,password,'admin',True) as c:
        opts=c.admin.command('getCmdLineOpts')['parsed']
        assert opts['net']['tls']['mode']=='requireTLS' and opts['security']['authorization']=='enabled'
        assert snapshot(c)==baseline
    verify_repo(); print('Analitica TLS, autenticacion, volumen, conteos e indices: OK',flush=True)
    try:
        with client(user,password,'admin',False) as c: c.admin.command('ping')
    except ServerSelectionTimeoutError: print('Conexion sin TLS: rechazada',flush=True)
    else: raise RuntimeError('Conexion sin TLS aceptada inesperadamente')
    verify_repo()
    print('RESULTADO: requireTLS OPERATIVO. CLIENTES PRINCIPALES OK.')
    print('Laboratorios historicos sin migrar; no ejecutarlos contra este entorno sin adaptar TLS.')
except Exception as e:
    print('ERROR:',str(e) if isinstance(e,(AssertionError,RuntimeError)) else type(e).__name__,flush=True)
    try:
        for f,data in originals.items(): f.write_bytes(data)
        if changed:
            overlay.write_bytes(old_overlay); recreate()
            with client(user,password,'admin',True) as c: assert c.admin.command('getCmdLineOpts')['parsed']['net']['tls']['mode']=='preferTLS'
        print('Reversion de cambios propios completada.',flush=True)
    except Exception: print('Reversion no verificada; revisar antes de continuar.',flush=True)
    raise SystemExit(1)
'@ | & $python -
if ($LASTEXITCODE -ne 0) { throw 'Migracion MongoDB no completada.' }
