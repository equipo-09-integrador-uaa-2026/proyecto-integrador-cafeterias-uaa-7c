"""INT-06 P2: identidades sinteticas centrales y referencias de fragmentos."""
from __future__ import annotations

import json
import re
import subprocess
import unicodedata
from collections import Counter, defaultdict
from getpass import getpass
from uuid import NAMESPACE_URL, uuid5

from pwdlib import PasswordHash

ADMIN = '4ddba49c-4373-431e-a1eb-b63eb903d031'
DOMAIN = '@example.invalid'
SLOTS = {'cafeteria del 47': 31, 'cafeteria central': 46,
         'cafeteria sur': 23, 'cafeteria norte': 46,
         'cafeteria um': 31, 'cafeteria infoteca': 23,
         'cafeteria la posta': 30, 'cafeteria campus sur': 30}


def slug(value):
    return re.sub(r'[^a-z0-9]+', '.', unicodedata.normalize('NFKD', value)
                  .encode('ascii', 'ignore').decode().lower()).strip('.')


def uid(key):
    return str(uuid5(NAMESPACE_URL, 'cafeterias-uaa:int06:p2:' + key))


def literal(value):
    if value is None:
        return 'NULL'
    if isinstance(value, int):
        return str(value)
    return "'" + str(value).replace("'", "''") + "'"


def sql(n, command):
    result = subprocess.run(
        ['docker', 'exec', '-i', f'cafeterias-dat11-n{n}', 'psql', '-X',
         '-U', 'dat11', '-d', f'cafeterias_int_n{n}', '-qAt',
         '-v', 'ON_ERROR_STOP=1', '-P', 'pager=off'],
        input=command.encode('utf-8'), stdout=subprocess.PIPE,
        stderr=subprocess.PIPE, check=False)
    if result.returncode:
        raise RuntimeError(f'N{n}: ' + result.stderr.decode('utf-8', errors='replace'))
    return result.stdout.decode('utf-8').strip()


def rows(n, query):
    return json.loads(sql(n, 'SELECT COALESCE(json_agg(t), \'[]\'::json) FROM (' + query + ') t;'))


CATALOG = '''SELECT e.id_establecimiento::text AS id, e.nombre AS local,
 c.id_cafeteria::text AS cafeteria_id, c.nombre AS cafeteria, c.id_campus AS campus
 FROM establecimiento e JOIN cafeteria c USING(id_cafeteria)
 ORDER BY c.id_campus,c.nombre,e.nombre'''
ASSIGN = '''SELECT ue.id_usuario::text AS usuario, ue.id_establecimiento::text AS local,
 u.correo, EXISTS(SELECT 1 FROM usuario_rol r WHERE r.id_usuario=u.id_usuario
 AND r.id_rol=2) AS gestor FROM usuario_establecimiento ue JOIN usuario u USING(id_usuario)
 ORDER BY ue.id_establecimiento,ue.id_usuario'''
ADMINS = "SELECT id_usuario::text AS id FROM usuario_rol WHERE id_rol=3 ORDER BY id_usuario"


def plan(catalog, assignments):
    groups = defaultdict(list)
    for e in catalog:
        groups[e['cafeteria_id']].append(e)
    if len(catalog) != 34 or len(groups) != 8:
        raise ValueError('P1 no contiene 8 cafeterias y 34 establecimientos')
    if Counter(e['campus'] for e in catalog) != {1:26,2:4,3:4}:
        raise ValueError('Distribucion de campus inesperada')
    assigned = defaultdict(list)
    for a in assignments:
        if not a['gestor']:
            raise ValueError('Asignacion sin rol gestor existente; revisar')
        assigned[a['local']].append(a['usuario'])
    if any(len(v) > 1 for v in assigned.values()):
        raise ValueError('Hay un local con varios gestores; no se revocaran automaticamente')
    users = []
    def add(id_, name, email, campus, kind, local=None):
        users.append(dict(id=id_, nombre=name, correo=email+DOMAIN,
                          campus=campus, tipo=kind, local=local))
    add(ADMIN, 'Administrador General Demo', 'admin.general', None, 'admin')
    for g in groups.values():
        cafe = g[0]['cafeteria']; campus = g[0]['campus']; code = slug(cafe)
        count = SLOTS[code.replace('.', ' ')]
        if count < len(g):
            raise ValueError('Cantidad insuficiente de clientes')
        for i in range(1,count+1):
            add(uid(f'cliente:{code}:{i}'), f'Cliente Demo {cafe} {i:02d}',
                f'cliente.{code}.{i:02d}', campus, 'cliente')
        for e in g:
            eid=e['id']; code_e=slug(e['local'])
            add(assigned[eid][0] if assigned[eid] else uid('gestor:'+eid),
                'Gestor Demo '+e['local'], 'gestor.'+code_e,
                campus, 'gestor', eid)
    if len({u['id'] for u in users}) != 295 or len({u['correo'] for u in users}) != 295:
        raise ValueError('Identidades duplicadas o gestor compartido')
    return users


