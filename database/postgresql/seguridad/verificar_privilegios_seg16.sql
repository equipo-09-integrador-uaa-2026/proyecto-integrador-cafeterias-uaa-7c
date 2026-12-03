
\set ON_ERROR_STOP on
\pset pager off

BEGIN READ ONLY;

\echo === SEG16: ENTORNO ===

SELECT current_database() AS base,
       current_user AS auditor,
       current_setting('server_version') AS version;

\echo === SEG16: EXISTENCIA Y ATRIBUTOS DE ROLES ===

WITH esperados(nombre) AS (
    VALUES
        ('cafeterias_api'),
        ('cafeterias_auth'),
        ('cafeterias_writer'),
        ('cafeterias_pedidos'),
        ('cafeterias_foros'),
        ('cafeterias_foros_writer'),
        ('cafeterias_registro'),
        ('cafeterias_responsables'),
        ('cafeterias_indicadores'),
        ('cafeterias_analitica'),
        ('cafeterias_registro_owner'),
        ('cafeterias_responsables_owner')
)
SELECT e.nombre,
       r.oid IS NOT NULL AS existe,
       r.rolcanlogin AS login,
       r.rolsuper AS superusuario,
       r.rolcreatedb AS crea_bd,
       r.rolcreaterole AS crea_roles,
       r.rolreplication AS replicacion,
       r.rolbypassrls AS bypass_rls,
       r.rolinherit AS hereda
FROM esperados e
LEFT JOIN pg_roles r ON r.rolname = e.nombre
ORDER BY e.nombre;

\echo === SEG16: MEMBRESIAS DIRECTAS ===

SELECT miembro.rolname AS miembro,
       grupo.rolname AS pertenece_a,
       m.admin_option
FROM pg_auth_members m
JOIN pg_roles miembro ON miembro.oid = m.member
JOIN pg_roles grupo ON grupo.oid = m.roleid
WHERE miembro.rolname LIKE 'cafeterias_%'
   OR grupo.rolname LIKE 'cafeterias_%'
ORDER BY miembro.rolname, grupo.rolname;

\echo === SEG16: ACCESO EFECTIVO A ESQUEMAS ===

SELECT r.rolname,
       n.nspname AS esquema,
       has_schema_privilege(r.oid, n.oid, 'USAGE') AS uso,
       has_schema_privilege(r.oid, n.oid, 'CREATE') AS crear
FROM pg_roles r
CROSS JOIN pg_namespace n
WHERE r.rolname LIKE 'cafeterias_%'
  AND n.nspname IN ('public', 'analitica')
ORDER BY r.rolname, n.nspname;

\echo === SEG16: PERMISOS EFECTIVOS DE TABLAS ===

WITH permisos AS (
    SELECT r.rolname,
           n.nspname AS esquema,
           c.relname AS objeto,
           has_table_privilege(r.oid, c.oid, 'SELECT') AS lectura,
           has_table_privilege(r.oid, c.oid, 'INSERT') AS insertar,
           has_table_privilege(r.oid, c.oid, 'UPDATE') AS actualizar,
           has_table_privilege(r.oid, c.oid, 'DELETE') AS eliminar,
           has_table_privilege(r.oid, c.oid, 'TRUNCATE') AS truncar
    FROM pg_roles r
    CROSS JOIN pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE r.rolname LIKE 'cafeterias_%'
      AND n.nspname IN ('public', 'analitica')
      AND c.relkind IN ('r', 'p', 'v', 'm', 'f')
)
SELECT *
FROM permisos
WHERE lectura OR insertar OR actualizar
   OR eliminar OR truncar
ORDER BY rolname, esquema, objeto;

\echo === SEG16: PERMISOS EFECTIVOS POR COLUMNAS ===

