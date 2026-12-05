"""INT-06 P3: actividad sintetica local, sin credenciales ni pagos reales."""
import json
from importlib.util import spec_from_file_location, module_from_spec
from pathlib import Path
import random
import subprocess
from collections import Counter
from datetime import datetime, timedelta, timezone
from decimal import Decimal
from uuid import NAMESPACE_URL, uuid5

TZ = timezone(timedelta(hours=-6))
NOW = datetime.now(TZ).replace(microsecond=0)
CAP = {1: 2300, 2: 350, 3: 350}
STATES = {'ENTREGADO':2400,'CANCELADO':300,'NO_RECOGIDO':120,'PENDIENTE':60,
          'ACEPTADO':30,'EN_PREPARACION':45,'LISTO_PARA_RECOGER':45}
PATH = ['PENDIENTE','ACEPTADO','EN_PREPARACION','LISTO_PARA_RECOGER','ENTREGADO']

def uid(s):
    return str(uuid5(NAMESPACE_URL, 'cafeterias-uaa/int06/p3/'+s))

def sql(n, statement):
    p = subprocess.run(['docker','exec','-i',f'cafeterias-dat11-n{n}','psql','-X',
                        '-U','dat11','-d',f'cafeterias_int_n{n}','-v','ON_ERROR_STOP=1',
                        '-Atq','-P','pager=off'],input=statement.encode('utf-8'),
                       stdout=subprocess.PIPE,stderr=subprocess.PIPE)
    if p.returncode:
        raise RuntimeError(f'N{n}: '+p.stderr.decode('utf-8',errors='replace'))
    return p.stdout.decode('utf-8').strip()

def rows(n,q):
    return json.loads(sql(n,'SELECT COALESCE(json_agg(t),\'[]\'::json) FROM ('+q+') t;'))

def lit(x):
    if x is None: return 'NULL'
    if isinstance(x,(int,Decimal)): return str(x)
    return "'"+str(x).replace("'","''")+"'"

def insert(table,columns,data):
    if not data: return ''
    return '\n'.join('INSERT INTO '+table+' ('+columns+') VALUES\n'+',\n'.join(
        '('+','.join(map(lit,row))+')' for row in data[i:i+400])+';' for i in range(0,len(data),400))

# Reuse the exact P2 identity algorithm, not a broad email prefix.
spec = spec_from_file_location('int06_p2', Path(__file__).with_name('02_cargar_usuarios.py'))
p2 = module_from_spec(spec)
spec.loader.exec_module(p2)
CLIENT_IDS = [p2.uid(f'cliente:{code.replace(" ", ".")}:{i}')
              for code, count in p2.SLOTS.items() for i in range(1, count+1)]
CLIENTS = ("SELECT id_usuario AS id,correo,id_campus_origen AS campus,fecha_registro AS registro "
           "FROM usuario WHERE id_usuario IN (" + ','.join(map(lit, CLIENT_IDS)) + ") ORDER BY correo")
LOCALS="SELECT e.id_establecimiento AS id,c.id_campus AS campus,c.nombre AS cafeteria,a.id_usuario AS gestor,u.fecha_registro AS registro FROM establecimiento e JOIN cafeteria c USING(id_cafeteria) JOIN usuario_establecimiento a USING(id_establecimiento) JOIN usuario u ON u.id_usuario=a.id_usuario WHERE e.activo ORDER BY e.id_establecimiento"
MENUS="SELECT id_establecimiento AS local,id_producto AS producto,precio FROM menu WHERE disponible AND precio>0 ORDER BY id_establecimiento,id_producto"