def password(label):
    first = getpass(f'Contrasena demo {label}: ')
    if len(first) < 12 or first != getpass('Confirmar: '):
        raise ValueError('Contrasena demasiado corta o confirmacion diferente')
    return first


def stage(n, users, hashes, apply=False):
    vals = []
    for u in users:
        h = hashes.get(u['id'], '!') if n==0 else '!'
        vals.append('('+','.join(map(literal, [u['id'],u['nombre'],u['correo'],h,
                                                u['campus'],u['tipo'],u['local']]))+')')
    begin = f'''BEGIN;
SET LOCAL client_encoding='UTF8';
SET LOCAL standard_conforming_strings=on;
SET LOCAL search_path=public,pg_catalog;
CREATE TEMP TABLE int06_usuario(id uuid PRIMARY KEY,nombre text,correo text UNIQUE,
 hash text,campus smallint,tipo text,local uuid) ON COMMIT DROP;
INSERT INTO int06_usuario VALUES {','.join(vals)};
DO $$ BEGIN
 IF current_database() <> 'cafeterias_int_n{n}' THEN RAISE EXCEPTION 'Base incorrecta'; END IF;
 IF (SELECT count(*) FROM establecimiento)<>34 THEN RAISE EXCEPTION 'Catalogo incompleto'; END IF;
 IF EXISTS(SELECT 1 FROM usuario_rol WHERE id_rol=3 AND id_usuario<>'{ADMIN}') THEN RAISE EXCEPTION 'Otro administrador general existente'; END IF;
 IF EXISTS(SELECT 1 FROM usuario u JOIN int06_usuario s ON lower(u.correo)=lower(s.correo) AND u.id_usuario<>s.id) THEN RAISE EXCEPTION 'Correo ocupado por otra identidad'; END IF;
 IF EXISTS(SELECT 1 FROM usuario_establecimiento a WHERE NOT EXISTS(SELECT 1 FROM int06_usuario s WHERE s.local=a.id_establecimiento AND s.id=a.id_usuario)) THEN RAISE EXCEPTION 'Asignacion previa distinta del plan central'; END IF;
 IF EXISTS(SELECT 1 FROM int06_usuario s JOIN usuario u ON u.id_usuario=s.id WHERE s.tipo='cliente' AND lower(u.correo)<>s.correo) THEN RAISE EXCEPTION 'UUID cliente ocupado'; END IF;
END $$;
'''
    if not apply:
        return begin+'ROLLBACK; SELECT \'Prevalidacion OK\';'
    # Preserve old registration dates, even for reused synthetic accounts.
    # Central authentication only: fragment hashes are not copied or overwritten.
    update = 'nombre=EXCLUDED.nombre,correo=EXCLUDED.correo,id_campus_origen=COALESCE(EXCLUDED.id_campus_origen,usuario.id_campus_origen)'
    if n==0:
        update += ',password_hash=EXCLUDED.password_hash'
    body = f'''INSERT INTO usuario(id_usuario,nombre,correo,password_hash,id_campus_origen,fecha_registro)
 SELECT id,nombre,correo,hash,campus,'2026-07-20 08:00:00-06'::timestamptz FROM int06_usuario
 ON CONFLICT(id_usuario) DO UPDATE SET {update};
'''
    # Preserve role histories, log only newly inserted roles in central node.
    body += f'''WITH nuevos AS (
 INSERT INTO usuario_rol(id_usuario,id_rol,fecha_asignacion,asignado_por)
 SELECT s.id,r.rol,CASE WHEN r.rol=1 THEN u.fecha_registro ELSE CURRENT_TIMESTAMP END,
 CASE WHEN r.rol=2 THEN '{ADMIN}'::uuid ELSE NULL END
 FROM int06_usuario s JOIN usuario u ON u.id_usuario=s.id
 CROSS JOIN LATERAL (SELECT 1 AS rol UNION ALL SELECT 2 WHERE s.tipo='gestor' UNION ALL SELECT 3 WHERE s.tipo='admin') r
 ON CONFLICT(id_usuario,id_rol) DO NOTHING RETURNING *
 ) INSERT INTO historial_roles(id_usuario,id_rol,accion,realizado_por,fecha_hora)
 SELECT id_usuario,id_rol,'ASIGNADO',asignado_por,fecha_asignacion FROM nuevos;
 INSERT INTO usuario_establecimiento(id_usuario,id_establecimiento)
 SELECT s.id,s.local FROM int06_usuario s WHERE s.local IS NOT NULL
 AND NOT EXISTS(SELECT 1 FROM usuario_establecimiento a WHERE a.id_usuario=s.id AND a.id_establecimiento=s.local);
 DO $$ BEGIN
 IF (SELECT count(*) FROM usuario_rol WHERE id_rol=3)<>1 THEN RAISE EXCEPTION 'Administrador general no unico'; END IF;
 IF (SELECT count(*) FROM usuario_establecimiento)<>34 THEN RAISE EXCEPTION 'Asignaciones distintas de 34'; END IF;
 IF EXISTS(SELECT 1 FROM establecimiento e LEFT JOIN usuario_establecimiento a USING(id_establecimiento) GROUP BY e.id_establecimiento HAVING count(a.id_usuario)<>1) THEN RAISE EXCEPTION 'Local sin gestor unico'; END IF;
 IF (SELECT count(*) FROM int06_usuario s JOIN usuario u ON u.id_usuario=s.id WHERE s.tipo='cliente')<>260 THEN RAISE EXCEPTION 'Clientes incompletos'; END IF;
 IF EXISTS(SELECT 1 FROM int06_usuario s WHERE NOT EXISTS(SELECT 1 FROM usuario_rol r WHERE r.id_usuario=s.id AND r.id_rol=1) OR (s.tipo='gestor' AND NOT EXISTS(SELECT 1 FROM usuario_rol r WHERE r.id_usuario=s.id AND r.id_rol=2))) THEN RAISE EXCEPTION 'Roles incompletos'; END IF;
 END $$;
 SELECT 'Clientes demo='||count(*) FROM int06_usuario WHERE tipo='cliente';
 SELECT 'Gestores demo='||count(*) FROM int06_usuario WHERE tipo='gestor';
 SELECT 'Administrador general='||count(*) FROM usuario_rol WHERE id_rol=3;
 SELECT 'Usuarios totales='||count(*) FROM usuario;
 SELECT 'Asignaciones='||count(*) FROM usuario_establecimiento;
 SELECT 'Historial roles total='||count(*) FROM historial_roles;
 COMMIT;
'''
    return begin+body


