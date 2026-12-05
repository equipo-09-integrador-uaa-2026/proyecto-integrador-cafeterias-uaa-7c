"""INT06 P5: read-only verification of demo fixtures and physical replica."""
import json
import subprocess
from collections import Counter
from decimal import Decimal
from uuid import uuid5, NAMESPACE_URL

CAP = {1: 2300, 2: 350, 3: 350}
TABLES = 'campus cafeteria establecimiento categoria producto menu usuario rol usuario_rol usuario_establecimiento historial_roles pedido detalle_pedido historial_pedido pago cargo_pendiente movimiento_cargo foro pregunta respuesta'.split()
EXPECTED = dict(campus=3, cafeteria=8, establecimiento=34, categoria=22, producto=602, menu=706, usuario=299, rol=3, usuario_establecimiento=34, foro=35)
STATES = Counter(ENTREGADO=2400,CANCELADO=300,NO_RECOGIDO=120,PENDIENTE=60,ACEPTADO=30,EN_PREPARACION=45,LISTO_PARA_RECOGER=45)

def sql(n, q):
    container = 'cafeterias-dat12-n1r' if n == 'R' else f'cafeterias-dat11-n{n}'
    db = 'cafeterias_int_n1' if n == 'R' else f'cafeterias_int_n{n}'
    p = subprocess.run(['docker','exec','-i',container,'psql','-X','-U','dat11','-d',db,'-Atq','-v','ON_ERROR_STOP=1','-P','pager=off'],input=('BEGIN READ ONLY;\n'+q+'\nCOMMIT;').encode(),capture_output=True)
    if p.returncode: raise RuntimeError(f'N{n}: '+p.stderr.decode(errors='replace'))
    return p.stdout.decode('utf-8').strip()

def check(label, got, expected):
    ok=got==expected
    print(f'{"OK" if ok else "ERROR"} | {label}: {got} (esperado {expected})',flush=True)
    if not ok: errors.append(label)

errors=[]
def scalar(n,q): return int(sql(n,q))
def ids(n):
    return ','.join("'"+str(uuid5(NAMESPACE_URL,f'cafeterias-uaa/int06/p3/pedido:{n}:{i}'))+"'::uuid" for i in range(CAP[n]))

def fingerprint(n, table, projection='t.*'):
    return sql(n,f"SELECT md5(COALESCE(string_agg(v, ',' ORDER BY v),'')) FROM (SELECT md5(row_to_json(x)::text) v FROM (SELECT {projection} FROM {table} t) x) s;")

