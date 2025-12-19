-- =========================================================
-- CASO DE ESTUDIO: DulceFácil
-- MODELO FÍSICO EN POSTGRESQL
-- =========================================================
-- Instrucciones de uso:
-- 1. Crear una base de datos en PostgreSQL (por ejemplo: dulcefacil_db).
-- 2. Abrir este archivo en pgAdmin (Query Tool) o usar psql:
--      psql -d dulcefacil_db -f DulceFacil_PostgreSQL.sql
-- 3. Ejecutar TODO el script.
--
-- El script:
--   - Crea el esquema "dulcefacil"
--   - Crea las tablas
--   - Inserta datos de ejemplo
--   - Crea función y trigger para actualizar el total del pedido
-- =========================================================

-- =========================================================
-- CREACIÓN DEL ESQUEMA Y CONFIGURACIÓN DEL search_path
-- =========================================================
CREATE SCHEMA IF NOT EXISTS dulcefacil;
SET search_path TO dulcefacil;

-- =========================================================
-- LIMPIEZA (DROP TABLES SI EXISTEN) PARA PODER RE-EJECUTAR
-- =========================================================
DROP TABLE IF EXISTS detalle_pedido     CASCADE;
DROP TABLE IF EXISTS asignacion_ruta    CASCADE;
DROP TABLE IF EXISTS pedidos            CASCADE;
DROP TABLE IF EXISTS clientes           CASCADE;
DROP TABLE IF EXISTS productos          CASCADE;
DROP TABLE IF EXISTS rutas              CASCADE;
DROP TABLE IF EXISTS vehiculos          CASCADE;
DROP TABLE IF EXISTS repartidores       CASCADE;

