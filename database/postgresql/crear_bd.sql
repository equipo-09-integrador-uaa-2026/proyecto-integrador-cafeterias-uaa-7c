-- ============================================================================
-- PROYECTO INTEGRADOR | CAFETERÍAS UAA
-- Ingeniería de Datos I - Segunda entrega
-- Archivo: crear_bd.sql
-- Motor: PostgreSQL 18
-- Base de datos de desarrollo: cafeterias_uaa_dev
-- Descripción: creación del esquema relacional (18 tablas), datos iniciales,
--              índices y consultas básicas de verificación.
--
-- IMPORTANTE:
--   1. Ejecutar sobre una base de datos NUEVA y vacía.
--   2. Este script NO crea la base de datos ni modifica su conexión.
--   3. Las instrucciones CREATE TABLE/CREATE INDEX no están diseñadas para
--      ejecutarse nuevamente sobre objetos que ya existen.
--   4. No incluye todavía funciones, procedimientos, triggers, fragmentación
--      física, replicación ni pruebas de recuperación.
-- ============================================================================


-- ============================================================================
-- 00. VERIFICACIÓN DEL ENTORNO
-- ============================================================================

-- Confirmar la base de datos, el usuario y la versión de PostgreSQL.
SELECT
    current_database() AS base_datos,
    current_user       AS usuario,
    version()          AS version_postgresql;


-- ============================================================================
-- 01. CAMPUS, CAFETERÍAS Y ESTABLECIMIENTOS
-- ============================================================================

-- 01.1. Campus de la Universidad Autónoma de Aguascalientes.
CREATE TABLE campus (
    id_campus SMALLINT PRIMARY KEY,
    nombre    VARCHAR(100) NOT NULL UNIQUE
);

-- Datos iniciales de los tres campus contemplados en el proyecto.
INSERT INTO campus (id_campus, nombre)
VALUES
    (1, 'Campus Central'),
    (2, 'Posta Zootécnica'),
    (3, 'Campus Sur');

-- Comprobar los campus registrados.
SELECT *
FROM campus
ORDER BY id_campus;

-- 01.2. Cafeterías pertenecientes a cada campus.
CREATE TABLE cafeteria (
    id_cafeteria UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_campus    SMALLINT NOT NULL REFERENCES campus(id_campus),
    nombre       VARCHAR(120) NOT NULL,
    ubicacion    TEXT
);

-- 01.3. Establecimientos que operan dentro de una cafetería.
-- 'activo' solo se utiliza en esta entidad.
CREATE TABLE establecimiento (
    id_establecimiento UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_cafeteria       UUID NOT NULL REFERENCES cafeteria(id_cafeteria),
    nombre             VARCHAR(120) NOT NULL,
    tipo_comida        VARCHAR(100),
    hora_apertura      TIME,
    hora_cierre        TIME,
    activo             BOOLEAN NOT NULL DEFAULT TRUE
);


-- ============================================================================
-- 02. USUARIOS, ROLES Y PERMISOS
-- ============================================================================

-- 02.1. Cuentas registradas en la aplicación.
-- password_hash almacena un hash seguro, nunca la contraseña en texto plano.
CREATE TABLE usuario (
    id_usuario      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nombre          VARCHAR(150) NOT NULL,
    correo          VARCHAR(255) NOT NULL,
    password_hash   TEXT NOT NULL,
    id_campus_origen SMALLINT REFERENCES campus(id_campus),
    fecha_registro  TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 02.2. Catálogo de roles.
CREATE TABLE rol (
    id_rol SMALLINT PRIMARY KEY,
    nombre VARCHAR(60) NOT NULL UNIQUE
);

-- Roles iniciales del sistema.
INSERT INTO rol (id_rol, nombre)
VALUES
    (1, 'USUARIO_GENERAL'),
    (2, 'ADMIN_ESTABLECIMIENTO'),
    (3, 'ADMIN_GENERAL');

-- Comprobar los roles registrados.
SELECT *
FROM rol
ORDER BY id_rol;

-- 02.3. Asignación de roles a usuarios.
CREATE TABLE usuario_rol (
    id_usuario       UUID NOT NULL REFERENCES usuario(id_usuario),
    id_rol           SMALLINT NOT NULL REFERENCES rol(id_rol),
    fecha_asignacion TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    asignado_por     UUID REFERENCES usuario(id_usuario),

    PRIMARY KEY (id_usuario, id_rol)
);

-- 02.4. Establecimientos administrados por cada usuario.
-- El límite de 3 administradores por establecimiento se implementará después.
CREATE TABLE usuario_establecimiento (
    id_usuario       UUID NOT NULL REFERENCES usuario(id_usuario),
    id_establecimiento UUID NOT NULL REFERENCES establecimiento(id_establecimiento),
    fecha_asignacion TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id_usuario, id_establecimiento)
);