WITH permisos AS (
    SELECT r.rolname,
           n.nspname AS esquema,
           c.relname AS tabla,
           a.attname AS columna,
           has_column_privilege(
               r.oid, c.oid, a.attnum, 'SELECT'
           ) AS lectura,
           has_column_privilege(
               r.oid, c.oid, a.attnum, 'INSERT'
           ) AS insertar,
           has_column_privilege(
               r.oid, c.oid, a.attnum, 'UPDATE'
           ) AS actualizar
    FROM pg_roles r
    CROSS JOIN pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    JOIN pg_attribute a ON a.attrelid = c.oid
    WHERE r.rolname LIKE 'cafeterias_%'
      AND n.nspname IN ('public', 'analitica')
      AND c.relkind IN ('r', 'p', 'v', 'm', 'f')
      AND a.attnum > 0
      AND NOT a.attisdropped
)
SELECT rolname, esquema, tabla,
       string_agg(columna, ', ' ORDER BY columna)
           FILTER (WHERE lectura) AS columnas_select,
       string_agg(columna, ', ' ORDER BY columna)
           FILTER (WHERE insertar) AS columnas_insert,
       string_agg(columna, ', ' ORDER BY columna)
           FILTER (WHERE actualizar) AS columnas_update
FROM permisos
WHERE lectura OR insertar OR actualizar
GROUP BY rolname, esquema, tabla
ORDER BY rolname, esquema, tabla;

\echo === SEG16: FUNCIONES Y PROCEDIMIENTOS ===

SELECT r.rolname,
       p.oid::regprocedure AS rutina,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS propietario
FROM pg_roles r
CROSS JOIN pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE r.rolname LIKE 'cafeterias_%'
  AND n.nspname = 'public'
  AND p.prokind IN ('f', 'p')
  AND has_function_privilege(r.oid, p.oid, 'EXECUTE')
ORDER BY r.rolname, p.oid::regprocedure::text;

\echo === SEG16: FUNCIONES PRIVILEGIADAS ===

SELECT p.oid::regprocedure AS rutina,
       pg_get_userbyid(p.proowner) AS propietario,
       r.rolcanlogin AS propietario_login,
       r.rolsuper AS propietario_superusuario,
       p.proconfig AS configuracion,
       EXISTS (
           SELECT 1
           FROM aclexplode(
               COALESCE(p.proacl, acldefault('f', p.proowner))
           ) a
           WHERE a.grantee = 0
             AND a.privilege_type = 'EXECUTE'
       ) AS public_execute
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_roles r ON r.oid = p.proowner
WHERE n.nspname = 'public'
  AND p.prosecdef
ORDER BY p.oid::regprocedure::text;

\echo === SEG16: VERIFICACIONES DE PERMISOS ===

