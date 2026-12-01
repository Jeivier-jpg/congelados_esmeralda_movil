import 'package:congelados_esmeralda_movil/models/producto.dart';

class ItemCarrito {
  final Producto producto;
  int cantidad;

  ItemCarrito({required this.producto, required this.cantidad});

  double get subtotal => producto.precio * cantidad;
}
