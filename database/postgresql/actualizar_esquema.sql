-- CAFETERÍAS UAA | Issue #80 | PostgreSQL 18
-- actualizar_esquema.sql: migración única del esquema inicial al consolidado.
-- Ejecutar con el propietario de las tablas, sin clientes escribiendo.
-- Hacer respaldo previo si existen datos que se deban conservar.
-- No ejecutar sobre bases fragmentadas ni sobre una instalación ya actualizada.
-- Si FAQ contiene registros, aborta: su migración requiere una decisión previa.
-- DAT-07, DAT-06 y DAT-08 se instalan después, por separado.
BEGIN;
SET LOCAL search_path TO public, pg_catalog;
SET LOCAL lock_timeout TO '10s';

-- 01. Verificación previa: exigir las 17 tablas originales, con FAQ opcional.
DO $$
DECLARE
    v_esperadas TEXT[] := ARRAY['campus', 'cafeteria', 'establecimiento', 'usuario', 'rol', 'usuario_rol', 'usuario_establecimiento', 'historial_roles', 'categoria', 'producto', 'menu', 'pedido', 'detalle_pedido', 'historial_pedido', 'cargo_pendiente', 'pago', 'movimiento_cargo'];
    v_tablas TEXT[];
BEGIN
    IF current_database() <> 'cafeterias_uaa_dev' THEN
        RAISE EXCEPTION 'Seleccionar cafeterias_uaa_dev antes de migrar';
    END IF;
    SELECT array_agg(table_name::text) INTO v_tablas
    FROM information_schema.tables
    WHERE table_schema = 'public' AND table_type = 'BASE TABLE';
    IF v_tablas IS NULL OR NOT (v_esperadas <@ v_tablas)
       OR NOT (v_tablas <@ (v_esperadas || ARRAY['faq']::text[])) THEN
        RAISE EXCEPTION 'Esquema de origen inesperado; revisar antes de migrar';
    END IF;
END;
$$;

LOCK TABLE campus, cafeteria, establecimiento, usuario, rol, usuario_rol, usuario_establecimiento, historial_roles, categoria, producto, menu, pedido, detalle_pedido, historial_pedido, cargo_pendiente, pago, movimiento_cargo IN ACCESS EXCLUSIVE MODE;

DO $$
BEGIN
    IF to_regclass('public.faq') IS NOT NULL THEN
        EXECUTE 'LOCK TABLE public.faq IN ACCESS EXCLUSIVE MODE';
        IF EXISTS (SELECT 1 FROM public.faq) THEN
            RAISE EXCEPTION 'FAQ contiene información; no se eliminará';
        END IF;
        DROP TABLE public.faq;
    END IF;
    IF EXISTS (SELECT 1 FROM usuario_establecimiento GROUP BY id_establecimiento HAVING count(*) > 3) THEN
        RAISE EXCEPTION 'Existen establecimientos con más de tres asignaciones';
    END IF;
    IF EXISTS (SELECT 1 FROM pedido p JOIN establecimiento e USING(id_establecimiento)
        JOIN cafeteria c USING(id_cafeteria) WHERE p.id_campus IS DISTINCT FROM c.id_campus) THEN
        RAISE EXCEPTION 'Existen pedidos con campus incoherente';
    END IF;
    IF EXISTS (SELECT 1 FROM cargo_pendiente c JOIN pedido p USING(id_pedido)
        WHERE c.id_usuario IS DISTINCT FROM p.id_usuario) THEN
        RAISE EXCEPTION 'Existen cargos asociados a otro usuario';
    END IF;
    IF EXISTS (SELECT 1 FROM detalle_pedido d JOIN pedido p USING(id_pedido)
        WHERE NOT EXISTS (SELECT 1 FROM menu m WHERE m.id_establecimiento=p.id_establecimiento AND m.id_producto=d.id_producto)) THEN
        RAISE EXCEPTION 'Detalles sin menú actual; revisar si son históricos antes de migrar';
    END IF;
END;
$$;

-- 02. Comentarios opcionales por línea de pedido.
ALTER TABLE detalle_pedido ADD COLUMN comentario TEXT;

