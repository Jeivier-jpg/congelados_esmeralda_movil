-- Pon precio, stock y foto a cada producto.
-- 1) Copia cada foto a  api/uploads/productos/  con el nombre de abajo
--    (o cambia el nombre aquí para que coincida con tu archivo).
-- 2) Cambia los 0.00 y 0 por el precio y el stock reales y ejecuta el script.

USE congelados_esmeralda;
-- Workbench bloquea UPDATE sin llave primaria en el WHERE; esto lo permite.
SET SQL_SAFE_UPDATES = 0;

UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/fresas_congeladas_penoli.jpg' WHERE nombre = 'Fresas Congeladas Penoli';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/arrachera_susazon.jpg' WHERE nombre = 'Arrachera Susazón';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/nuggets_congeladas.jpg' WHERE nombre = 'Nuggets Congeladas';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/carne_san_gabriel.jpg' WHERE nombre = 'Carne San Gabriel';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/tender_bachoco.jpg' WHERE nombre = 'Tender Bachoco';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/lata_de_queso_chedar.jpg' WHERE nombre = 'Lata de queso chedar';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/papas_francesas_mydibel.jpg' WHERE nombre = 'Papas Francesas Mydibel';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/carne_congelada_nortenita.jpg' WHERE nombre = 'Carne Congelada Norteñita';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/papa_gajo_mydibel.jpg' WHERE nombre = 'Papa gajo Mydibel';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/papas_francesas_sigma.jpg' WHERE nombre = 'Papas Francesas Sigma';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/carne_de_hamburguesa_susazon.jpg' WHERE nombre = 'Carne de hamburguesa Susazón';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/jalapeno_empanizado.jpg' WHERE nombre = 'Jalapeño Empanizado';
UPDATE productos SET precio = 0.00, stock = 0, imagen = 'uploads/productos/papas_francesas_congeladas_vima.jpg' WHERE nombre = 'Papas Francesas Congeladas Vima';

SET SQL_SAFE_UPDATES = 1;
