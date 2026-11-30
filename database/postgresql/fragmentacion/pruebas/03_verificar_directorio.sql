-- DAT-32 / Issue #113. Consultas de verificacion en N0.
-- Ejecutar con psql -v ON_ERROR_STOP=1.
BEGIN READ ONLY;
SELECT current_database() AS base_datos,
       to_regclass('public.directorio_fragmentos') IS NOT NULL AS existe_directorio;
SELECT nombre_fragmento, tabla_logica, id_campus, nodo, base_datos, puerto_local
FROM public.directorio_fragmentos ORDER BY id_campus, tabla_logica;
SELECT c.id_campus, c.nombre, COUNT(d.nombre_fragmento) AS fragmentos
FROM public.campus c LEFT JOIN public.directorio_fragmentos d ON c.id_campus = d.id_campus
GROUP BY c.id_campus, c.nombre ORDER BY c.id_campus;
SELECT tabla_logica, tipo_fragmentacion, COUNT(*) AS fragmentos,
       COUNT(DISTINCT nodo) AS nodos
FROM public.directorio_fragmentos
GROUP BY tabla_logica, tipo_fragmentacion ORDER BY tabla_logica;
COMMIT;
