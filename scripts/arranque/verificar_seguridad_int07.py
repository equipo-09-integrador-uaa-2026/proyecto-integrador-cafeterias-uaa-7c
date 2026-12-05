import json
import pathlib
import ssl
import subprocess
import sys
import urllib.request
from urllib.parse import quote, urlencode
from pymongo import MongoClient
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / "backend/src"))
from cafeterias_api.repositories.mongodb import RepositorioEventosMongo
root=pathlib.Path(__file__).resolve().parents[2]; results=[]
def check(name, fn):
    try:
        if not fn(): raise ValueError()
        results.append(True); print('[OK]',name,flush=True)
    except Exception as e:
        results.append(False); print('[REVISAR]',name,type(e).__name__,flush=True)
def cmd(*args):
    return subprocess.run(args,capture_output=True,text=True,check=True,timeout=30).stdout.strip()
def api(path):
    ctx=ssl.create_default_context(cafile=str(root/'backend/generated/tls/localhost-cert.pem'))
    with urllib.request.urlopen('https://localhost:8443/'+path,context=ctx,timeout=8) as r:
        data=json.load(r)
        return r.status == 200 and data.get('modo') == 'postgresql_distribuido' and ((data.get('estado') == 'ok' and data.get('persistencia') == 'configurada') if path == 'health' else (data.get('estado') == 'listo' and data.get('postgresql') == 'disponible'))
print('===== INT08: VALIDACION INTEGRAL LOCAL =====',flush=True)
for n in range(4):
    check('PostgreSQL N'+str(n),lambda n=n: 'accepting connections' in cmd('docker','exec',f'cafeterias-dat11-n{n}','pg_isready','-U','dat11','-d',f'cafeterias_int_n{n}'))
check('Replica disponible',lambda:'accepting connections' in cmd('docker','exec','cafeterias-dat12-n1r','pg_isready','-U','dat11','-d','cafeterias_int_n1'))
check('Replica streaming TLS',lambda:cmd('docker','exec','cafeterias-dat11-n1','psql','-U','dat11','-d','cafeterias_int_n1','-Atc',"SELECT count(*) FROM pg_stat_replication r JOIN pg_stat_ssl s USING(pid) WHERE r.state='streaming' AND s.ssl")=='1')
check('HTTPS health distribuido',lambda:api('health'))
check('HTTPS ready',lambda:api('ready'))
def mongo():
    info=json.loads(cmd('docker','inspect','cafeterias-analitica-mongodb-1'))[0]
    e=dict(x.split('=',1) for x in info['Config']['Env'] if '=' in x)
    ca=str(root/'backend/generated/int08/mongodb/ca.crt')
    if not info['State']['Running'] or not any(m.get('Name')=='cafeterias-analitica_mongo_datos_analiticos' and m['Destination']=='/data/db' for m in info['Mounts']):
        return False
    with MongoClient('127.0.0.1',27018,username=e['MONGO_INITDB_ROOT_USERNAME'],password=e['MONGO_INITDB_ROOT_PASSWORD'],authSource='admin',tls=True,tlsCAFile=ca,serverSelectionTimeoutMS=5000) as c:
        opts=c.admin.command('getCmdLineOpts')['parsed']
        if opts['net']['tls']['mode'] != 'requireTLS' or opts['security']['authorization'] != 'enabled':
            return False
    db='cafeterias_uaa_analitica'; uri='mongodb://'+quote(e['MONGO_APP_USER'],safe='')+':'+quote(e['MONGO_APP_PASSWORD'],safe='')+'@127.0.0.1:27018/'+db+'?'+urlencode({'authSource':db,'tls':'true','tlsCAFile':ca})
    r=RepositorioEventosMongo(uri)
    try:
        r.verificar_conexion(); total=r.contar_eventos(); return total>=100000 and sum(x['total'] for x in r.eventos_por_tipo())==total and sum(x['total'] for x in r.resultados_por_campus())==total
    finally:r.cerrar()
check('MongoDB requireTLS, volumen, analitica (minimo 100000)',mongo)
def flutter():
    with urllib.request.urlopen('http://localhost:8082/',timeout=5) as r:return r.status==200
check('Flutter Web disponible (no acredita peticiones)',flutter)
def ssh():
    out=cmd('wsl','-d','Ubuntu','-u','root','--','ss','-lnt'); return '127.0.0.1:2223' in out
check('SSH INT08 escucha local (no autentica)',ssh)
def bridge():
    route=cmd('wsl','-d','Ubuntu','--','ip','route','show','default').split(); gateway=route[route.index('via')+1]; return json.loads(cmd('wsl','-d','Ubuntu','--','curl','-fsS','--max-time','6',f'http://{gateway}:18001/health'))['modo']=='postgresql_distribuido'
check('Puente WSL a FastAPI',bridge)
def cors():
    ctx=ssl.create_default_context(cafile=str(root/'backend/generated/tls/localhost-cert.pem'))
    req=urllib.request.Request('https://localhost:8443/api/v1/campus',headers={'Origin':'http://localhost:8082'})
    with urllib.request.urlopen(req,context=ctx,timeout=8) as r:
        return r.status==200 and r.headers.get('Access-Control-Allow-Origin')=='http://localhost:8082'
check('HTTPS catalogo y CORS Flutter',cors)
print(f'RESULTADO LOCAL: {sum(results)}/{len(results)} controles OK')
print('No acredita por si solo ciclo INT07, IDS continuo, bloqueo externo ni restauracion.')
raise SystemExit(0 if all(results) else 1)
