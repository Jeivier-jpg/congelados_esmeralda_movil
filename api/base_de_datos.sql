CREATE DATABASE IF NOT EXISTS congelados_esmeralda
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE congelados_esmeralda;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS pedido_productos;
DROP TABLE IF EXISTS pedidos;
DROP TABLE IF EXISTS productos;
DROP TABLE IF EXISTS repartidores;
DROP TABLE IF EXISTS clientes;
DROP TABLE IF EXISTS usuarios;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE clientes (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  nombre     VARCHAR(120) NOT NULL,
  contacto   VARCHAR(100) NULL,
  telefono   VARCHAR(20)  NULL,
  direccion  VARCHAR(255) NULL,
  creado_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE repartidores (
  id      INT AUTO_INCREMENT PRIMARY KEY,
  nombre  VARCHAR(100) NOT NULL,
  unidad  VARCHAR(50)  NULL,
  activo  TINYINT(1)   NOT NULL DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE productos (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  nombre        VARCHAR(120) NOT NULL,
  categoria     ENUM('Carnes','Pollo','Papas','Botanas','Lacteos','Frutas') NOT NULL,
  precio        DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  stock         INT NOT NULL DEFAULT 0,
  stock_minimo  INT NOT NULL DEFAULT 5,
  imagen        VARCHAR(255) NULL,
  creado_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE pedidos (
  id                  INT AUTO_INCREMENT PRIMARY KEY,
  cliente_id          INT NOT NULL,
  repartidor_id       INT NULL,
  total               DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  metodo_pago         ENUM('efectivo','transferencia','tarjeta') NOT NULL DEFAULT 'efectivo',
  pagado              TINYINT(1) NOT NULL DEFAULT 0,
  estado              ENUM('pendiente','en_camino','entregado','cancelado') NOT NULL DEFAULT 'pendiente',
  hora_entrega        DATETIME NULL,
  creado_at           TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  entregado_at        DATETIME NULL,
  cancelado_at        DATETIME NULL,
  motivo_cancelacion  VARCHAR(150) NULL,
  CONSTRAINT fk_pedidos_cliente
    FOREIGN KEY (cliente_id) REFERENCES clientes(id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_pedidos_repartidor
    FOREIGN KEY (repartidor_id) REFERENCES repartidores(id)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE pedido_productos (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  pedido_id       INT NOT NULL,
  producto_id     INT NOT NULL,
  cantidad        INT NOT NULL,
  precio_unitario DECIMAL(10,2) NOT NULL,
  CONSTRAINT fk_pp_pedido
    FOREIGN KEY (pedido_id) REFERENCES pedidos(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_pp_producto
    FOREIGN KEY (producto_id) REFERENCES productos(id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE usuarios (
  id                 INT AUTO_INCREMENT PRIMARY KEY,
  nombre             VARCHAR(100) NOT NULL,
  correo             VARCHAR(150) NOT NULL UNIQUE,
  contrasena_hash    VARCHAR(255) NOT NULL,
  rol                ENUM('admin','operador','cliente') NOT NULL DEFAULT 'cliente',
  activo             TINYINT(1) NOT NULL DEFAULT 1,
  intentos_fallidos  TINYINT NOT NULL DEFAULT 0,
  bloqueado_hasta    DATETIME NULL,
  creado_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE INDEX idx_pedidos_estado     ON pedidos (estado);
CREATE INDEX idx_pedidos_creado     ON pedidos (creado_at);
CREATE INDEX idx_pp_pedido          ON pedido_productos (pedido_id);
CREATE INDEX idx_productos_categoria ON productos (categoria);
CREATE INDEX idx_clientes_contacto ON clientes (contacto);

INSERT INTO productos (nombre, categoria) VALUES
  ('Fresas Congeladas Penoli',          'Frutas'),
  ('Arrachera Susazón',                 'Carnes'),
  ('Nuggets Congeladas',                'Pollo'),
  ('Carne San Gabriel',                 'Carnes'),
  ('Tender Bachoco',                    'Pollo'),
  ('Lata de queso chedar',              'Lacteos'),
  ('Papas Francesas Mydibel',           'Papas'),
  ('Carne Congelada Norteñita',         'Carnes'),
  ('Papa gajo Mydibel',                 'Papas'),
  ('Papas Francesas Sigma',             'Papas'),
  ('Carne de hamburguesa Susazón',      'Carnes'),
  ('Jalapeño Empanizado',               'Botanas'),
  ('Papas Francesas Congeladas Vima',   'Papas');
