-- ============================================
-- BASE DE DATOS: EL HORNITO EXPRESS
-- ============================================

CREATE DATABASE IF NOT EXISTS hornito_express;
USE hornito_express;

-- Tabla: USUARIOS
CREATE TABLE usuarios (
    id_usuario INT AUTO_INCREMENT PRIMARY KEY,
    email VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    tipo_usuario ENUM('cliente', 'administrador') DEFAULT 'cliente',
    fecha_registro DATETIME DEFAULT CURRENT_TIMESTAMP,
    activo BOOLEAN DEFAULT TRUE,
    ultimo_acceso DATETIME NULL
) ENGINE=InnoDB;

-- Tabla: CLIENTES
CREATE TABLE clientes (
    id_cliente INT AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT NOT NULL,
    nombre VARCHAR(30) NOT NULL,
    apellido_paterno VARCHAR(30) NOT NULL,
    apellido_materno VARCHAR(30) NULL,
    telefono CHAR(10) NOT NULL,
    fecha_nacimiento DATE NULL,
    FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Tabla: DIRECCIONES
CREATE TABLE direcciones (
    id_direccion INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente INT NOT NULL,
    calle VARCHAR(100) NOT NULL,
    numero_exterior VARCHAR(10) NOT NULL,
    numero_interior VARCHAR(10) NULL,
    colonia VARCHAR(50) NOT NULL,
    ciudad VARCHAR(50) NOT NULL,
    estado VARCHAR(50) NOT NULL,
    codigo_postal CHAR(5) NOT NULL,
    referencias TEXT NULL,
    es_principal BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (id_cliente) REFERENCES clientes(id_cliente) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Tabla: CATEGORIAS
CREATE TABLE categorias (
    id_categoria INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL,
    descripcion TEXT NULL,
    imagen_url VARCHAR(255) NULL,
    activa BOOLEAN DEFAULT TRUE
) ENGINE=InnoDB;

-- Tabla: PRODUCTOS
CREATE TABLE productos (
    id_producto INT AUTO_INCREMENT PRIMARY KEY,
    id_categoria INT NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    descripcion TEXT NOT NULL,
    precio DECIMAL(10, 2) NOT NULL,
    stock INT NOT NULL DEFAULT 0,
    unidad_medida ENUM('pieza', 'paquete', 'kg', 'g', 'litro', 'ml') NOT NULL,
    imagen_url VARCHAR(255) NULL,
    activo BOOLEAN DEFAULT TRUE,
    fecha_agregado DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_categoria) REFERENCES categorias(id_categoria)
) ENGINE=InnoDB;

-- Tabla: CARRITO
CREATE TABLE carrito (
    id_carrito INT AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_producto INT NOT NULL,
    cantidad INT NOT NULL DEFAULT 1,
    fecha_agregado DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE,
    FOREIGN KEY (id_producto) REFERENCES productos(id_producto) ON DELETE CASCADE,
    UNIQUE KEY carrito_unico (id_usuario, id_producto)
) ENGINE=InnoDB;

-- Tabla: ESTADOS DE PEDIDO
CREATE TABLE estados_pedido (
    id_estado INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(30) NOT NULL,
    descripcion VARCHAR(100) NULL
) ENGINE=InnoDB;

-- Tabla: METODOS DE PAGO
CREATE TABLE metodos_pago (
    id_metodo_pago INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(30) NOT NULL,
    activo BOOLEAN DEFAULT TRUE
) ENGINE=InnoDB;

-- Tabla: PEDIDOS
CREATE TABLE pedidos (
    id_pedido INT AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_direccion INT NOT NULL,
    id_estado INT NOT NULL DEFAULT 1,
    id_metodo_pago INT NOT NULL,
    numero_pedido VARCHAR(20) UNIQUE NOT NULL,
    subtotal DECIMAL(10, 2) NOT NULL,
    costo_envio DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    total DECIMAL(10, 2) NOT NULL,
    fecha_pedido DATETIME DEFAULT CURRENT_TIMESTAMP,
    fecha_entrega_estimada DATE NULL,
    fecha_entrega_real DATETIME NULL,
    notas TEXT NULL,
    FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario),
    FOREIGN KEY (id_direccion) REFERENCES direcciones(id_direccion),
    FOREIGN KEY (id_estado) REFERENCES estados_pedido(id_estado),
    FOREIGN KEY (id_metodo_pago) REFERENCES metodos_pago(id_metodo_pago)
) ENGINE=InnoDB;

-- Tabla: DETALLES DE PEDIDO
CREATE TABLE detalle_pedidos (
    id_detalle INT AUTO_INCREMENT PRIMARY KEY,
    id_pedido INT NOT NULL,
    id_producto INT NOT NULL,
    cantidad INT NOT NULL,
    precio_unitario DECIMAL(10, 2) NOT NULL,
    subtotal DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (id_pedido) REFERENCES pedidos(id_pedido) ON DELETE CASCADE,
    FOREIGN KEY (id_producto) REFERENCES productos(id_producto)
) ENGINE=InnoDB;

