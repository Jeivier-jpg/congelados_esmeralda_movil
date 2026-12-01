import 'package:flutter/foundation.dart';

import 'package:congelados_esmeralda_movil/models/item_carrito.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';

class CarritoService extends ChangeNotifier {
  CarritoService._();

  static final CarritoService instancia = CarritoService._();

  final List<ItemCarrito> _items = [];

  List<ItemCarrito> get items => List.unmodifiable(_items);

  bool get estaVacio => _items.isEmpty;

  int get totalArticulos => _items.fold(0, (suma, i) => suma + i.cantidad);

  double get total => _items.fold(0.0, (suma, i) => suma + i.subtotal);

  int cantidadDe(int productoId) {
    for (final i in _items) {
      if (i.producto.id == productoId) return i.cantidad;
    }
    return 0;
  }

  int agregar(Producto producto, int cantidad) {
    final enCarrito = cantidadDe(producto.id);
    final disponible = producto.stock - enCarrito;
    final aAgregar = cantidad > disponible ? disponible : cantidad;
    if (aAgregar <= 0) return 0;

    final i = _items.indexWhere((e) => e.producto.id == producto.id);
    if (i >= 0) {
      _items[i] = ItemCarrito(producto: producto, cantidad: enCarrito + aAgregar);
    } else {
      _items.add(ItemCarrito(producto: producto, cantidad: aAgregar));
    }
    notifyListeners();
    return aAgregar;
  }

  void cambiarCantidad(int productoId, int cantidad) {
    final i = _items.indexWhere((e) => e.producto.id == productoId);
    if (i < 0) return;
    if (cantidad <= 0) {
      _items.removeAt(i);
    } else {
      final item = _items[i];
      item.cantidad =
          cantidad > item.producto.stock ? item.producto.stock : cantidad;
    }
    notifyListeners();
  }

  void quitar(int productoId) => cambiarCantidad(productoId, 0);

  void actualizarProductos(List<Producto> productos) {
    final porId = {for (final p in productos) p.id: p};
    for (var i = _items.length - 1; i >= 0; i--) {
      final nuevo = porId[_items[i].producto.id];
      if (nuevo == null || nuevo.stock <= 0) {
        _items.removeAt(i);
        continue;
      }
      final cantidad =
          _items[i].cantidad > nuevo.stock ? nuevo.stock : _items[i].cantidad;
      _items[i] = ItemCarrito(producto: nuevo, cantidad: cantidad);
    }
    notifyListeners();
  }

  void vaciar() {
    _items.clear();
    notifyListeners();
  }
}
