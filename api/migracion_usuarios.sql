USE congelados_esmeralda;

ALTER TABLE usuarios
  MODIFY rol ENUM('admin','operador','cliente') NOT NULL DEFAULT 'cliente';

CREATE INDEX idx_clientes_contacto ON clientes (contacto);
