import 'package:flutter_test/flutter_test.dart';

import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/services/carrito_service.dart';

void main() {
  const arrachera = Producto(
      id: 2, nombre: 'Arrachera Susazón', categoria: 'Carnes', precio: 134, stock: 2);

  setUp(() => CarritoService.instancia.vaciar());

  test('El carrito no deja pedir más de lo que hay en stock', () {
    final carrito = CarritoService.instancia;
    expect(carrito.agregar(arrachera, 1), 1);
    expect(carrito.agregar(arrachera, 5), 1);
    expect(carrito.cantidadDe(arrachera.id), 2);
    expect(carrito.total, 268);
  });

  test('Al recargar productos se ajusta la cantidad al stock nuevo', () {
    final carrito = CarritoService.instancia;
    carrito.agregar(arrachera, 2);
    carrito.actualizarProductos(const [
      Producto(id: 2, nombre: 'Arrachera Susazón', categoria: 'Carnes', precio: 134, stock: 1),
    ]);
    expect(carrito.cantidadDe(arrachera.id), 1);
  });

  test('Los precios salen con formato de México', () {
    expect(formatearPrecio(134), '\$134.00');
    expect(formatearPrecio(1234.5), '\$1,234.50');
    expect(formatearPrecio(29740), '\$29,740.00');
  });
}