-- 03. Controles de integridad: mismas definiciones que crear_bd.sql.
CREATE OR REPLACE FUNCTION fn_proteger_campus_cafeteria()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.id_campus IS DISTINCT FROM OLD.id_campus THEN
        RAISE EXCEPTION 'No se permite cambiar el campus de una cafetería'
            USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_proteger_campus_cafeteria
BEFORE UPDATE OF id_campus ON cafeteria
FOR EACH ROW
EXECUTE FUNCTION fn_proteger_campus_cafeteria();

CREATE OR REPLACE FUNCTION fn_proteger_cafeteria_establecimiento()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.id_cafeteria IS DISTINCT FROM OLD.id_cafeteria THEN
        RAISE EXCEPTION 'No se permite cambiar la cafetería de un establecimiento'
            USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_proteger_cafeteria_establecimiento
BEFORE UPDATE OF id_cafeteria ON establecimiento
FOR EACH ROW
EXECUTE FUNCTION fn_proteger_cafeteria_establecimiento();

CREATE OR REPLACE FUNCTION fn_validar_limite_administradores()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_total INTEGER;
BEGIN
    -- Si el establecimiento no cambia, no aumenta el total.
    IF TG_OP = 'UPDATE' THEN
        IF NEW.id_establecimiento = OLD.id_establecimiento THEN
            RETURN NEW;
        END IF;
    END IF;

    -- Serializar altas y traslados mediante una nueva versión de la fila padre.
    -- En READ COMMITTED se vuelve a contar después de esperar; en aislamientos
    -- con snapshot fijo puede producirse un conflicto de serialización (40001).
    -- La conexión que asigna administradores requiere permiso para este UPDATE.
    UPDATE public.establecimiento
    SET activo = activo
    WHERE id_establecimiento = NEW.id_establecimiento;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El establecimiento indicado no existe'
            USING ERRCODE = '23503';
    END IF;

    -- Contar las asignaciones existentes.
    SELECT COUNT(*)
    INTO v_total
    FROM public.usuario_establecimiento
    WHERE id_establecimiento = NEW.id_establecimiento;

    -- Impedir una cuarta asignación.
    IF v_total >= 3 THEN
        RAISE EXCEPTION
            'El establecimiento ya tiene el máximo de 3 administradores'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_limite_administradores
BEFORE INSERT OR UPDATE OF id_establecimiento
ON usuario_establecimiento
FOR EACH ROW
EXECUTE FUNCTION fn_validar_limite_administradores();

CREATE OR REPLACE FUNCTION fn_validar_campus_pedido()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_campus SMALLINT;
BEGIN
    -- Obtener el campus al que pertenece el establecimiento.
    SELECT c.id_campus
    INTO v_id_campus
    FROM public.establecimiento e
    INNER JOIN public.cafeteria c
        ON c.id_cafeteria = e.id_cafeteria
    WHERE e.id_establecimiento = NEW.id_establecimiento;

    -- Comprobar que el establecimiento exista.
    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El establecimiento indicado no existe'
            USING ERRCODE = '23503';
    END IF;

    -- Comprobar que ambos campus coincidan.
    IF NEW.id_campus IS DISTINCT FROM v_id_campus THEN
        RAISE EXCEPTION
            'El campus del pedido no coincide con el campus del establecimiento'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_campus_pedido
BEFORE INSERT OR UPDATE OF id_campus, id_establecimiento
ON pedido
FOR EACH ROW
EXECUTE FUNCTION fn_validar_campus_pedido();

CREATE OR REPLACE FUNCTION fn_proteger_origen_pedido()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.id_usuario IS DISTINCT FROM OLD.id_usuario
       OR NEW.id_establecimiento IS DISTINCT FROM OLD.id_establecimiento
       OR NEW.id_campus IS DISTINCT FROM OLD.id_campus
    THEN
        RAISE EXCEPTION
            'No se permite modificar el usuario, establecimiento o campus del pedido'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_proteger_origen_pedido
BEFORE UPDATE OF id_usuario, id_establecimiento, id_campus
ON pedido
FOR EACH ROW
EXECUTE FUNCTION fn_proteger_origen_pedido();

