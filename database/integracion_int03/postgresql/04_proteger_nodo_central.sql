
-- INT-03 - Issue #204
-- Proteger el nodo central contra pedidos locales.

BEGIN;

DO $$
BEGIN
    IF current_database() <> 'cafeterias_int_n0' THEN
        RAISE EXCEPTION
            'Este script solo puede ejecutarse en N0 de INT-03';
    END IF;
END;
$$;

ALTER TABLE public.pedido
ADD CONSTRAINT chk_int03_n0_sin_pedidos
CHECK (FALSE);

COMMIT;

SELECT conname,
       pg_get_constraintdef(oid) AS restriccion,
       convalidated
FROM pg_constraint
WHERE conname = 'chk_int03_n0_sin_pedidos';
