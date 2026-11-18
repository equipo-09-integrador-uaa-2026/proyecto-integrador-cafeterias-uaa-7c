
-- ============================================================
-- DAT-11: Tablas de referencia para fragmentacion por campus
-- Basado en database/postgresql/crear_bd.sql
--
-- No modifica el esquema original del proyecto.
-- No realiza replicacion automatica.
-- ============================================================

-- 1. Cafeterias
CREATE TABLE IF NOT EXISTS cafeteria (
    id_cafeteria UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_campus SMALLINT NOT NULL REFERENCES campus(id_campus),
    nombre VARCHAR(120) NOT NULL,
    ubicacion TEXT
);

-- 2. Establecimientos
CREATE TABLE IF NOT EXISTS establecimiento (
    id_establecimiento UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_cafeteria UUID NOT NULL REFERENCES cafeteria(id_cafeteria),
    nombre VARCHAR(120) NOT NULL,
    tipo_comida VARCHAR(100),
    hora_apertura TIME,
    hora_cierre TIME,
    activo BOOLEAN NOT NULL DEFAULT TRUE
);

-- 3. Usuarios
CREATE TABLE IF NOT EXISTS usuario (
    id_usuario UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nombre VARCHAR(150) NOT NULL,
    correo VARCHAR(255) NOT NULL,
    password_hash TEXT NOT NULL,
    id_campus_origen SMALLINT REFERENCES campus(id_campus),
    fecha_registro TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP
);

-- 4. Categorias
CREATE TABLE IF NOT EXISTS categoria (
    id_categoria UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nombre VARCHAR(100) NOT NULL UNIQUE
);

-- 5. Productos
CREATE TABLE IF NOT EXISTS producto (
    id_producto UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_categoria UUID NOT NULL REFERENCES categoria(id_categoria),
    nombre VARCHAR(150) NOT NULL,
    descripcion TEXT,
    ingredientes TEXT,
    alergenos TEXT,
    imagen_url TEXT
);

-- 6. Menus
CREATE TABLE IF NOT EXISTS menu (
    id_establecimiento UUID NOT NULL
        REFERENCES establecimiento(id_establecimiento),
    id_producto UUID NOT NULL
        REFERENCES producto(id_producto),
    precio NUMERIC(10, 2) NOT NULL
        CHECK (precio >= 0),
    disponible BOOLEAN NOT NULL DEFAULT TRUE,
    actualizado_en TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id_establecimiento, id_producto)
);