CREATE OR REPLACE FUNCTION fn_validar_producto_pedido()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_establecimiento UUID;
BEGIN
    -- Obtener el establecimiento asociado al pedido.
    SELECT id_establecimiento
    INTO v_id_establecimiento
    FROM public.pedido
    WHERE id_pedido = NEW.id_pedido;

    -- Comprobar que el pedido exista.
    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El pedido indicado no existe'
            USING ERRCODE = '23503';
    END IF;

    -- Comprobar que el producto pertenezca al menú.
    IF NOT EXISTS (
        SELECT 1
        FROM public.menu
        WHERE id_establecimiento = v_id_establecimiento
          AND id_producto = NEW.id_producto
    ) THEN
        RAISE EXCEPTION
            'El producto no pertenece al menú del establecimiento'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_producto_pedido
BEFORE INSERT OR UPDATE OF id_pedido, id_producto
ON detalle_pedido
FOR EACH ROW
EXECUTE FUNCTION fn_validar_producto_pedido();

CREATE OR REPLACE FUNCTION fn_validar_usuario_cargo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_usuario UUID;
BEGIN
    -- Obtener el usuario propietario del pedido.
    SELECT id_usuario
    INTO v_id_usuario
    FROM public.pedido
    WHERE id_pedido = NEW.id_pedido;

    -- Comprobar que el pedido exista.
    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El pedido asociado al cargo no existe'
            USING ERRCODE = '23503';
    END IF;

    -- Comprobar que el usuario del cargo sea el propietario.
    IF NEW.id_usuario IS DISTINCT FROM v_id_usuario THEN
        RAISE EXCEPTION
            'El usuario del cargo no coincide con el usuario del pedido'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_usuario_cargo
BEFORE INSERT OR UPDATE OF id_pedido, id_usuario
ON cargo_pendiente
FOR EACH ROW
EXECUTE FUNCTION fn_validar_usuario_cargo();

-- 04. Sistema de foros.
-- 06.1. Un foro general (NULL) y un foro por establecimiento.
-- El nombre del foro particular se obtiene de establecimiento.nombre.
-- La FK se almacena aquí, no en establecimiento, para evitar un ciclo.
CREATE TABLE foro (
    id_foro            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_establecimiento UUID REFERENCES establecimiento(id_establecimiento),
    fecha_creacion     TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_foro_establecimiento
        UNIQUE NULLS NOT DISTINCT (id_establecimiento)
);

-- 06.2. Preguntas de usuarios registrados.
-- id_campus clasifica preguntas del foro general; NULL indica una duda general.
-- En un foro particular se obtiene el campus a través del establecimiento.
CREATE TABLE pregunta (
    id_pregunta    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_foro        UUID NOT NULL REFERENCES foro(id_foro),
    id_usuario     UUID NOT NULL REFERENCES usuario(id_usuario),
    id_campus      SMALLINT REFERENCES campus(id_campus),
    contenido      TEXT NOT NULL CHECK (contenido ~ '[^[:space:]]'),
    fecha_creacion TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_edicion  TIMESTAMPTZ,

    CONSTRAINT chk_pregunta_fecha_edicion
        CHECK (fecha_edicion >= fecha_creacion)
);

-- 06.3. Respuestas de los usuarios autorizados por la API.
-- La FK identifica al autor, pero no sustituye la autorización por rol.
CREATE TABLE respuesta (
    id_respuesta   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pregunta    UUID NOT NULL REFERENCES pregunta(id_pregunta),
    id_usuario     UUID NOT NULL REFERENCES usuario(id_usuario),
    contenido      TEXT NOT NULL CHECK (contenido ~ '[^[:space:]]'),
    fecha_creacion TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_edicion  TIMESTAMPTZ,

    CONSTRAINT chk_respuesta_fecha_edicion
        CHECK (fecha_edicion >= fecha_creacion)
);

-- 06.4. Crear el foro general y los foros de establecimientos existentes.
INSERT INTO foro (id_establecimiento)
VALUES (NULL)
ON CONFLICT (id_establecimiento) DO NOTHING;

INSERT INTO foro (id_establecimiento)
SELECT id_establecimiento
FROM establecimiento
ON CONFLICT (id_establecimiento) DO NOTHING;

-- 06.5. Crear automáticamente el foro de un nuevo establecimiento.
CREATE OR REPLACE FUNCTION fn_crear_foro_establecimiento()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO public.foro (id_establecimiento)
    VALUES (NEW.id_establecimiento)
    ON CONFLICT (id_establecimiento) DO NOTHING;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_crear_foro_establecimiento
