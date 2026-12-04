-- INT-03 - Issue #204
-- Conciliacion de datos compartidos.

SELECT
    'campus' AS tabla,
    COUNT(*) AS registros,
    MD5(COALESCE(
        STRING_AGG(
            TO_JSONB(t)::text,
            '' ORDER BY id_campus
        ), ''
    )) AS huella
FROM public.campus t

UNION ALL

SELECT
    'cafeteria',
    COUNT(*),
    MD5(COALESCE(
        STRING_AGG(
            TO_JSONB(t)::text,
            '' ORDER BY id_cafeteria
        ), ''
    ))
FROM public.cafeteria t

UNION ALL

SELECT
    'establecimiento',
    COUNT(*),
    MD5(COALESCE(
        STRING_AGG(
            TO_JSONB(t)::text,
            '' ORDER BY id_establecimiento
        ), ''
    ))
FROM public.establecimiento t

UNION ALL

SELECT
    'categoria',
    COUNT(*),
    MD5(COALESCE(
        STRING_AGG(
            TO_JSONB(t)::text,
            '' ORDER BY id_categoria
        ), ''
    ))
FROM public.categoria t

UNION ALL

SELECT
    'producto',
    COUNT(*),
    MD5(COALESCE(
        STRING_AGG(
            TO_JSONB(t)::text,
            '' ORDER BY id_producto
        ), ''
    ))
FROM public.producto t

UNION ALL

SELECT
    'menu',
    COUNT(*),
    MD5(COALESCE(
        STRING_AGG(
            TO_JSONB(t)::text,
            '' ORDER BY id_establecimiento, id_producto
        ), ''
    ))
FROM public.menu t

UNION ALL

SELECT
    'usuario',
    COUNT(*),
    MD5(COALESCE(
        STRING_AGG(
            TO_JSONB(t)::text,
            '' ORDER BY id_usuario
        ), ''
    ))
FROM public.usuario t

UNION ALL

SELECT
    'rol',
    COUNT(*),
    MD5(COALESCE(
        STRING_AGG(
            TO_JSONB(t)::text,
            '' ORDER BY id_rol
        ), ''
    ))
FROM public.rol t

ORDER BY tabla;