WITH casos(numero, rol, objeto, columna, permiso, esperado) AS (
    VALUES
      (1, 'cafeterias_api', 'public.producto',
          'nombre', 'SELECT', true),
      (2, 'cafeterias_api', 'public.producto',
          'nombre', 'UPDATE', false),
      (3, 'cafeterias_api', 'public.usuario',
          'password_hash', 'SELECT', false),
      (4, 'cafeterias_auth', 'public.usuario',
          'password_hash', 'SELECT', true),
      (5, 'cafeterias_auth', 'public.usuario',
          'password_hash', 'UPDATE', false),
      (6, 'cafeterias_writer', 'public.producto',
          'nombre', 'UPDATE', true),
      (7, 'cafeterias_writer', 'public.menu',
          'precio', 'UPDATE', true),
      (8, 'cafeterias_writer', 'public.usuario',
          'password_hash', 'SELECT', false),
      (9, 'cafeterias_writer', 'public.usuario_rol',
          'id_rol', 'INSERT', false),
      (10, 'cafeterias_pedidos', 'public.pedido',
          'total', 'UPDATE', true),
      (11, 'cafeterias_pedidos', 'public.pedido',
          'estado', 'UPDATE', false),
      (12, 'cafeterias_foros', 'public.pregunta',
          NULL, 'SELECT', true),
      (13, 'cafeterias_foros', 'public.pregunta',
          NULL, 'INSERT', false),
      (14, 'cafeterias_foros_writer', 'public.usuario',
          'password_hash', 'SELECT', false),
      (15, 'cafeterias_registro', 'public.usuario',
          'correo', 'INSERT', false),
      (16, 'cafeterias_responsables', 'public.usuario_rol',
          'id_rol', 'INSERT', false),
      (17, 'cafeterias_indicadores', 'public.pedido',
          'estado', 'SELECT', true),
      (18, 'cafeterias_indicadores', 'public.pedido',
          'estado', 'UPDATE', false),
      (19, 'cafeterias_indicadores', 'public.usuario',
          'password_hash', 'SELECT', false),
      (20, 'cafeterias_analitica', 'public.usuario',
          'password_hash', 'SELECT', false)
),
resultados AS (
    SELECT c.*,
           CASE
               WHEN r.oid IS NULL
                 OR to_regclass(c.objeto) IS NULL
                   THEN NULL
               WHEN c.columna IS NULL
                   THEN has_table_privilege(
                       r.oid, to_regclass(c.objeto), c.permiso
                   )
               WHEN a.attnum IS NULL THEN NULL
               ELSE has_column_privilege(
                   r.oid, to_regclass(c.objeto),
                   a.attnum, c.permiso
               )
           END AS obtenido
    FROM casos c
    LEFT JOIN pg_roles r ON r.rolname = c.rol
    LEFT JOIN pg_attribute a
      ON a.attrelid = to_regclass(c.objeto)
     AND a.attname = c.columna
     AND NOT a.attisdropped
)
SELECT numero, rol, objeto, columna,
       permiso, esperado, obtenido,
       CASE
           WHEN obtenido IS NULL THEN 'NO_VERIFICADO'
           WHEN obtenido = esperado THEN 'PASS'
           ELSE 'FAIL'
       END AS resultado
FROM resultados
ORDER BY numero;


WITH casos(rol, funcion, esperado) AS (
    VALUES
      (
        'cafeterias_registro',
        'public.registrar_usuario_general(varchar,varchar,text,smallint)',
        true
      ),
      (
        'cafeterias_api',
        'public.registrar_usuario_general(varchar,varchar,text,smallint)',
        false
      ),
      (
        'cafeterias_responsables',
        'public.buscar_usuario_responsable(uuid,text)',
        true
      ),
      (
        'cafeterias_responsables',
        'public.listar_responsables(uuid,uuid)',
        true
      ),
      (
        'cafeterias_responsables',
        'public.asignar_responsable(uuid,uuid,uuid)',
        true
      ),
      (
        'cafeterias_responsables',
        'public.revocar_responsable(uuid,uuid,uuid)',
        true
      ),
      (
        'cafeterias_responsables',
        'public._exigir_admin_general(uuid)',
        false
      ),
      (
        'cafeterias_api',
        'public.asignar_responsable(uuid,uuid,uuid)',
        false
      ),
      (
        'cafeterias_writer',
        'public.asignar_responsable(uuid,uuid,uuid)',
        false
      ),
      (
        'cafeterias_registro',
        'public.asignar_responsable(uuid,uuid,uuid)',
        false
      )
),
resultados AS (
    SELECT c.*,
           CASE
               WHEN r.oid IS NULL
                 OR to_regprocedure(c.funcion) IS NULL
                   THEN NULL
               ELSE has_function_privilege(
                   r.oid,
                   to_regprocedure(c.funcion),
                   'EXECUTE'
               )
           END AS obtenido
    FROM casos c
    LEFT JOIN pg_roles r ON r.rolname = c.rol
)
SELECT rol, funcion, esperado, obtenido,
       CASE
           WHEN obtenido IS NULL THEN 'NO_VERIFICADO'
           WHEN obtenido = esperado THEN 'PASS'
           ELSE 'FAIL'
       END AS resultado
FROM resultados;

\echo === SEG16: FIN DE AUDITORIA ===
ROLLBACK;
