$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$python = Join-Path $root '.venv/Scripts/python.exe'
if (!(Test-Path $python)) { throw 'No se encuentra .venv de Python.' }
@'
import json, pathlib, subprocess, datetime, hashlib, uuid

C = 'cafeterias-analitica-mongodb-1'
def run(*args, data=None):
    p = subprocess.run(['docker', *args], input=data, capture_output=True, text=True, encoding='utf-8', errors='replace')
    if p.returncode:
        raise RuntimeError('Fallo Docker: ' + ' '.join(args[:2]) + ' (codigo ' + str(p.returncode) + '). No se imprimen detalles que puedan contener secretos.')
    return p.stdout.strip()

def mongo(js):
    # Send JS through stdin: credentials never enter the host command line.
    prefix = 'const a=db.getSiblingDB("admin"); a.auth(process.env.MONGO_INITDB_ROOT_USERNAME,process.env.MONGO_INITDB_ROOT_PASSWORD);\n'
    return run('exec','-i',C,'mongosh','--quiet','--nodb','--file','/dev/stdin',data='const conn=new Mongo("mongodb://127.0.0.1:27017"); const db=conn.getDB("admin");\n'+prefix+js+'\n')

def main():
    print('===== INT08 P5: PREPARACION TLS MONGODB (REVISION 2) =====', flush=True)
    info=json.loads(run('inspect',C))[0]
    assert info['State']['Running'], 'MongoDB no esta activo'
    mounts=[m for m in info['Mounts'] if m['Destination']=='/data/db']
    assert len(mounts)==1 and mounts[0]['Type']=='volume', 'Volumen inesperado'
    print('Volumen:',mounts[0]['Name'], flush=True)
    print('Imagen:',info['Config']['Image'], flush=True)
    js='''const opts=a.runCommand({getCmdLineOpts:1}); if(!opts.ok) throw Error("getCmdLineOpts"); const p=opts.parsed; print(JSON.stringify({tls:(p.net||{}).tls||{},authorization:(p.security||{}).authorization||"no especificado"}));'''
    print('Configuracion efectiva:',mongo(js),flush=True)
    js='''const out=[]; let etapa="listDatabases"; try { const r=a.runCommand({listDatabases:1}); if(!r.ok) throw r; for(const d of r.databases){if(["admin","local","config"].includes(d.name))continue; const b=conn.getDB(d.name); etapa="listCollections:"+d.name; const items=b.getCollectionInfos(); for(const c of items){if(c.name.startsWith("system.") || c.type!=="collection")continue; etapa="count:"+d.name+"."+c.name; const n=b.runCommand({count:c.name,query:{}}); if(!n.ok) throw n; etapa="indexes:"+d.name+"."+c.name; const x=b.getCollection(c.name); const indices=x.getIndexes(); out.push({base:d.name,coleccion:c.name,documentos:Number(n.n),indices:indices.length});}} print(JSON.stringify({ok:true,colecciones:out})); } catch(e){print(JSON.stringify({ok:false,etapa:etapa,code:e.code||null,codeName:e.codeName||null,tipo:e.name||null}));}'''
    result=json.loads(mongo(js).splitlines()[-1])
    if not result['ok']: raise RuntimeError('Inventario: '+json.dumps(result))
    baseline=result['colecciones']; assert baseline, 'No se encontraron colecciones de aplicacion'
    for x in baseline: print(f"{x['base']}.{x['coleccion']}: {x['documentos']} docs / {x['indices']} indices")
    folder=pathlib.Path.home()/'Respaldos_CafeteriasUAA'/'INT08'/datetime.datetime.now().strftime('%Y%m%d_%H%M%S')
    folder.mkdir(parents=True,exist_ok=False)
    (folder/'linea_base.json').write_text(json.dumps(baseline,indent=2),encoding='utf-8')
    remote='/tmp/int08_'+uuid.uuid4().hex+'.archive.gz'
    archive=folder/'mongodb.archive.gz'
    print('Creando respaldo logico fuera del repositorio...',flush=True)
    try:
        run('exec',C,'sh','-c','mongodump --host 127.0.0.1 --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --archive="$1" --gzip','sh',remote)
        run('cp',C+':'+remote,str(archive))
        assert archive.stat().st_size>0,'Archivo vacio'
        with archive.open('rb') as f: digest=hashlib.file_digest(f,'sha256').hexdigest()
        (folder/'mongodb.sha256').write_text(digest+'  mongodb.archive.gz\n',encoding='ascii')
    finally:
        run('exec',C,'rm','-f',remote)
    print('Respaldo:',archive)
    print('Bytes:',archive.stat().st_size)
    print('SHA256:',digest)
    print('RESULTADO: LINEA BASE Y RESPALDO CREADOS. TLS AUN PENDIENTE.')
    print('No se recrearon contenedores ni se modificaron datos. Restauracion no probada.')

try: main()
except Exception as e:
    print('ERROR:',str(e)); raise SystemExit(1)
'@ | & $python -
if ($LASTEXITCODE -ne 0) { throw 'Preparacion MongoDB no completada.' }
