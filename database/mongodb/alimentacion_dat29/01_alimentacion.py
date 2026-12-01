"""DAT-29: pruebas del ETL existente, exclusivamente en el laboratorio."""
import csv
import getpass
import tempfile
from pathlib import Path
from urllib.parse import quote_plus

from cafeterias_api.etl.analitica_mongodb import importar_eventos_csv
from cafeterias_api.etl.generador_sintetico import COLUMNAS_EVENTO
from cafeterias_api.repositories.mongodb import RepositorioEventosMongo
from pymongo import MongoClient

BASE = 'cafeterias_dat29_lab'


def verificar(condicion, mensaje):
    if not condicion:
        raise RuntimeError(mensaje)
    print('OK:', mensaje)


def escribir_csv(ruta, filas):
    with ruta.open('w', encoding='utf-8', newline='') as archivo:
        escritor = csv.DictWriter(archivo, fieldnames=COLUMNAS_EVENTO)
        escritor.writeheader()
        escritor.writerows(filas)


def main():
    usuario = 'dat29_etl'
    clave = getpass.getpass('Contrasena de dat29_etl: ')
    uri = f'mongodb://{usuario}:{quote_plus(clave)}@127.0.0.1:27018/{BASE}?authSource={BASE}'
    filas = [dict(id_evento=i, fecha_hora_utc=f'2026-11-30T20:00:{i:02d}Z', id_campus=(i-1)%3+1, id_establecimiento=((i-1)%3+1)*10, id_producto=(i-1)%2+1, tipo_evento=('consulta_menu','consulta_producto','consulta_disponibilidad')[(i-1)%3], duracion_ms=i*10, resultado='error' if i%5==0 else 'ok') for i in range(1,21)]
    repo = RepositorioEventosMongo(uri, nombre_base=BASE)
    cliente = MongoClient(uri, serverSelectionTimeoutMS=5000)
    col = cliente[BASE]['eventos_consulta']
    try:
        repo.verificar_conexion()
        repo.crear_indices()
        verificar(repo.contar_eventos()==0, 'Laboratorio inicialmente vacio; no se borran datos')
        with tempfile.TemporaryDirectory(prefix='dat29_') as tmp:
            ruta=Path(tmp)/'eventos.csv'
            escribir_csv(ruta, filas)
            resultado=importar_eventos_csv(repo,ruta,tamano_lote=5)
            print('P02:', resultado)
            verificar(resultado==(20,20,0) and repo.contar_eventos()==20,'P02: 20 eventos nuevos')
            def snapshot():
                return list(col.find({}, {'_id':0}).sort('id_evento',1))
            original=snapshot()
            verificar([d['id_evento'] for d in original]==list(range(1,21)), 'Identificadores esperados')
            for nombre, cambios in [('tipo_invalido',{'tipo_evento':'invalido'}),('duplicado',{'id_evento':1}),('campo_vacio',{'id_producto':''})]:
                alteradas=[dict(f) for f in filas]
                alteradas[-1].update(cambios)
                invalido=Path(tmp)/(nombre+'.csv')
                escribir_csv(invalido,alteradas)
                try:
                    importar_eventos_csv(repo,invalido,tamano_lote=5)
                except ValueError as error:
                    print('P03 rechazo',nombre,':',error)
                else:
                    raise RuntimeError('Archivo invalido aceptado: '+nombre)
                verificar(snapshot()==original,'P03: documentos conservados tras '+nombre)
            resultado=importar_eventos_csv(repo,ruta,tamano_lote=5)
            print('P04:',resultado)
            verificar(resultado==(20,0,20) and snapshot()==original,'P04: reimportacion sin duplicados ni cambios')
            print('Eventos por tipo:',repo.eventos_por_tipo())
            print('Resultados por campus:',repo.resultados_por_campus())
            print('Duracion promedio:',repo.duracion_promedio_por_tipo())
            print('P02-P04: completadas')
    finally:
        repo.cerrar()
        cliente.close()


if __name__=='__main__':
    main()