-- 02.5. Histórico de asignaciones y revocaciones de roles.
CREATE TABLE historial_roles (
    id_historial UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_usuario   UUID NOT NULL REFERENCES usuario(id_usuario),
    id_rol       SMALLINT NOT NULL REFERENCES rol(id_rol),
    accion       VARCHAR(20) NOT NULL
                 CHECK (accion IN ('ASIGNADO', 'REVOCADO')),
    realizado_por UUID REFERENCES usuario(id_usuario),
    fecha_hora   TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================================
-- 03. CATEGORÍAS, PRODUCTOS Y MENÚS
-- ============================================================================

-- 03.1. Categorías de los productos.
CREATE TABLE categoria (
    id_categoria UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nombre       VARCHAR(100) NOT NULL UNIQUE
);

-- 03.2. Catálogo de productos.
CREATE TABLE producto (
    id_producto  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_categoria UUID NOT NULL REFERENCES categoria(id_categoria),
    nombre       VARCHAR(150) NOT NULL,
    descripcion  TEXT,
    ingredientes TEXT,
    alergenos    TEXT,
    imagen_url   TEXT
);

-- 03.3. Productos ofrecidos por cada establecimiento.
-- El precio y la disponibilidad son propios de cada menú.
CREATE TABLE menu (
    id_establecimiento UUID NOT NULL
                       REFERENCES establecimiento(id_establecimiento),
    id_producto        UUID NOT NULL REFERENCES producto(id_producto),
    precio             NUMERIC(10, 2) NOT NULL CHECK (precio >= 0),
    disponible         BOOLEAN NOT NULL DEFAULT TRUE,
    actualizado_en     TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id_establecimiento, id_producto)
);


-- ============================================================================
-- 04. PEDIDOS E HISTORIAL
-- ============================================================================

-- 04.1. Pedido realizado por un usuario a un establecimiento.
-- id_campus facilitará la futura fragmentación horizontal por campus.
CREATE TABLE pedido (
    id_pedido          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_usuario         UUID NOT NULL REFERENCES usuario(id_usuario),
    id_establecimiento UUID NOT NULL
                       REFERENCES establecimiento(id_establecimiento),
    id_campus          SMALLINT NOT NULL REFERENCES campus(id_campus),
    fecha_hora         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estado             VARCHAR(30) NOT NULL DEFAULT 'PENDIENTE'
                       CHECK (estado IN (
                           'PENDIENTE',
                           'ACEPTADO',
                           'EN_PREPARACION',
                           'LISTO_PARA_RECOGER',
                           'ENTREGADO',
                           'CANCELADO',
                           'NO_RECOGIDO'
                       )),
    total              NUMERIC(10, 2) NOT NULL CHECK (total >= 0),
    metodo_pago        VARCHAR(20) NOT NULL
                       CHECK (metodo_pago IN (
                           'EFECTIVO',
                           'TARJETA_SIMULADA'
                       )),
    fecha_limite_recogida TIMESTAMPTZ
);

-- 04.2. Productos y cantidades incluidos en cada pedido.
CREATE TABLE detalle_pedido (
    id_pedido      UUID NOT NULL REFERENCES pedido(id_pedido),
    id_producto    UUID NOT NULL REFERENCES producto(id_producto),
    cantidad       INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(10, 2) NOT NULL CHECK (precio_unitario >= 0),

    PRIMARY KEY (id_pedido, id_producto)
);