def main():
    catalog=rows(0,CATALOG)
    if rows(0,ADMINS)!=[{'id':ADMIN}]:
        raise ValueError('Administrador general central distinto del esperado')
    users=plan(catalog,rows(0,ASSIGN))
    for n in range(4):
        if rows(n,CATALOG)!=catalog:
            raise ValueError(f'Catalogo N{n} difiere de N0')
        print(f'N{n}: {sql(n,stage(n,users,{},False))}',flush=True)
    print('Plan: 260 clientes, 34 gestores, 1 administrador general existente.')
    print('Las cuentas reutilizadas cambian correo y contrasena en N0. UUID conservados.')
    if input('Escribe CARGAR para continuar: ').strip()!='CARGAR':
        print('Cancelado sin cambios.');return
    passwords={k:password(k) for k in ('cliente','gestor','admin')}
    hasher=PasswordHash.recommended()
    hashes={}
    print('Generando hashes Argon2id individuales (solo N0)...',flush=True)
    for i,u in enumerate(users,1):
        hashes[u['id']]=hasher.hash(passwords[u['tipo']])
        if i%50==0 or i==len(users):
            print(f'Hashes preparados: {i}/{len(users)}',flush=True)
    del passwords
    for n in range(4):
        print(f'\n===== P2 N{n} =====',flush=True)
        print(sql(n,stage(n,users,hashes,True)),flush=True)
    print('\nCuentas de demostracion (sin contrasenas):')
    for k in ('cliente','gestor','admin'):
        for campus in (1,2,3) if k!='admin' else (None,):
            u=next(u for u in users if u['tipo']==k and u['campus']==campus)
            print(f'{k}: {u["correo"]}')
    print('CARGA P2 COMPLETADA')


if __name__=='__main__':
    main()
