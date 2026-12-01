"""DAT-29: P05-P07. Detiene temporalmente MongoDB local y lo restaura."""
import getpass
import subprocess
import tempfile
import time
from pathlib import Path
from urllib.parse import quote_plus

from pymongo import MongoClient
from pymongo.errors import ServerSelectionTimeoutError, ConnectionFailure
from cafeterias_api.etl.analitica_mongodb import importar_eventos_csv, leer_lotes_eventos
from cafeterias_api.repositories.mongodb import RepositorioEventosMongo

# Reutilizar las funciones del script anterior sin ejecutar su main.
from importlib import import_module
prev = import_module('01_alimentacion')
BASE = prev.BASE
MONGO = 'cafeterias-analitica-mongodb-1'
PG = 'cafeterias-dat18-n1r'


def docker(*args, sql=None):
    r = subprocess.run(['docker', *args], input=sql, text=True,
                       encoding='utf-8', capture_output=True, timeout=90)
    if r.returncode:
        raise RuntimeError(f'Docker fallo ({r.returncode}): {r.stderr.strip()}')
    return r.stdout.strip()


def pg(sql):
    return docker('exec', '-i', PG, 'psql', '-X', '-qAt', '-v',
                  'ON_ERROR_STOP=1', '-U', 'dat18', '-d', 'dat18_lab', '-f', '-', sql=sql)


def pg_snapshot():
    return pg("SELECT COALESCE(jsonb_agg(to_jsonb(t) ORDER BY id),'[]'::jsonb) FROM prueba_resincronizacion_dat18 t;")


def pg_transaction():
    result = pg('''BEGIN;
CREATE TEMP TABLE dat29_transaccion_prueba (id integer PRIMARY KEY) ON COMMIT PRESERVE ROWS;
INSERT INTO dat29_transaccion_prueba VALUES (1);
COMMIT;
SELECT count(*) FROM dat29_transaccion_prueba;
''')
    prev.verificar(result == '1', 'PostgreSQL: INSERT y COMMIT en tabla temporal satisfactorios')


def main():
    clave = getpass.getpass('Contrasena de dat29_etl: ')
    uri = f'mongodb://dat29_etl:{quote_plus(clave)}@127.0.0.1:27018/{BASE}?authSource={BASE}'
    filas = [dict(id_evento=i, fecha_hora_utc=f'2026-11-30T20:00:{i:02d}Z', id_campus=(i-1)%3+1, id_establecimiento=((i-1)%3+1)*10, id_producto=(i-1)%2+1, tipo_evento=('consulta_menu','consulta_producto','consulta_disponibilidad')[(i-1)%3], duracion_ms=i*10, resultado='error' if i%5==0 else 'ok') for i in range(1,21)]
    with tempfile.TemporaryDirectory(prefix='dat29_rec_') as tmp:
        ruta = Path(tmp)/'eventos.csv'
        prev.escribir_csv(ruta, filas)
        with MongoClient(uri, serverSelectionTimeoutMS=5000, tz_aware=True) as c:
            col = c[BASE]['eventos_consulta']
            def snapshot():
                return list(col.find({}, {'_id':0}).sort('id_evento',1))
            original = snapshot()
            esperado = [d for lote in leer_lotes_eventos(ruta, 5) for d in lote]
            prev.verificar(len(original)==20 and original==esperado, '20 documentos coinciden con CSV de origen')
            antes = pg_snapshot()
            print('PostgreSQL inicial:', antes)
            prev.verificar(pg('SELECT pg_is_in_recovery();')=='f', 'N1-R es primario')
            prev.verificar(pg('SELECT count(*) FROM prueba_resincronizacion_dat18;')=='4', 'Cuatro registros DAT-18')
            repo = RepositorioEventosMongo(uri, nombre_base=BASE)
            try:
                resultado = importar_eventos_csv(repo, ruta, 5)
                print('P05 importacion:', resultado)
                prev.verificar(resultado==(20,0,20) and snapshot()==original, 'P05: reimportacion sin cambios en MongoDB')
                prev.verificar(pg_snapshot()==antes, 'P05: registros PostgreSQL sin cambios')
            finally:
                repo.cerrar()
            prev.verificar(docker('inspect','--format','{{.State.Running}}',MONGO)=='true', 'MongoDB inicialmente activo')
            try:
                print('P06: detener MongoDB local')
                print(docker('stop', MONGO))
                prev.verificar(docker('inspect','--format','{{.State.Running}}',MONGO)=='false', 'MongoDB detenido')
                repo = RepositorioEventosMongo(uri, nombre_base=BASE)
                try:
                    importar_eventos_csv(repo,ruta,5)
                except (ServerSelectionTimeoutError, ConnectionFailure) as exc:
                    print('OK: P06 fallo de conexion esperado:', type(exc).__name__)
                else:
                    raise RuntimeError('P06: importacion no fallo con MongoDB detenido')
                finally:
                    repo.cerrar()
                pg_transaction()
                prev.verificar(pg_snapshot()==antes, 'P06: registros PostgreSQL conservados durante fallo')
            finally:
                print('Restaurando MongoDB:', docker('start', MONGO))
            # Cliente nuevo para evitar estados de conexion previos.
            with MongoClient(uri, serverSelectionTimeoutMS=2000, tz_aware=True) as nuevo:
                for intento in range(15):
                    try:
                        nuevo.admin.command('ping')
                        break
                    except ConnectionFailure:
                        if intento==14:
                            raise
                        time.sleep(1)
                repo = RepositorioEventosMongo(uri, nombre_base=BASE)
                try:
                    resultado = importar_eventos_csv(repo,ruta,5)
                    print('P07 reintento:',resultado)
                    final = list(nuevo[BASE]['eventos_consulta'].find({}, {'_id':0}).sort('id_evento',1))
                    prev.verificar(resultado==(20,0,20) and final==original, 'P07: 20 documentos recuperados sin duplicados ni cambios')
                    prev.verificar(pg_snapshot()==antes, 'P07: registros PostgreSQL conservados al final')
                finally:
                    repo.cerrar()
            print('P05-P07: completadas; falta comprobar conteos DAT-28 y DAT-30 como administrador')


if __name__=='__main__':
    main()