AFTER INSERT ON establecimiento
FOR EACH ROW
EXECUTE FUNCTION fn_crear_foro_establecimiento();

-- 06.6. Impedir que un foro cambie de ámbito o de establecimiento.
CREATE OR REPLACE FUNCTION fn_validar_ambito_foro()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.id_establecimiento IS DISTINCT FROM OLD.id_establecimiento THEN
        RAISE EXCEPTION 'No se puede cambiar el ámbito de un foro';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_ambito_foro
BEFORE UPDATE OF id_establecimiento ON foro
FOR EACH ROW
EXECUTE FUNCTION fn_validar_ambito_foro();

-- 06.7. Solo el foro general admite clasificación directa por campus.
CREATE OR REPLACE FUNCTION fn_validar_campus_pregunta()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.id_campus IS NOT NULL AND EXISTS (
        SELECT 1 FROM public.foro
        WHERE id_foro = NEW.id_foro
          AND id_establecimiento IS NOT NULL
    ) THEN
        RAISE EXCEPTION 'Solo las preguntas del foro general admiten un campus';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_campus_pregunta
BEFORE INSERT OR UPDATE ON pregunta
FOR EACH ROW
EXECUTE FUNCTION fn_validar_campus_pregunta();

-- 06.8. Proteger la existencia de los foros obligatorios.
-- Un establecimiento se desactiva mediante activo; su foro se conserva.
CREATE OR REPLACE FUNCTION fn_proteger_foro()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'No se permite eliminar ni truncar los foros obligatorios';
END;
$$;

CREATE TRIGGER trg_proteger_foro_eliminacion
BEFORE DELETE ON foro
FOR EACH ROW
EXECUTE FUNCTION fn_proteger_foro();

CREATE TRIGGER trg_proteger_foro_truncado
BEFORE TRUNCATE ON foro
FOR EACH STATEMENT
EXECUTE FUNCTION fn_proteger_foro();


-- La autorización de publicación, respuesta y moderación se valida
-- en la API usando usuario_rol y usuario_establecimiento. No se autoriza
-- acceso SQL directo a los usuarios finales. No se usa borrado en cascada.

-- 05. Nuevos índices.
-- 08.9. Consultar preguntas por foro y fecha.
CREATE INDEX idx_pregunta_foro_fecha
    ON pregunta (id_foro, fecha_creacion DESC);

-- 08.10. Filtrar preguntas del foro general por campus.
CREATE INDEX idx_pregunta_foro_campus_fecha
    ON pregunta (id_foro, id_campus, fecha_creacion DESC);

-- 08.11. Consultar preguntas de un usuario.
CREATE INDEX idx_pregunta_usuario
    ON pregunta (id_usuario);

-- 08.12. Consultar respuestas de una pregunta.
CREATE INDEX idx_respuesta_pregunta_fecha
    ON respuesta (id_pregunta, fecha_creacion);

-- 08.13. Consultar respuestas de un usuario.
CREATE INDEX idx_respuesta_usuario
    ON respuesta (id_usuario);

-- 06. Validación estructural antes de confirmar.
DO $$
BEGIN
    IF (SELECT count(*) FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE') <> 20
       OR (SELECT count(*) FROM foro WHERE id_establecimiento IS NULL) <> 1
       OR EXISTS (SELECT 1 FROM establecimiento e WHERE NOT EXISTS (SELECT 1 FROM foro f WHERE f.id_establecimiento=e.id_establecimiento)) THEN
        RAISE EXCEPTION 'La estructura o los foros no cumplen las condiciones esperadas';
    END IF;
END;
$$;
COMMIT;

-- 07. Resultados de la migración.
SELECT count(*) AS total_tablas FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE';
SELECT count(*) AS foros_generales FROM public.foro WHERE id_establecimiento IS NULL;
SELECT column_name, data_type, is_nullable FROM information_schema.columns
WHERE table_schema='public' AND table_name='detalle_pedido' AND column_name='comentario';
SELECT t.tgrelid::regclass AS tabla, t.tgname AS trigger, t.tgenabled AS habilitado
FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND NOT t.tgisinternal ORDER BY tabla, trigger;
