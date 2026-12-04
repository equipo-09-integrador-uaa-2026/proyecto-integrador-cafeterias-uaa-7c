-- INT-03 - Issue #204
-- Comparacion funcional excluyendo marcas temporales.

SELECT
    'menu' AS tabla,
    COUNT(*) AS registros,
    MD5(COALESCE(
        STRING_AGG(
            (TO_JSONB(t) - 'actualizado_en')::text,
            '' ORDER BY id_establecimiento, id_producto
        ), ''
    )) AS huella_funcional
FROM public.menu t

UNION ALL

SELECT
    'usuario',
    COUNT(*),
    MD5(COALESCE(
        STRING_AGG(
            (TO_JSONB(t) - ARRAY[
                'creado_en',
                'fecha_registro'
            ])::text,
            '' ORDER BY id_usuario
        ), ''
    ))
FROM public.usuario t;

-- Identificar columnas temporales existentes.

SELECT
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('menu', 'usuario')
  AND data_type LIKE 'timestamp%'
ORDER BY table_name, column_name;