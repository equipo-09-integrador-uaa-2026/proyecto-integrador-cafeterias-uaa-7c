
-- ============================================================
-- DAT-11: Fragmentacion horizontal de pedidos por campus
-- Basado en crear_bd.sql
--
-- Ejecutar en N1, N2 y N3.
-- La variable campus_id indica el fragmento correspondiente.
-- ============================================================

-- 1. Tabla de pedidos
CREATE TABLE IF NOT EXISTS pedido (
    id_pedido UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    id_usuario UUID NOT NULL
        REFERENCES usuario(id_usuario),

    id_establecimiento UUID NOT NULL
        REFERENCES establecimiento(id_establecimiento),

    id_campus SMALLINT NOT NULL
        REFERENCES campus(id_campus),

    fecha_hora TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    estado VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE'
        CHECK (estado IN (
            'PENDIENTE',
            'ACEPTADO',
            'EN_PREPARACION',
            'LISTO_PARA_RECOGER',
            'ENTREGADO',
            'CANCELADO',
            'NO_RECOGIDO'
        )),

    total NUMERIC(10, 2) NOT NULL CHECK (total >= 0),

    metodo_pago VARCHAR(20) NOT NULL
        CHECK (metodo_pago IN (
            'EFECTIVO',
            'TARJETA_SIMULADA'
        )),

    fecha_limite_recogida TIMESTAMPTZ
);

-- 2. Restriccion de fragmentacion por campus
-- Cada nodo admite solamente su id_campus.

ALTER TABLE pedido
    ADD CONSTRAINT chk_pedido_campus_fragmento
    CHECK (id_campus = :campus_id);

-- 3. Validar que el establecimiento realmente pertenezca
--    al campus indicado por el pedido.

CREATE OR REPLACE FUNCTION validar_campus_pedido()
RETURNS TRIGGER AS $$
DECLARE
    campus_establecimiento SMALLINT;
BEGIN
    SELECT c.id_campus
    INTO campus_establecimiento
    FROM establecimiento e
    JOIN cafeteria c
      ON c.id_cafeteria = e.id_cafeteria
    WHERE e.id_establecimiento = NEW.id_establecimiento;

    IF campus_establecimiento IS DISTINCT FROM NEW.id_campus THEN
        RAISE EXCEPTION
            'El establecimiento no pertenece al campus %',
            NEW.id_campus;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validar_campus_pedido
BEFORE INSERT OR UPDATE OF id_campus, id_establecimiento
ON pedido
FOR EACH ROW
EXECUTE FUNCTION validar_campus_pedido();

-- 4. Tabla de detalles (fragmentacion derivada)
CREATE TABLE IF NOT EXISTS detalle_pedido (
    id_pedido UUID NOT NULL REFERENCES pedido(id_pedido),

    id_producto UUID NOT NULL REFERENCES producto(id_producto),

    cantidad INTEGER NOT NULL CHECK (cantidad > 0),

    precio_unitario NUMERIC(10, 2) NOT NULL
        CHECK (precio_unitario >= 0),

    PRIMARY KEY (id_pedido, id_producto)
);

-- 5. Indices de consulta
CREATE INDEX IF NOT EXISTS idx_pedido_campus_fecha
ON pedido(id_campus, fecha_hora DESC);

CREATE INDEX IF NOT EXISTS idx_pedido_usuario_fecha
ON pedido(id_usuario, fecha_hora DESC);

CREATE INDEX IF NOT EXISTS idx_pedido_establecimiento
ON pedido(id_establecimiento);

-- 6. Verificacion
SELECT
    current_database() AS base_datos,
    :campus_id AS campus_permitido;