def main():
    users=rows(0,CLIENTS); locals_=rows(0,LOCALS); menus=rows(0,MENUS)
    central_orders = int(sql(0,'SELECT count(*) FROM pedido;'))
    print(f'N0: clientes INT06={len(users)}/260; locales con gestor={len(locals_)}/34; pedidos={central_orders}/0', flush=True)
    if len(users)!=260 or len(locals_)!=34 or central_orders!=0:
        raise ValueError('Prevalidacion N0: revisar los conteos anteriores')
    for n in CAP:
        if (rows(n,CLIENTS)!=users or [{k:v for k,v in e.items() if k!='registro'} for e in rows(n,LOCALS)]!=[{k:v for k,v in e.items() if k!='registro'} for e in locals_] or rows(n,MENUS)!=menus):
            raise ValueError(f'Referencias distintas en N{n}; no se ha escrito nada')
    print('Prevalidacion: N0 sin pedidos; referencias identicas N1-N3.',flush=True)
    rng=random.Random(2262026)
    states=[s for s,k in STATES.items() for _ in range(k)];rng.shuffle(states)
    months=[m for m,k in [(8,420),(9,690),(10,820),(11,890),(12,180)] for _ in range(k)]
    # Active orders are recent; preserve exact monthly counts by allocating December to active states.
    historical=[m for m in months if m!=12];rng.shuffle(historical)
    if NOW < datetime(2026,12,4,20,tzinfo=TZ): raise ValueError('Fecha local anterior al corte de demostracion')
    plans={}; offset=0
    for n,count in CAP.items():
        data={t:[] for t in ('pedido','detalle_pedido','historial_pedido','pago','cargo_pendiente','movimiento_cargo')}
        for i in range(count):
            k=offset+i; state=states[k]; oid=uid(f'pedido:{n}:{i}')
            local=rng.choice([e for e in locals_ if e['campus']==n]); candidates=[u for u in users if u['campus']==n]
            # Most purchases in home campus, some across campus boundaries.
            user=rng.choice(candidates if rng.random()<.90 else users)
            from unicodedata import normalize, combining
            cafe='.'.join(''.join(c for c in normalize('NFKD',local['cafeteria'].lower()) if not combining(c)).split())
            preferred=[u for u in candidates if u['correo'].startswith('cliente.'+cafe+'.')]
            if preferred and rng.random()<.65: user=rng.choice(preferred)
            active=state in PATH[:4]
            if active:
                t=NOW-timedelta(minutes=rng.randint(15,25) if state=='LISTO_PARA_RECOGER' else rng.randint(20,90))
            else:
                month=historical.pop(); day=rng.randint(1,28)
                t=datetime(2026,month,day,rng.choice([8,9,10,11,12,13,14,15,16]),rng.randrange(60),tzinfo=TZ)
            selected=rng.sample([m for m in menus if m['local']==local['id']],rng.randint(2,3))
            total=Decimal(0)
            for m in selected:
                qty=rng.choice([1,1,1,2,3]);price=Decimal(str(m['precio']));total+=qty*price
                data['detalle_pedido'].append((oid,m['producto'],qty,price,None))
            method='EFECTIVO' if state=='NO_RECOGIDO' or rng.random()<.6 else 'TARJETA_SIMULADA'
            route=PATH[:PATH.index(state)+1] if state in PATH else (PATH[:rng.randint(1,3)]+['CANCELADO'] if state=='CANCELADO' else PATH[:4]+['NO_RECOGIDO'])
            deadline=t+timedelta(minutes=30) if 'LISTO_PARA_RECOGER' in route else None
            data['pedido'].append((oid,user['id'],local['id'],n,t,state,0,method,deadline))
            # Historical gestor assignments were seeded today in P2, so use NULL for earlier transitions.
            # Initial transition records the customer, as the existing backend does.
            end=t
            for j,s in enumerate(route):
                end=t+timedelta(minutes= (35 if s=='NO_RECOGIDO' else j*4))
                actor=user['id'] if j==0 else (local['gestor'] if end>=datetime.fromisoformat(local['registro']) and active else None)
                data['historial_pedido'].append((uid(f'h:{oid}:{j}'),oid,s,actor,end))
            # Fixtures demonstrate the relational payment model; not actual payment processing.
            pid=uid('pago:'+oid)
            status='CONFIRMADO' if state=='ENTREGADO' else ('CANCELADO' if state in ('CANCELADO','NO_RECOGIDO') else 'PENDIENTE')
            data['pago'].append((pid,oid,None,method,total,status,uid('operacion:'+pid),end))
            if state=='NO_RECOGIDO':
                cid=uid('cargo:'+oid); data['cargo_pendiente'].append((cid,oid,user['id'],total,'PENDIENTE',end))
                data['movimiento_cargo'].append((uid('creacion:'+cid),cid,None,'CREACION',total,end))
        plans[n]=data;offset+=count
    assert not historical
    print('Plan: 3000 pedidos; 120 cargos pendientes; estados:',dict(STATES),flush=True)
    if input('Escribe CARGAR para continuar: ').strip()!='CARGAR': return
    cols={'pedido':'id_pedido,id_usuario,id_establecimiento,id_campus,fecha_hora,estado,total,metodo_pago,fecha_limite_recogida',
          'detalle_pedido':'id_pedido,id_producto,cantidad,precio_unitario,comentario',
          'historial_pedido':'id_historial,id_pedido,estado,cambiado_por,fecha_hora',
          'pago':'id_pago,id_pedido,id_cargo,metodo,monto,estado,id_operacion_simulada,fecha_hora',
          'cargo_pendiente':'id_cargo,id_pedido,id_usuario,monto,estado,fecha_creacion',
          'movimiento_cargo':'id_movimiento,id_cargo,id_pago,tipo,monto,fecha_hora'}
    for n,data in plans.items():
        ids=','.join('('+lit(p[0])+'::uuid)' for p in data['pedido'])
        existing=int(sql(n,'SELECT count(*) FROM pedido JOIN (VALUES '+ids+') x(id) ON pedido.id_pedido=x.id;'))
        if existing not in (0,CAP[n]): raise RuntimeError(f'N{n}: carga parcial previa; no modificar')
        q='BEGIN; SET LOCAL client_encoding=\'UTF8\'; CREATE TEMP TABLE p3_ids(id uuid PRIMARY KEY) ON COMMIT DROP; INSERT INTO p3_ids VALUES '+ids+';\n'
        if not existing:
            for table in ('pedido','detalle_pedido','historial_pedido','cargo_pendiente','pago','movimiento_cargo'):
                q+=insert(table,cols[table],data[table])+'\n'
        q+=f'''DO $$ BEGIN
        IF current_database()<>'cafeterias_int_n{n}' THEN RAISE EXCEPTION 'Base incorrecta'; END IF;
        IF (SELECT count(*) FROM pedido p JOIN p3_ids x ON p.id_pedido=x.id) <> {CAP[n]} THEN RAISE EXCEPTION 'Conteo incorrecto'; END IF;
        IF EXISTS(SELECT 1 FROM pedido p JOIN p3_ids x ON p.id_pedido=x.id WHERE p.id_campus<>{n} OR p.total<>(SELECT COALESCE(sum(d.cantidad*d.precio_unitario),0) FROM detalle_pedido d WHERE d.id_pedido=p.id_pedido) OR p.estado IS DISTINCT FROM (SELECT h.estado FROM historial_pedido h WHERE h.id_pedido=p.id_pedido ORDER BY fecha_hora DESC LIMIT 1)) THEN RAISE EXCEPTION 'Pedido inconsistente'; END IF;
        IF EXISTS(SELECT 1 FROM pedido p JOIN p3_ids x ON p.id_pedido=x.id JOIN usuario u USING(id_usuario) WHERE p.fecha_hora<u.fecha_registro OR p.fecha_hora>now()) THEN RAISE EXCEPTION 'Fecha incoherente'; END IF;
        END $$;
        SELECT estado,count(*) FROM pedido p JOIN p3_ids x ON p.id_pedido=x.id GROUP BY estado ORDER BY estado;
        SELECT 'Pedidos='||count(*)||' Total='||sum(total) FROM pedido p JOIN p3_ids x ON p.id_pedido=x.id;
        SELECT 'Detalles='||count(*) FROM detalle_pedido d JOIN p3_ids x ON d.id_pedido=x.id;
        SELECT 'Historial='||count(*) FROM historial_pedido h JOIN p3_ids x ON h.id_pedido=x.id;
        SELECT 'Pagos='||count(*) FROM pago p JOIN p3_ids x ON p.id_pedido=x.id;
        SELECT 'Cargos='||count(*) FROM cargo_pendiente c JOIN p3_ids x ON c.id_pedido=x.id;
        COMMIT;'''
        print(f'===== P3 N{n} =====',flush=True);print(sql(n,q),flush=True)
    print('CARGA P3 COMPLETADA; N0 sin pedidos:',sql(0,'SELECT count(*) FROM pedido;'))

if __name__=='__main__': main()
