-- Tu tabla `productos` no tiene dónde guardar la foto: se agrega la columna.
ALTER TABLE productos
  ADD COLUMN imagen VARCHAR(255) NULL AFTER stock_minimo;

-- Opción A: foto en el servidor (copia el archivo a api/public/img/)
UPDATE productos SET imagen = 'img/tomahawk.jpg' WHERE nombre = 'Tomahawk IQF';

-- Opción B: foto incluida dentro de la app (assets/productos/ en Flutter)
UPDATE productos SET imagen = 'assets/productos/salmon.jpg' WHERE nombre = 'Salmón Austral';

-- Opción C: URL completa de internet
-- UPDATE productos SET imagen = 'https://tusitio.com/fotos/camarones.jpg' WHERE id = 5;
