USE congelados_esmeralda;

ALTER TABLE clientes
  MODIFY contacto VARCHAR(150) NULL;

ALTER TABLE pedidos
  ADD COLUMN direccion_entrega VARCHAR(255) NULL AFTER estado,
  ADD COLUMN telefono_entrega  VARCHAR(20)  NULL AFTER direccion_entrega;

ALTER TABLE pedido_productos
  ADD COLUMN nombre_producto VARCHAR(120) NULL AFTER producto_id;

SET SQL_SAFE_UPDATES = 0;

UPDATE pedidos p
JOIN clientes c ON c.id = p.cliente_id
SET p.direccion_entrega = COALESCE(p.direccion_entrega, c.direccion),
    p.telefono_entrega  = COALESCE(p.telefono_entrega, c.telefono);

UPDATE pedido_productos pp
JOIN productos pr ON pr.id = pp.producto_id
SET pp.nombre_producto = COALESCE(pp.nombre_producto, pr.nombre);

SET SQL_SAFE_UPDATES = 1;
