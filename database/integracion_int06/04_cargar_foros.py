"""INT-06 P4: publicaciones sinteticas en N0, sin modificar registros previos."""
from datetime import datetime, timedelta, timezone
from importlib.util import spec_from_file_location, module_from_spec
from pathlib import Path
from uuid import uuid5, NAMESPACE_URL
import random

spec = spec_from_file_location('p2', Path(__file__).with_name('02_cargar_usuarios.py'))
p2 = module_from_spec(spec)
spec.loader.exec_module(p2)
TZ = timezone(timedelta(hours=-6))

def uid(key):
    return str(uuid5(NAMESPACE_URL, 'cafeterias-uaa/int06/p4/' + key))

def dt(value):
    return datetime.fromisoformat(value)

def values(table, columns, data):
    return 'INSERT INTO ' + table + '(' + columns + ') VALUES\n' + ',\n'.join(
        '(' + ','.join(p2.literal(v) for v in row) + ')' for row in data) + ';\n'

def main():
    now = dt(p2.sql(0, 'SELECT now();')).astimezone(TZ).replace(microsecond=0)
    catalog = p2.rows(0, p2.CATALOG)
    plan = p2.plan(catalog, p2.rows(0, p2.ASSIGN))
    users = p2.rows(0, 'SELECT id_usuario::text AS id, fecha_registro AS registro FROM usuario ORDER BY id_usuario')
    reg = {u['id']:dt(u['registro']) for u in users}
    clients = [u for u in plan if u['tipo']=='cliente']
    managers = {u['local']:u['id'] for u in plan if u['tipo']=='gestor'}
    forums = p2.rows(0, 'SELECT id_foro::text AS id,id_establecimiento::text AS local,fecha_creacion AS creado FROM foro ORDER BY id_establecimiento NULLS FIRST')
    assigned = {a['local']:dt(a['desde']) for a in p2.rows(0, 'SELECT ue.id_establecimiento::text AS local, greatest(ue.fecha_asignacion,ur.fecha_asignacion) AS desde FROM usuario_establecimiento ue JOIN usuario_rol ur ON ur.id_usuario=ue.id_usuario AND ur.id_rol=2')}
    if len(clients)!=260 or len(forums)!=35 or len(managers)!=34 or len(assigned)!=34 or not all(u['id'] in reg for u in plan):
        raise ValueError('P1/P2 incompletos')
    if {f['local'] for f in forums}!={None,*managers}:
        raise ValueError('Ambitos de foros incorrectos')
    rng = random.Random(22604)
    locales = {e['id']:e for e in catalog}
    questions=[]; answers=[]
    local_topics=[('¿Dónde puedo revisar las opciones del menú de {name}?','Consulta el menú publicado en la aplicación; ahí puedes revisar las opciones y precios.'),('¿Cómo puedo saber si un producto de {name} sigue disponible?','Revisa la disponibilidad que aparece en el catálogo antes de enviar tu pedido.'),('¿Dónde puedo consultar los horarios de {name}?','Puedes consultar los horarios publicados en el perfil del establecimiento.'),('¿Puedo revisar los ingredientes antes de hacer un pedido en {name}?','Consulta la descripción del producto. Si tienes alergias, confirma los ingredientes directamente con el establecimiento.'),('¿Cómo sé cuándo recoger mi pedido de {name}?','Revisa el estado de tu pedido; cuando esté listo, consulta las indicaciones de recogida.')]
    general_topics=[('¿Puedo consultar menús de otro campus?','Selecciona el campus que deseas consultar desde el catálogo.'),('¿Dónde veo los precios de los productos?','Los precios aparecen en el menú de cada establecimiento.'),('¿Cómo reviso mis pedidos anteriores?','Consulta el historial de pedidos de tu cuenta.'),('¿Qué hago si un producto aparece como no disponible?','Puedes consultar otras opciones disponibles del menú.'),('¿Dónde encuentro los horarios de atención?','Revisa la información del establecimiento.'),('¿Los pagos de esta demostración son reales?','No. Las operaciones de pago son exclusivamente simuladas.')]
    peer=['Gracias, también tenía esa duda.','Me sirve esta información para mi próximo pedido.','Voy a revisar el catálogo antes de pedir.','Gracias por compartir la información.','Es útil tener esta información en el foro.']
    for f in forums:
        local=f['local']; e=locales.get(local); count=5 if local else 30
        for i in range(count):
            campus=e['campus'] if e else (i%3)+1
            pool=[u for u in clients if u['campus']==campus]
            if e:
                preferred=[u for u in pool if u['correo'].startswith('cliente.'+p2.slug(e['cafeteria'])+'.')]
                if preferred: pool=preferred
            author=rng.choice(pool)['id']; other=rng.choice([u['id'] for u in clients if u['id']!=author])
            topic=(local_topics[i] if local else general_topics[i%len(general_topics)])
            question=topic[0].format(name=e['local'] if e else '')
            # Five general threads per topic with distinct campus/context labels.
            if not local: question += ' Consulta demo '+str(i+1)+'.'
            responder=managers[local] if local else other
            base=max(dt(f['creado']),reg[author],datetime(2026,8,1,tzinfo=TZ))
            earliest=max(base,reg[responder],assigned[local] if local else base)
            if earliest>now: raise ValueError('Fechas de registro/asignacion futuras')
            qtime=base+(now-base)*rng.uniform(.15,.85)
            rbase=max(qtime,earliest)
            rtime=rbase+(now-rbase)*.4
            qid=uid(f'pregunta:{local or "general"}:{i}')
            questions.append((qid,f['id'],author,None if local else campus,question,qtime.isoformat()))
            answers.append((uid(qid+':1'),qid,responder,topic[1],rtime.isoformat()))
            # 120 local threads receive a second response; all general threads do.
            if not local or (list(locales).index(local)*5+i)<120:
                second=rng.choice([u['id'] for u in clients if u['id'] not in (author,responder)])
                t=max(rtime,reg[second]); t=t+(now-t)*.5
                answers.append((uid(qid+':2'),qid,second,rng.choice(peer),t.isoformat()))
    assert len(questions)==200 and len(answers)==350
    print('N0: 35 foros, 260 clientes INT06, 34 gestores. Prevalidacion OK.')
    print('Plan: 200 preguntas (170 locales, 30 generales), 350 respuestas.')
    if input('Escribe CARGAR para continuar: ').strip()!='CARGAR': return
    statement="""BEGIN;
SET LOCAL client_encoding='UTF8';
SET LOCAL standard_conforming_strings=on;
SET LOCAL search_path=public,pg_catalog;
DO $$ BEGIN IF current_database()<>'cafeterias_int_n0' THEN RAISE EXCEPTION 'Base incorrecta'; END IF; END $$;
CREATE TEMP TABLE q4 (LIKE pregunta INCLUDING DEFAULTS) ON COMMIT DROP;
CREATE TEMP TABLE r4 (LIKE respuesta INCLUDING DEFAULTS) ON COMMIT DROP;
"""
    statement+=values('q4','id_pregunta,id_foro,id_usuario,id_campus,contenido,fecha_creacion',questions)
    statement+=values('r4','id_respuesta,id_pregunta,id_usuario,contenido,fecha_creacion',answers)
    statement+="""
INSERT INTO pregunta(id_pregunta,id_foro,id_usuario,id_campus,contenido,fecha_creacion)
SELECT id_pregunta,id_foro,id_usuario,id_campus,contenido,fecha_creacion FROM q4 ON CONFLICT(id_pregunta) DO NOTHING;
INSERT INTO respuesta(id_respuesta,id_pregunta,id_usuario,contenido,fecha_creacion)
SELECT id_respuesta,id_pregunta,id_usuario,contenido,fecha_creacion FROM r4 ON CONFLICT(id_respuesta) DO NOTHING;
DO $$ BEGIN
 IF (SELECT count(*) FROM pregunta p JOIN q4 USING(id_pregunta))<>200 OR (SELECT count(*) FROM respuesta r JOIN r4 USING(id_respuesta))<>350 THEN RAISE EXCEPTION 'Conteos incorrectos'; END IF;
 IF EXISTS(SELECT 1 FROM pregunta p JOIN q4 USING(id_pregunta) JOIN usuario u ON u.id_usuario=p.id_usuario JOIN foro f ON f.id_foro=p.id_foro WHERE p.fecha_creacion<u.fecha_registro OR p.fecha_creacion<f.fecha_creacion OR p.fecha_creacion>now() OR (f.id_establecimiento IS NOT NULL AND p.id_campus IS NOT NULL)) THEN RAISE EXCEPTION 'Pregunta inconsistente'; END IF;
 IF EXISTS(SELECT 1 FROM respuesta r JOIN r4 USING(id_respuesta) JOIN pregunta p ON p.id_pregunta=r.id_pregunta JOIN usuario u ON u.id_usuario=r.id_usuario WHERE r.fecha_creacion<p.fecha_creacion OR r.fecha_creacion<u.fecha_registro OR r.fecha_creacion>now()) THEN RAISE EXCEPTION 'Respuesta inconsistente'; END IF;
END $$;
SELECT CASE WHEN f.id_establecimiento IS NULL THEN 'General' ELSE 'Establecimientos' END AS ambito,count(DISTINCT p.id_foro) AS foros,count(DISTINCT p.id_pregunta) AS preguntas,count(r.id_respuesta) AS respuestas FROM pregunta p JOIN q4 USING(id_pregunta) JOIN foro f ON f.id_foro=p.id_foro LEFT JOIN respuesta r ON r.id_pregunta=p.id_pregunta AND EXISTS(SELECT 1 FROM r4 WHERE r4.id_respuesta=r.id_respuesta) GROUP BY 1 ORDER BY 1;
SELECT 'Preguntas INT06='||count(*) FROM pregunta JOIN q4 USING(id_pregunta);
SELECT 'Respuestas INT06='||count(*) FROM respuesta JOIN r4 USING(id_respuesta);
COMMIT;
"""
    print(p2.sql(0,statement))
    print('CARGA P4 COMPLETADA; publicaciones en N0')

if __name__=='__main__': main()