def main():
    counts={}; global_states=Counter(); total=Decimal(0); totals=Counter()
    refs={'campus':'t.*','cafeteria':'t.*','establecimiento':'t.*','categoria':'t.*','producto':'t.*','menu':'t.id_establecimiento,t.id_producto,t.precio,t.disponible','usuario':'t.id_usuario,t.nombre,t.correo,t.id_campus_origen,t.fecha_registro','rol':'t.*','usuario_rol':'t.id_usuario,t.id_rol','usuario_establecimiento':'t.id_usuario,t.id_establecimiento','foro':'t.id_establecimiento'}
    base={t:fingerprint(0,t,p) for t,p in refs.items()}
    for n in range(4):
        print(f'\n===== P5 N{n}: INVENTARIO Y REFERENCIAS =====',flush=True)
        query=' UNION ALL '.join(f"SELECT '{t}',count(*) FROM {t}" for t in TABLES)+';'
        counts[n]={k:int(v) for k,v in (x.split('|') for x in sql(n,query).splitlines())}
        for t in TABLES: print(f'{t}: {counts[n][t]}')
        for t,v in EXPECTED.items(): check(f'N{n} {t}',counts[n][t],v)
        check(f'N{n} referencias equivalentes (sin hashes, fechas de asignacion ni UUID locales de foro)',sum(fingerprint(n,t,p)!=base[t] for t,p in refs.items()),0)
        check(f'N{n} admin general unico',scalar(n,'SELECT count(*) FROM usuario_rol WHERE id_rol=3;'),1)
        check(f'N{n} locales sin exactamente un gestor valido',scalar(n,"SELECT count(*) FROM establecimiento e WHERE (SELECT count(*) FROM usuario_establecimiento a JOIN usuario_rol r ON r.id_usuario=a.id_usuario AND r.id_rol=2 WHERE a.id_establecimiento=e.id_establecimiento)<>1;"),0)
        check(f'N{n} nombres de local duplicados',scalar(n,'SELECT count(*)-count(DISTINCT lower(nombre)) FROM establecimiento;'),0)
        check(f'N{n} referencias de imagen no permitidas',scalar(n,"SELECT count(*) FROM producto WHERE imagen_url IS NULL OR imagen_url NOT IN ('/media/productos/cafe.png','/media/productos/postre.png','/media/productos/comida.png','/media/productos/refresco.png','/media/productos/combo.png');"),0)
        print(sql(n,'SELECT c.id_campus,count(DISTINCT f.id_cafeteria),count(e.id_establecimiento) FROM campus c JOIN cafeteria f USING(id_campus) JOIN establecimiento e USING(id_cafeteria) GROUP BY 1 ORDER BY 1;'))
        if n==0:
            check('N0 pedidos',counts[n]['pedido'],0)
            check('N0 preguntas',counts[n]['pregunta'],200); check('N0 respuestas',counts[n]['respuesta'],350)
            check('N0 preguntas con fechas o ambito incoherentes',scalar(n,'SELECT count(*) FROM pregunta p JOIN foro f USING(id_foro) JOIN usuario u USING(id_usuario) WHERE p.fecha_creacion<f.fecha_creacion OR p.fecha_creacion<u.fecha_registro OR p.fecha_creacion>now() OR (f.id_establecimiento IS NOT NULL AND p.id_campus IS NOT NULL);'),0)
            check('N0 respuestas con fechas incoherentes',scalar(n,'SELECT count(*) FROM respuesta r JOIN pregunta p USING(id_pregunta) JOIN usuario u ON u.id_usuario=r.id_usuario WHERE r.fecha_creacion<p.fecha_creacion OR r.fecha_creacion<u.fecha_registro OR r.fecha_creacion>now();'),0)
            continue
        print(f'\n===== P5 N{n}: PEDIDOS INT06 =====')
        scope='p.id_pedido IN ('+ids(n)+')'
        def scoped(q): return scalar(n,q.replace('@scope',scope))
        check(f'N{n} pedidos INT06',scoped('SELECT count(*) FROM pedido p WHERE @scope;'),CAP[n])
        check(f'N{n} pedidos fuera de campus (todos)',scalar(n,f'SELECT count(*) FROM pedido p JOIN establecimiento e USING(id_establecimiento) JOIN cafeteria c USING(id_cafeteria) WHERE p.id_campus<>{n} OR c.id_campus<>p.id_campus;'),0)
        checks={
          'totales incorrectos': 'SELECT count(*) FROM pedido p WHERE @scope AND p.total IS DISTINCT FROM (SELECT sum(d.cantidad*d.precio_unitario) FROM detalle_pedido d WHERE d.id_pedido=p.id_pedido);',
          'detalle fuera de menu': 'SELECT count(*) FROM pedido p JOIN detalle_pedido d USING(id_pedido) WHERE @scope AND NOT EXISTS(SELECT 1 FROM menu m WHERE m.id_establecimiento=p.id_establecimiento AND m.id_producto=d.id_producto);',
          'fecha pedido incorrecta': 'SELECT count(*) FROM pedido p JOIN usuario u USING(id_usuario) WHERE @scope AND (p.fecha_hora<u.fecha_registro OR p.fecha_hora>now());',
          'ultimo estado incorrecto': 'SELECT count(*) FROM pedido p WHERE @scope AND p.estado IS DISTINCT FROM (SELECT h.estado FROM historial_pedido h WHERE h.id_pedido=p.id_pedido ORDER BY h.fecha_hora DESC,h.id_historial DESC LIMIT 1);',
          'historial fechas incorrectas': 'SELECT count(*) FROM pedido p JOIN historial_pedido h USING(id_pedido) WHERE @scope AND (h.fecha_hora<p.fecha_hora OR h.fecha_hora>now());',
          'pagos de pedido incorrectos': "SELECT count(*) FROM pedido p WHERE @scope AND (SELECT count(*) FROM pago a WHERE a.id_pedido=p.id_pedido AND a.monto=p.total AND a.metodo=p.metodo_pago AND a.fecha_hora>=p.fecha_hora AND a.fecha_hora<=now() AND a.estado=CASE WHEN p.estado='ENTREGADO' THEN 'CONFIRMADO' WHEN p.estado IN ('CANCELADO','NO_RECOGIDO') THEN 'CANCELADO' ELSE 'PENDIENTE' END)<>1;",
          'cargos incoherentes': "SELECT count(*) FROM pedido p WHERE @scope AND ((p.estado='NO_RECOGIDO' AND NOT EXISTS(SELECT 1 FROM cargo_pendiente c WHERE c.id_pedido=p.id_pedido AND c.id_usuario=p.id_usuario AND c.monto=p.total AND p.metodo_pago='EFECTIVO')) OR (p.estado<>'NO_RECOGIDO' AND EXISTS(SELECT 1 FROM cargo_pendiente c WHERE c.id_pedido=p.id_pedido)));",
          'cargos sin movimiento de creacion': "SELECT count(*) FROM pedido p JOIN cargo_pendiente c USING(id_pedido) WHERE @scope AND NOT EXISTS(SELECT 1 FROM movimiento_cargo m WHERE m.id_cargo=c.id_cargo AND m.tipo='CREACION' AND m.monto=c.monto);",
        }
        for label,q in checks.items(): check(f'N{n} {label}',scoped(q),0)
        for state,v in (x.split('|') for x in sql(n,f'SELECT estado,count(*) FROM pedido p WHERE {scope} GROUP BY estado;').splitlines()): global_states[state]+=int(v)
        total+=Decimal(sql(n,f'SELECT sum(total) FROM pedido p WHERE {scope};'))
        for t in ('detalle_pedido','historial_pedido','pago','cargo_pendiente'):
            totals[t]+=scoped(f'SELECT count(*) FROM pedido p JOIN {t} x ON x.id_pedido=p.id_pedido WHERE @scope;')
    print('\n===== P5 GLOBAL =====')
    check('Estados INT06',global_states,STATES)
    check('Importe INT06 MXN',total,Decimal('498059.50'))
    for t,v in dict(detalle_pedido=7553,historial_pedido=13939,pago=3000,cargo_pendiente=120).items(): check(t,totals[t],v)
    check('20 tablas pobladas globalmente',sum(any(counts[n][t]>0 for n in counts) for t in TABLES),20)
    print('\n===== P5 REPLICA N1-R =====')
    check('Replica en recuperacion',sql('R','SELECT pg_is_in_recovery();'),'t')
    # Compare content, not just counts. Password hashes are never printed.
    for t in TABLES:
        check(f'Replica {t}',fingerprint('R',t)==fingerprint(1,t),True)
    print('Historial roles por nodo:',{n:counts[n]['historial_roles'] for n in counts})
    print('RESULTADO:', 'FALLAS: '+', '.join(errors) if errors else 'P5 VERIFICACION DE LECTURA COMPLETADA SIN ERRORES')
    return bool(errors)

if __name__=='__main__': raise SystemExit(main())
