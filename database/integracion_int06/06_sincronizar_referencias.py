"""INT06: reconcile central user registration dates and role references.
Run after P2, before P3. No password hashes or historical rows are changed.
"""
import json
import subprocess


def sql(n, query):
    result = subprocess.run([
        'docker', 'exec', '-i', f'cafeterias-dat11-n{n}', 'psql', '-X',
        '-U', 'dat11', '-d', f'cafeterias_int_n{n}', '-Atq',
        '-v', 'ON_ERROR_STOP=1', '-P', 'pager=off'
    ], input=query.encode('utf-8'), capture_output=True)
    if result.returncode:
        raise RuntimeError(f'N{n}: {result.stderr.decode(errors="replace")}')
    return result.stdout.decode('utf-8').strip()


def snapshot(n):
    return json.loads(sql(n, """SELECT json_build_object(
      'usuarios', (SELECT json_agg(json_build_array(id_usuario,fecha_registro) ORDER BY id_usuario) FROM usuario),
      'roles', (SELECT json_agg(json_build_array(id_usuario,id_rol,asignado_por,fecha_asignacion) ORDER BY id_usuario,id_rol) FROM usuario_rol));"""))


def literal(x):
    return 'NULL' if x is None else "'" + str(x).replace("'", "''") + "'"


def main():
    central = snapshot(0)
    users = dict(central['usuarios'])
    roles = {(r[0], r[1]): r[2:] for r in central['roles']}
    plans = {}
    for n in (1, 2, 3):
        local = snapshot(n)
        if set(dict(local['usuarios'])) != set(users):
            raise RuntimeError(f'N{n}: different user identities; no automatic reconciliation')
        current = {(r[0], r[1]): r[2:] for r in local['roles']}
        if current.keys() - roles.keys():
            raise RuntimeError(f'N{n}: extra local roles; review manually')
        dates = [(u, d) for u, d in users.items() if dict(local['usuarios'])[u] != d]
        changes = [(u, r, a, d) for (u,r),(a,d) in roles.items() if (u,r) not in current or current[u,r][0] != a]
        plans[n] = dates, changes
        print(f'N{n}: fechas por corregir={len(dates)}; roles por corregir={len(changes)}', flush=True)
    for n, (dates, changes) in plans.items():
        statements = ['BEGIN;', f"DO $$ BEGIN IF current_database() <> 'cafeterias_int_n{n}' THEN RAISE EXCEPTION 'Base incorrecta'; END IF; END $$;"]
        for u,d in dates:
            statements.append(f'UPDATE usuario SET fecha_registro={literal(d)}::timestamptz WHERE id_usuario={literal(u)}::uuid;')
        for u,r,a,d in changes:
            statements.append(f'INSERT INTO usuario_rol(id_usuario,id_rol,asignado_por,fecha_asignacion) VALUES ({literal(u)},{int(r)},{literal(a)},{literal(d)}) ON CONFLICT(id_usuario,id_rol) DO UPDATE SET asignado_por=EXCLUDED.asignado_por;')
        statements.append('COMMIT;')
        sql(n, '\n'.join(statements))
        result = snapshot(n)
        if dict(result['usuarios']) != users or {(r[0],r[1]):r[2] for r in result['roles']} != {k:v[0] for k,v in roles.items()}:
            raise RuntimeError(f'N{n}: reconciliation failed')
        print(f'N{n}: referencias sincronizadas', flush=True)
    print('SINCRONIZACION INT06 COMPLETADA')


if __name__ == '__main__':
    main()
