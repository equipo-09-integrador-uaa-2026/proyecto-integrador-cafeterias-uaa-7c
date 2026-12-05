$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
$python = Join-Path $root '.venv/Scripts/python.exe'
if (!(Test-Path $python)) { throw 'No se encuentra .venv.' }
$env:INT08_REPO_ROOT = $root
$env:PYTHONPATH = Join-Path $root 'backend/src'
@'
import os, pathlib, subprocess, json
from urllib.parse import quote, urlencode
from pymongo import MongoClient
from cafeterias_api.repositories.mongodb import RepositorioEventosMongo
root = pathlib.Path(os.environ['INT08_REPO_ROOT'])
ca = root / 'backend/generated/int08/mongodb/ca.crt'
container = 'cafeterias-analitica-mongodb-1'
print('===== INT08 P5: CLIENTES PYTHON TLS =====', flush=True)
try:
    assert ca.is_file(), 'Falta CA de INT08'
    p = subprocess.run(['docker','inspect',container], capture_output=True, text=True, check=True)
    info = json.loads(p.stdout)[0]
    assert info['State']['Running'], 'MongoDB no esta activo'
    secrets = dict(x.split('=',1) for x in info['Config']['Env'] if '=' in x)
    db = 'cafeterias_uaa_analitica'
    user = quote(secrets['MONGO_APP_USER'], safe='')
    password = quote(secrets['MONGO_APP_PASSWORD'], safe='')
    uri = f'mongodb://{user}:{password}@127.0.0.1:27018/{db}?' + urlencode({'authSource':db,'tls':'true','tlsCAFile':str(ca)})
    repo = RepositorioEventosMongo(uri)
    try:
        repo.verificar_conexion()
        total = repo.contar_eventos()
        tipos = repo.eventos_por_tipo()
        campus = repo.resultados_por_campus()
        duraciones = repo.duracion_promedio_por_tipo()
        assert total == 100000, 'Conteo principal distinto de 100000'
        assert sum(x['total'] for x in tipos) == total, 'Agregacion por tipo inconsistente'
        assert sum(x['total'] for x in campus) == total, 'Agregacion por campus inconsistente'
        assert {x['_id'] for x in tipos} == {x['_id'] for x in duraciones}, 'Tipos de duracion inconsistentes'
        print('Repositorio Python real sobre TLS: OK')
        print(f'Documentos: {total}; tipos: {len(tipos)}; campus: {len(campus)}')
        print('Agregaciones por tipo, campus y duracion: OK')
    finally:
        repo.cerrar()
    # Inventory only: never print source lines, URIs or credentials.
    tracked = subprocess.run(['git','-C',str(root),'ls-files','-z','--','*.py','*.ps1','*.sh'],capture_output=True,check=True).stdout.decode('utf-8').split('\0')
    candidates=[]
    for rel in tracked:
        if not rel or '/tests/' in rel or rel.startswith('scripts/integracion/int08/'): continue
        path=root/rel
        if not path.is_file(): continue
        content=path.read_text(encoding='utf-8-sig',errors='replace')
        if 'mongodb://' in content or 'MongoClient(' in content or 'mongosh' in content or 'mongodump' in content or 'mongoimport' in content:
            candidates.append(rel)
    print('\nClientes y utilidades a revisar antes de requireTLS:')
    for rel in sorted(candidates): print(' - '+rel)
    print('\nRESULTADO: REPOSITORIO Y ANALITICA TLS OK. MIGRACION DE CLIENTES Y requireTLS PENDIENTES.')
    print('Sin escrituras, cambios de codigo ni reinicios.')
except Exception as exc:
    print('ERROR:',str(exc) if isinstance(exc,AssertionError) else type(exc).__name__)
    raise SystemExit(1)
'@ | & $python -
if ($LASTEXITCODE -ne 0) { throw 'Verificacion de clientes TLS no completada.' }
