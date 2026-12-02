import 'package:congelados_esmeralda_movil/models/producto.dart';

/// Un producto dentro del carrito con su cantidad.
class ItemCarrito {
  final Producto producto;
  final int cantidad;

  const ItemCarrito({required this.producto, this.cantidad = 1});

  double get precioUnitario => producto.precio;

  double get subtotal => precioUnitario * cantidad;

  ItemCarrito copyWith({Producto? producto, int? cantidad}) {
    return ItemCarrito(
      producto: producto ?? this.producto,
      cantidad: cantidad ?? this.cantidad,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'producto': producto.toJson(),
      'cantidad': cantidad,
    };
  }

  factory ItemCarrito.fromJson(Map<String, dynamic> json) {
    final rawProducto = json['producto'];
    if (rawProducto is! Map) {
      throw const FormatException('Producto inválido en item de carrito');
    }
    final rawCantidad = json['cantidad'];
    final cantidad = rawCantidad is num
        ? rawCantidad.toInt()
        : int.tryParse(rawCantidad?.toString() ?? '') ?? 0;

    return ItemCarrito(
      producto: Producto.fromJson(Map<String, dynamic>.from(rawProducto)),
      cantidad: cantidad,
    );
  }
}