-- =========================================================
-- TABLA: clientes
-- =========================================================
CREATE TABLE clientes (
    id_cliente        SERIAL PRIMARY KEY,
    nombre            VARCHAR(100) NOT NULL,
    telefono          VARCHAR(20),
    correo            VARCHAR(100),
    direccion         VARCHAR(200),
    ciudad            VARCHAR(100),
    categoria         VARCHAR(20) DEFAULT 'ocasional', -- ocasional/frecuente/vip
    fecha_registro    TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_clientes_correo   ON clientes (correo);
CREATE INDEX idx_clientes_telefono ON clientes (telefono);

-- =========================================================
-- TABLA: productos
-- =========================================================
CREATE TABLE productos (
    id_producto       SERIAL PRIMARY KEY,
    nombre            VARCHAR(100) NOT NULL,
    descripcion       VARCHAR(300),
    categoria         VARCHAR(50),
    precio_unitario   NUMERIC(10, 2) NOT NULL CHECK (precio_unitario >= 0),
    estado            VARCHAR(20) NOT NULL DEFAULT 'activo', -- activo/inactivo
    fecha_creacion    TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_productos_categoria ON productos (categoria);
CREATE INDEX idx_productos_estado    ON productos (estado);

-- =========================================================
-- TABLA: rutas
-- =========================================================
CREATE TABLE rutas (
    id_ruta         SERIAL PRIMARY KEY,
    nombre          VARCHAR(100) NOT NULL,
    descripcion     VARCHAR(200),
    zona            VARCHAR(100),
    estado          VARCHAR(20) NOT NULL DEFAULT 'activa' -- activa/inactiva
);

-- =========================================================
-- TABLA: vehiculos
-- =========================================================
CREATE TABLE vehiculos (
    id_vehiculo     SERIAL PRIMARY KEY,
    placa           VARCHAR(20) NOT NULL UNIQUE,
    modelo          VARCHAR(100),
    capacidad_kg    NUMERIC(10, 2),
    estado          VARCHAR(20) NOT NULL DEFAULT 'disponible' -- disponible/mantenimiento
);

-- =========================================================
-- TABLA: repartidores
-- =========================================================
CREATE TABLE repartidores (
    id_repartidor   SERIAL PRIMARY KEY,
    nombre          VARCHAR(100) NOT NULL,
    telefono        VARCHAR(20),
    licencia        VARCHAR(50),
    estado          VARCHAR(20) NOT NULL DEFAULT 'activo' -- activo/inactivo
);

-- =========================================================
-- TABLA: pedidos
-- =========================================================
CREATE TABLE pedidos (
    id_pedido         SERIAL PRIMARY KEY,
    id_cliente        INTEGER NOT NULL,
    id_ruta           INTEGER,           -- se puede asignar después
    fecha_pedido      TIMESTAMP NOT NULL DEFAULT NOW(),
    direccion_entrega VARCHAR(200),
    ciudad_entrega    VARCHAR(100),
    forma_pago        VARCHAR(30),       -- efectivo, tarjeta, transferencia
    estado            VARCHAR(20) NOT NULL DEFAULT 'pendiente', -- pendiente, en_ruta, entregado, cancelado
    total             NUMERIC(12, 2) NOT NULL DEFAULT 0,

    CONSTRAINT fk_pedidos_clientes
        FOREIGN KEY (id_cliente)
        REFERENCES clientes (id_cliente),

    CONSTRAINT fk_pedidos_rutas
        FOREIGN KEY (id_ruta)
        REFERENCES rutas (id_ruta)
);

CREATE INDEX idx_pedidos_cliente ON pedidos (id_cliente);
CREATE INDEX idx_pedidos_ruta    ON pedidos (id_ruta);
CREATE INDEX idx_pedidos_estado  ON pedidos (estado);
CREATE INDEX idx_pedidos_fecha   ON pedidos (fecha_pedido);

-- =========================================================
-- TABLA: detalle_pedido
-- =========================================================
CREATE TABLE detalle_pedido (
    id_detalle      SERIAL PRIMARY KEY,
    id_pedido       INTEGER NOT NULL,
    id_producto     INTEGER NOT NULL,
    cantidad        INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(10, 2) NOT NULL CHECK (precio_unitario >= 0),
    subtotal        NUMERIC(12, 2) NOT NULL CHECK (subtotal >= 0),

    CONSTRAINT fk_detalle_pedido_pedidos
        FOREIGN KEY (id_pedido)
        REFERENCES pedidos (id_pedido)
        ON DELETE CASCADE,

    CONSTRAINT fk_detalle_pedido_productos
        FOREIGN KEY (id_producto)
        REFERENCES productos (id_producto)
);

CREATE INDEX idx_detalle_pedido_pedido   ON detalle_pedido (id_pedido);
CREATE INDEX idx_detalle_pedido_producto ON detalle_pedido (id_producto);

-- =========================================================
-- TABLA: asignacion_ruta
-- (qué repartidor y vehículo atienden una ruta en una fecha)
-- =========================================================
CREATE TABLE asignacion_ruta (
    id_asignacion   SERIAL PRIMARY KEY,
    id_ruta         INTEGER NOT NULL,
    id_repartidor   INTEGER NOT NULL,
    id_vehiculo     INTEGER NOT NULL,
    fecha           DATE NOT NULL,
    observaciones   VARCHAR(200),

    CONSTRAINT fk_asignacion_ruta_rutas
        FOREIGN KEY (id_ruta)
        REFERENCES rutas (id_ruta),

    CONSTRAINT fk_asignacion_ruta_repartidores
        FOREIGN KEY (id_repartidor)
        REFERENCES repartidores (id_repartidor),

    CONSTRAINT fk_asignacion_ruta_vehiculos
        FOREIGN KEY (id_vehiculo)
        REFERENCES vehiculos (id_vehiculo)
);

CREATE UNIQUE INDEX uq_asignacion_ruta_fecha
    ON asignacion_ruta (id_ruta, fecha);

-- =========================================================
-- FUNCIÓN Y TRIGGERS PARA ACTUALIZAR TOTAL DEL PEDIDO
-- (similar a la lógica que hacíamos en el notebook)
-- =========================================================
CREATE OR REPLACE FUNCTION actualizar_total_pedido()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE pedidos
    SET total = COALESCE((
        SELECT SUM(subtotal)
        FROM detalle_pedido
        WHERE id_pedido = NEW.id_pedido
    ), 0)
    WHERE id_pedido = NEW.id_pedido;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger después de INSERT o UPDATE en detalle_pedido
DROP TRIGGER IF EXISTS trg_actualizar_total_pedido_ins_upd ON detalle_pedido;
CREATE TRIGGER trg_actualizar_total_pedido_ins_upd
AFTER INSERT OR UPDATE ON detalle_pedido
FOR EACH ROW
EXECUTE FUNCTION actualizar_total_pedido();

-- Trigger después de DELETE en detalle_pedido
CREATE OR REPLACE FUNCTION actualizar_total_pedido_delete()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE pedidos
    SET total = COALESCE((
        SELECT SUM(subtotal)
        FROM detalle_pedido
        WHERE id_pedido = OLD.id_pedido
    ), 0)
    WHERE id_pedido = OLD.id_pedido;

    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_actualizar_total_pedido_del ON detalle_pedido;
CREATE TRIGGER trg_actualizar_total_pedido_del
AFTER DELETE ON detalle_pedido
FOR EACH ROW
EXECUTE FUNCTION actualizar_total_pedido_delete();

-- =========================================================
-- INSERCIÓN DE DATOS DE EJEMPLO
-- (equivalente a las simulaciones del notebook)
-- =========================================================

-- CLIENTES
INSERT INTO clientes (id_cliente, nombre, telefono, correo, direccion, ciudad, categoria)
VALUES
    (1, 'Panadería La Delicia', '+593991111111', 'contacto@ladelicia.ec', 'Av. Amazonas N1-100', 'Quito', 'frecuente'),
    (2, 'Cafetería Dulce Sabor', '+593992222222', 'info@dulcesabor.ec', 'Av. República N2-200', 'Quito', 'vip'),
    (3, 'Restaurante El Rincón', '+593993333333', 'ventas@elrincon.ec', 'Av. Colón N3-300', 'Quito', 'ocasional');

-- PRODUCTOS
INSERT INTO productos (id_producto, nombre, descripcion, categoria, precio_unitario, estado)
VALUES
    (1, 'Pastel de Chocolate', 'Pastel de chocolate de 1 libra', 'pasteles', 12.50, 'activo'),
    (2, 'Torta de Vainilla', 'Torta clásica de vainilla de 1 libra', 'pasteles', 11.00, 'activo'),
    (3, 'Cupcakes Surtidos (6u)', 'Caja de 6 cupcakes surtidos', 'cupcakes', 9.50, 'activo'),
    (4, 'Galletas Decoradas (12u)', 'Caja de 12 galletas decoradas', 'galletas', 8.00, 'activo');

-- RUTAS
INSERT INTO rutas (id_ruta, nombre, descripcion, zona, estado)
VALUES
    (1, 'Ruta Norte', 'Entregas en zona norte de Quito', 'Norte', 'activa'),
    (2, 'Ruta Centro', 'Entregas en zona centro de Quito', 'Centro', 'activa'),
    (3, 'Ruta Sur', 'Entregas en zona sur de Quito', 'Sur', 'activa');

-- VEHÍCULOS
INSERT INTO vehiculos (id_vehiculo, placa, modelo, capacidad_kg, estado)
VALUES
    (1, 'ABC-1234', 'Furgoneta Hyundai H1', 800, 'disponible'),
    (2, 'XYZ-5678', 'Camioneta Chevrolet D-Max', 1000, 'disponible');

-- REPARTIDORES
INSERT INTO repartidores (id_repartidor, nombre, telefono, licencia, estado)
VALUES
    (1, 'Juan Pérez', '+593994444444', 'B-123456', 'activo'),
    (2, 'María López', '+593995555555', 'B-654321', 'activo');

-- PEDIDOS
INSERT INTO pedidos (id_pedido, id_cliente, id_ruta, fecha_pedido, direccion_entrega, ciudad_entrega, forma_pago, estado, total)
VALUES
    (1, 1, 1, NOW() - INTERVAL '3 day', 'Av. Amazonas N1-100', 'Quito', 'efectivo', 'entregado', 0),
    (2, 2, 2, NOW() - INTERVAL '2 day', 'Av. República N2-200', 'Quito', 'tarjeta', 'en_ruta', 0),
    (3, 3, 3, NOW() - INTERVAL '1 day', 'Av. Colón N3-300', 'Quito', 'transferencia', 'pendiente', 0);

-- DETALLE DE PEDIDOS
INSERT INTO detalle_pedido (id_detalle, id_pedido, id_producto, cantidad, precio_unitario, subtotal)
VALUES
    (1, 1, 1, 2, 12.50, 25.00), -- Pedido 1: 2 Pasteles de chocolate
    (2, 1, 3, 1, 9.50, 9.50),   -- Pedido 1: 1 Caja de cupcakes
    (3, 2, 2, 1, 11.00, 11.00), -- Pedido 2: 1 Torta vainilla
    (4, 2, 4, 2, 8.00, 16.00),  -- Pedido 2: 2 Cajas de galletas
    (5, 3, 3, 3, 9.50, 28.50);  -- Pedido 3: 3 Cajas de cupcakes

-- ASIGNACIÓN DE RUTAS
INSERT INTO asignacion_ruta (id_asignacion, id_ruta, id_repartidor, id_vehiculo, fecha, observaciones)
VALUES
    (1, 1, 1, 1, CURRENT_DATE - INTERVAL '3 day', 'Entregas en sector norte'),
    (2, 2, 2, 2, CURRENT_DATE - INTERVAL '2 day', 'Entregas en sector centro'),
    (3, 3, 1, 1, CURRENT_DATE - INTERVAL '1 day', 'Entregas en sector sur');

-- =========================================================
-- AJUSTAR SECUENCIAS (PORQUE INSERTAMOS IDs MANUALES)
-- PARA EVITAR CONFLICTOS EN FUTUROS INSERTS
-- =========================================================
SELECT setval('clientes_id_cliente_seq',    (SELECT COALESCE(MAX(id_cliente), 1)    FROM clientes));
SELECT setval('productos_id_producto_seq',  (SELECT COALESCE(MAX(id_producto), 1)   FROM productos));
SELECT setval('rutas_id_ruta_seq',         (SELECT COALESCE(MAX(id_ruta), 1)       FROM rutas));
SELECT setval('vehiculos_id_vehiculo_seq', (SELECT COALESCE(MAX(id_vehiculo), 1)   FROM vehiculos));
SELECT setval('repartidores_id_repartidor_seq', (SELECT COALESCE(MAX(id_repartidor), 1) FROM repartidores));
SELECT setval('pedidos_id_pedido_seq',     (SELECT COALESCE(MAX(id_pedido), 1)     FROM pedidos));
SELECT setval('detalle_pedido_id_detalle_seq', (SELECT COALESCE(MAX(id_detalle), 1) FROM detalle_pedido));
SELECT setval('asignacion_ruta_id_asignacion_seq', (SELECT COALESCE(MAX(id_asignacion), 1) FROM asignacion_ruta));

-- =========================================================
-- EJEMPLOS DE CONSULTAS (similares a las del notebook)
-- (Opcional, para pruebas rápidas)
-- =========================================================

-- 1) Total de ventas por producto
-- SELECT p.nombre, SUM(d.subtotal) AS total_vendido
-- FROM detalle_pedido d
-- JOIN productos p ON p.id_producto = d.id_producto
-- GROUP BY p.nombre
-- ORDER BY total_vendido DESC;

-- 2) Pedidos por cliente
-- SELECT c.nombre AS cliente, COUNT(*) AS num_pedidos, SUM(p.total) AS total_compras
-- FROM pedidos p
-- JOIN clientes c ON c.id_cliente = p.id_cliente
-- GROUP BY c.nombre
-- ORDER BY total_compras DESC;

-- 3) Pedidos por ruta
-- SELECT r.nombre AS ruta, COUNT(*) AS num_pedidos, SUM(p.total) AS total_ruta
-- FROM pedidos p
-- JOIN rutas r ON r.id_ruta = p.id_ruta
-- GROUP BY r.nombre
-- ORDER BY total_ruta DESC;

-- =========================================================
-- FIN DEL SCRIPT
-- =========================================================