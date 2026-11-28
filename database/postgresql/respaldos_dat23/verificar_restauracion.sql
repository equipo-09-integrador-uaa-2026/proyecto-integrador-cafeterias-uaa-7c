-- DAT-23 / Issue #92. Ejecutar en ambas bases, sin escrituras concurrentes.
BEGIN ISOLATION LEVEL REPEATABLE READ;
SET LOCAL TIME ZONE 'UTC';
SELECT current_database() AS base_datos,
 (SELECT count(*) FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE') AS tablas,
 (SELECT count(*) FROM pg_indexes WHERE schemaname='public' AND indexname LIKE 'idx_%') AS indices,
 (SELECT count(*) FROM pg_constraint WHERE connamespace='public'::regnamespace) AS restricciones,
 (SELECT count(*) FROM pg_proc WHERE pronamespace='public'::regnamespace AND prokind='f') AS funciones,
 (SELECT count(*) FROM pg_proc WHERE pronamespace='public'::regnamespace AND prokind='p') AS procedimientos,
 (SELECT count(*) FROM pg_trigger WHERE NOT tgisinternal AND tgrelid IN (SELECT oid FROM pg_class WHERE relnamespace='public'::regnamespace)) AS triggers;
CREATE TEMP TABLE verificacion_dat23_repro (tabla text, registros bigint, huella_md5 text) ON COMMIT DROP;
DO $$
DECLARE t record;
BEGIN
 FOR t IN SELECT table_name FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE' LOOP
  EXECUTE format('INSERT INTO verificacion_dat23_repro SELECT %L, count(*), md5(COALESCE(string_agg(to_jsonb(x)::text, E''\n'' ORDER BY to_jsonb(x)::text COLLATE "C"), '''')) FROM public.%I x', t.table_name,t.table_name);
 END LOOP;
END $$;
SELECT * FROM verificacion_dat23_repro ORDER BY tabla;
SELECT current_database() AS base_datos, count(*) AS tablas_verificadas, sum(registros) AS registros_totales, md5(string_agg(tabla || ':' || registros || ':' || huella_md5, '|' ORDER BY tabla)) AS huella_global FROM verificacion_dat23_repro;
ROLLBACK;
