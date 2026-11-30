import 'package:congelados_esmeralda_movil/models/producto.dart';

/// Productos de prueba para cuando no hay servidor
/// (se usan si `ProductoService.usarDatosDeEjemplo = true`).
///
/// Para usar tus fotos: copia las imágenes a `assets/productos/` y pon la ruta
/// en `imagen`, por ejemplo 'assets/productos/tomahawk.jpg'.
const List<Producto> productosEjemplo = [
  Producto(
    id: 1,
    marca: 'ANGUS BLACK',
    nombre: 'Tomahawk IQF',
    detalle: 'Aprox. 1.2 kg',
    precio: 29740,
    stock: 12,
    stockMinimo: 3,
    etiqueta: '-15%',
    categoria: 'Vacuno',
    imagen: 'assets/productos/tomahawk.jpg',
  ),
  Producto(
    id: 2,
    marca: 'DRY AGED 45D',
    nombre: 'Bife de Chorizo',
    detalle: 'Porción 500 g',
    precio: 14990,
    stock: 20,
    stockMinimo: 5,
    categoria: 'Vacuno',
  ),
  Producto(
    id: 3,
    marca: 'PATAGONIA IQF',
    nombre: 'Salmón Austral',
    detalle: 'Filete 600 g',
    precio: 16800,
    stock: 8,
    stockMinimo: 3,
    categoria: 'Mariscos',
  ),
  Producto(
    id: 4,
    marca: 'WAGYU A5 GRADE',
    nombre: 'Burgers Wagyu',
    detalle: '4 uds x 180 g',
    precio: 18990,
    stock: 2,
    stockMinimo: 4,
    etiqueta: 'TOP SELLER',
    categoria: 'Vacuno',
  ),
  Producto(
    id: 5,
    marca: 'CALIBRE 16/20',
    nombre: 'Camarones Jumbo',
    detalle: 'Bolsa IQF 1.0 kg',
    precio: 20900,
    precioAnterior: 23500,
    stock: 15,
    stockMinimo: 5,
    categoria: 'Mariscos',
  ),
  Producto(
    id: 6,
    marca: 'DUROC PORK',
    nombre: 'Costillar Ahumado',
    detalle: 'Pieza 1.5 kg',
    precio: 17490,
    stock: 0,
    stockMinimo: 2,
    categoria: 'Pork & Cerdo',
  ),
];
