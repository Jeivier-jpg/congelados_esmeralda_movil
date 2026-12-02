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
  contacto   VARCHAR(150) NULL UNIQUE,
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
  creado_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT chk_productos_precio CHECK (precio >= 0),
  CONSTRAINT chk_productos_stock CHECK (stock >= 0)
) ENGINE=InnoDB;

CREATE TABLE pedidos (
  id                  INT AUTO_INCREMENT PRIMARY KEY,
  cliente_id          INT NOT NULL,
  repartidor_id       INT NULL,
  total               DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  metodo_pago         ENUM('efectivo','transferencia','tarjeta') NOT NULL DEFAULT 'efectivo',
  pagado              TINYINT(1) NOT NULL DEFAULT 0,
  estado              ENUM('pendiente','en_camino','entregado','cancelado') NOT NULL DEFAULT 'pendiente',
  direccion_entrega   VARCHAR(255) NULL,
  telefono_entrega    VARCHAR(20)  NULL,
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
  nombre_producto VARCHAR(120) NULL,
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

INSERT INTO productos (nombre, categoria, precio, stock, imagen) VALUES
  ('Fresas Congeladas Penoli',        'Frutas',  97.00,  15, 'uploads/productos/fresas_congeladas_penoli.jpg'),
  ('Arrachera Susazón',               'Carnes',  134.00, 20, 'uploads/productos/arrachera_susazon.jpg'),
  ('Nuggets Congeladas',              'Pollo',   171.00, 12, 'uploads/productos/nuggets_congeladas.jpg'),
  ('Carne San Gabriel',               'Carnes',  208.00, 14, 'uploads/productos/carne_san_gabriel.jpg'),
  ('Tender Bachoco',                  'Pollo',   95.00,  18, 'uploads/productos/tender_bachoco.jpg'),
  ('Lata de queso chedar',            'Lacteos', 132.00, 10, 'uploads/productos/lata_de_queso_chedar.jpg'),
  ('Papas Francesas Mydibel',         'Papas',   169.00, 16, 'uploads/productos/papas_francesas_mydibel.jpg'),
  ('Carne Congelada Norteñita',       'Carnes',  206.00, 17, 'uploads/productos/carne_congelada_nortenita.jpg'),
  ('Papa gajo Mydibel',               'Papas',   93.00,  14, 'uploads/productos/papa_gajo_mydibel.jpg'),
  ('Papas Francesas Sigma',           'Papas',   130.00, 15, 'uploads/productos/papas_francesas_sigma.jpg'),
  ('Carne de hamburguesa Susazón',    'Carnes',  167.00, 18, 'uploads/productos/carne_de_hamburguesa_susazon.jpg'),
  ('Jalapeño Empanizado',             'Botanas', 204.00, 12, 'uploads/productos/jalapeno_empanizado.jpg'),
  ('Papas Francesas Congeladas Vima', 'Papas',   91.00,  16, 'uploads/productos/papas_francesas_congeladas_vima.jpg');