-- Tabla: RESEÑAS
CREATE TABLE resenas (
    id_resena INT AUTO_INCREMENT PRIMARY KEY,
    id_producto INT NOT NULL,
    id_usuario INT NOT NULL,
    calificacion INT NOT NULL CHECK (calificacion BETWEEN 1 AND 5),
    comentario TEXT NULL,
    fecha_resena DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_producto) REFERENCES productos(id_producto) ON DELETE CASCADE,
    FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================
-- DATOS INICIALES
-- ============================================

INSERT INTO estados_pedido (nombre, descripcion) VALUES
('Pendiente', 'Pedido recibido'),
('Preparando', 'El pedido está siendo preparado'),
('En Camino', 'Pedido en reparto'),
('Entregado', 'Pedido entregado'),
('Cancelado', 'Pedido cancelado');

INSERT INTO metodos_pago (nombre) VALUES
('Tarjeta'),
('PayPal'),
('Transferencia'),
('Efectivo');

INSERT INTO categorias (nombre, descripcion) VALUES
('Panadería', 'Panes, bollos y repostería artesanal'),
('Bebidas', 'Bebidas frías y calientes'),
('Postres', 'Repostería y dulces'),
('Snacks', 'Botanas y artículos empaquetados'),
('Congelados', 'Productos congelados'),
('Abarrotes', 'Productos básicos de tienda');

-- ============================================
-- PROCEDIMIENTOS ALMACENADOS
-- ============================================

DELIMITER $$

CREATE PROCEDURE sp_agregar_al_carrito(
    IN p_id_usuario INT,
    IN p_id_producto INT,
    IN p_cantidad INT
)
BEGIN
    INSERT INTO carrito (id_usuario, id_producto, cantidad)
    VALUES (p_id_usuario, p_id_producto, p_cantidad)
    ON DUPLICATE KEY UPDATE cantidad = cantidad + p_cantidad;
END$$

CREATE PROCEDURE sp_crear_pedido(
    IN p_id_usuario INT,
    IN p_id_direccion INT,
    IN p_id_metodo_pago INT,
    IN p_costo_envio DECIMAL(10,2)
)
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_total DECIMAL(10,2);
    DECLARE v_numero_pedido VARCHAR(20);
    DECLARE v_id_pedido INT;

    SELECT SUM(p.precio * c.cantidad) INTO v_subtotal
    FROM carrito c
    INNER JOIN productos p ON c.id_producto = p.id_producto
    WHERE c.id_usuario = p_id_usuario;

    SET v_total = v_subtotal + p_costo_envio;
    SET v_numero_pedido = CONCAT('HEX', LPAD(FLOOR(RAND() * 999999), 6, '0'));

    INSERT INTO pedidos (id_usuario, id_direccion, id_metodo_pago, numero_pedido, subtotal, costo_envio, total, fecha_entrega_estimada)
    VALUES (p_id_usuario, p_id_direccion, p_id_metodo_pago, v_numero_pedido, v_subtotal, p_costo_envio, v_total, DATE_ADD(CURDATE(), INTERVAL 1 DAY));

    SET v_id_pedido = LAST_INSERT_ID();

    INSERT INTO detalle_pedidos (id_pedido, id_producto, cantidad, precio_unitario, subtotal)
    SELECT v_id_pedido, c.id_producto, c.cantidad, p.precio, (c.cantidad * p.precio)
    FROM carrito c
    INNER JOIN productos p ON c.id_producto = p.id_producto
    WHERE c.id_usuario = p_id_usuario;

    UPDATE productos p
    INNER JOIN carrito c ON p.id_producto = c.id_producto
    SET p.stock = p.stock - c.cantidad
    WHERE c.id_usuario = p_id_usuario;

    DELETE FROM carrito WHERE id_usuario = p_id_usuario;

    SELECT v_id_pedido AS id_pedido, v_numero_pedido AS numero_pedido;
END$$

DELIMITER ;

-- ============================================
-- TRIGGERS
-- ============================================

DELIMITER $$

CREATE TRIGGER trg_validar_stock_carrito
BEFORE INSERT ON carrito
FOR EACH ROW
BEGIN
    DECLARE v_stock INT;
    SELECT stock INTO v_stock FROM productos WHERE id_producto = NEW.id_producto;

    IF v_stock < NEW.cantidad THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Stock insuficiente';
    END IF;
END$$

CREATE TRIGGER trg_actualizar_fecha_carrito
BEFORE UPDATE ON carrito
FOR EACH ROW
BEGIN
    SET NEW.fecha_agregado = CURRENT_TIMESTAMP;
END$$

DELIMITER ;
select*from usuarios;