-- 04.3. Registro histórico de estados de cada pedido.
CREATE TABLE historial_pedido (
    id_historial UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pedido    UUID NOT NULL REFERENCES pedido(id_pedido),
    estado       VARCHAR(30) NOT NULL
                 CHECK (estado IN (
                     'PENDIENTE',
                     'ACEPTADO',
                     'EN_PREPARACION',
                     'LISTO_PARA_RECOGER',
                     'ENTREGADO',
                     'CANCELADO',
                     'NO_RECOGIDO'
                 )),
    cambiado_por UUID REFERENCES usuario(id_usuario),
    fecha_hora   TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================================
-- 05. CARGOS PENDIENTES Y PAGOS SIMULADOS
-- ============================================================================

-- 05.1. Cargos ficticios derivados de pedidos no recogidos.
CREATE TABLE cargo_pendiente (
    id_cargo       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pedido      UUID NOT NULL UNIQUE REFERENCES pedido(id_pedido),
    id_usuario     UUID NOT NULL REFERENCES usuario(id_usuario),
    monto          NUMERIC(10, 2) NOT NULL CHECK (monto > 0),
    estado         VARCHAR(20) NOT NULL DEFAULT 'PENDIENTE'
                   CHECK (estado IN ('PENDIENTE', 'LIQUIDADO', 'ANULADO')),
    fecha_creacion TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 05.2. Pagos exclusivamente simulados (sin transacciones bancarias).
-- Un pago pertenece a un pedido O a un cargo pendiente, no a ambos.
CREATE TABLE pago (
    id_pago               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_pedido             UUID REFERENCES pedido(id_pedido),
    id_cargo              UUID REFERENCES cargo_pendiente(id_cargo),
    metodo                VARCHAR(20) NOT NULL
                          CHECK (metodo IN ('EFECTIVO', 'TARJETA_SIMULADA')),
    monto                 NUMERIC(10, 2) NOT NULL CHECK (monto > 0),
    estado                VARCHAR(20) NOT NULL
                          CHECK (estado IN ('PENDIENTE', 'CONFIRMADO', 'CANCELADO')),
    id_operacion_simulada UUID NOT NULL UNIQUE DEFAULT gen_random_uuid(),
    fecha_hora            TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_destino_pago CHECK (
        (id_pedido IS NOT NULL AND id_cargo IS NULL)
        OR
        (id_pedido IS NULL AND id_cargo IS NOT NULL)
    )
);

-- 05.3. Movimientos asociados a los cargos ficticios.
CREATE TABLE movimiento_cargo (
    id_movimiento UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_cargo      UUID NOT NULL REFERENCES cargo_pendiente(id_cargo),
    id_pago       UUID REFERENCES pago(id_pago),
    tipo          VARCHAR(20) NOT NULL
                  CHECK (tipo IN ('CREACION', 'LIQUIDACION', 'ANULACION')),
    monto         NUMERIC(10, 2) NOT NULL CHECK (monto > 0),
    fecha_hora    TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================================
-- 06. PREGUNTAS FRECUENTES
-- ============================================================================

-- Si id_cafeteria es NULL, la pregunta se considera general del sistema.
CREATE TABLE faq (
    id_faq       UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    id_cafeteria UUID REFERENCES cafeteria(id_cafeteria),
    pregunta     TEXT NOT NULL,
    respuesta    TEXT NOT NULL
);


-- ============================================================================
-- 07. VERIFICACIÓN DEL ESQUEMA
-- ============================================================================

-- Mostrar las tablas de usuario creadas en el esquema public.
SELECT table_name AS tabla
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;


-- ============================================================================
-- 08. ÍNDICES ADICIONALES
-- ============================================================================

-- 08.1. Evitar correos duplicados sin distinguir mayúsculas/minúsculas.
CREATE UNIQUE INDEX idx_usuario_correo
    ON usuario (LOWER(correo));

-- 08.2. Consultar cafeterías por campus.
CREATE INDEX idx_cafeteria_campus
    ON cafeteria (id_campus);

-- 08.3. Consultar establecimientos por cafetería.
CREATE INDEX idx_establecimiento_cafeteria
    ON establecimiento (id_cafeteria);

-- 08.4. Buscar productos por categoría.
CREATE INDEX idx_producto_categoria
    ON producto (id_categoria);

-- 08.5. Buscar los establecimientos que ofrecen un producto.
CREATE INDEX idx_menu_producto
    ON menu (id_producto);

-- 08.6. Consultar pedidos por campus y fecha.
CREATE INDEX idx_pedido_campus_fecha
    ON pedido (id_campus, fecha_hora DESC);

-- 08.7. Consultar el historial de pedidos de un usuario.
CREATE INDEX idx_pedido_usuario_fecha
    ON pedido (id_usuario, fecha_hora DESC);

-- 08.8. Consultar pedidos según establecimiento y estado.
CREATE INDEX idx_pedido_establecimiento
    ON pedido (id_establecimiento, estado);


-- ============================================================================
-- 09. VERIFICACIÓN DE ÍNDICES
-- ============================================================================

-- Mostrar todos los índices existentes (incluye los creados por PK y UNIQUE).
SELECT
    tablename AS tabla,
    indexname AS indice
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;

-- Comprobar que existen los ocho índices adicionales definidos arriba.
SELECT COUNT(*) AS total_indices
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN (
      'idx_usuario_correo',
      'idx_cafeteria_campus',
      'idx_establecimiento_cafeteria',
      'idx_producto_categoria',
      'idx_menu_producto',
      'idx_pedido_campus_fecha',
      'idx_pedido_usuario_fecha',
      'idx_pedido_establecimiento'
  );


-- ============================================================================
-- 10. VALIDAR FORMATOS DE CORREO
-- ============================================================================


-- Validar el formato básico de los correos electrónicos.
ALTER TABLE usuario
ADD CONSTRAINT chk_usuario_correo
CHECK (
    correo ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'
);

