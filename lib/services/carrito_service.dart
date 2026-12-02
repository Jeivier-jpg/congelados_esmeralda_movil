import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:congelados_esmeralda_movil/models/item_carrito.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/repositories/carrito_repository.dart';

/// Carrito compartido por toda la app con persistencia local automática.
/// Las pantallas lo escuchan con ListenableBuilder para redibujarse solas.
class CarritoService extends ChangeNotifier {
  CarritoService._();
  static final CarritoService instancia = CarritoService._();

  /// Máximo de unidades de un mismo producto por pedido.
  static const int maxPorProducto = 10;

  final List<ItemCarrito> _items = [];
  CarritoRepository _repositorio = CarritoRepository();
  String? _usuarioActivo;
  Future<void> _colaGuardado = Future<void>.value();

  @visibleForTesting
  void configurarRepositorio(CarritoRepository repositorio, {String? usuario}) {
    _repositorio = repositorio;
    _usuarioActivo = usuario;
    _colaGuardado = Future<void>.value();
  }

  /// Permite esperar a que terminen las escrituras pendientes en persistencia local.
  Future<void> esperarGuardado() => _colaGuardado;

  List<ItemCarrito> get items => List.unmodifiable(_items);

  bool get estaVacio => _items.isEmpty;

  int get totalArticulos =>
      _items.fold(0, (suma, item) => suma + item.cantidad);

  double get subtotal =>
      _items.fold(0.0, (suma, item) => suma + item.subtotal);

  /// Por ahora el envío es gratis.
  double get costoEnvio => 0;

  double get total => subtotal + costoEnvio;

  int _buscarIndice(int id) {
    for (var i = 0; i < _items.length; i++) {
      if (_items[i].producto.id == id) return i;
    }
    return -1;
  }

  ItemCarrito? _buscar(int id) {
    final indice = _buscarIndice(id);
    return indice >= 0 ? _items[indice] : null;
  }

  /// Unidades de un producto que hay ahora en el carrito.
  int cantidadDe(int id) => _buscar(id)?.cantidad ?? 0;

  /// Tope de unidades permitidas para un producto (mínimo entre stock y máximo por pedido).
  static int limitePara(Producto producto) {
    if (producto.stock <= 0) return 0;
    return producto.stock < maxPorProducto ? producto.stock : maxPorProducto;
  }

  /// Unidades adicionales que aún se pueden agregar de [producto] al carrito.
  int disponibleParaAgregar(Producto producto) {
    if (!producto.disponibleParaCompra) return 0;
    final limite = limitePara(producto);
    final restante = limite - cantidadDe(producto.id);
    return restante > 0 ? restante : 0;
  }

  void _programarGuardado() {
    final snapshot = List<ItemCarrito>.from(_items);
    final usuario = _usuarioActivo;
    _colaGuardado = _colaGuardado
        .catchError((_) {})
        .then((_) => _repositorio.guardarItems(snapshot, usuario: usuario))
        .catchError((Object e) {
          debugPrint('Error al guardar el carrito localmente: $e');
        });
  }

  /// Carga el carrito persistido del usuario activo (o invitado si es null).
  Future<void> cargar({String? usuario}) async {
    _usuarioActivo = usuario;
    await esperarGuardado();
    final guardados = await _repositorio.obtenerItems(usuario: usuario);
    _items
      ..clear()
      ..addAll(guardados);
    notifyListeners();
  }

  /// Agrega unidades sin pasar del stock ni del límite por pedido.
  /// Si el producto ya estaba, suma a lo que había sin duplicar filas.
  /// Devuelve cuántas unidades se agregaron de verdad.
  int agregar(Producto producto, int cantidad) {
    if (cantidad <= 0 || !producto.disponibleParaCompra) return 0;
    final limite = limitePara(producto);
    if (limite <= 0) return 0;

    final indice = _buscarIndice(producto.id);
    final actual = indice >= 0 ? _items[indice].cantidad : 0;
    final nueva = (actual + cantidad).clamp(0, limite).toInt();
    final agregadas = nueva - actual;
    if (agregadas <= 0) return 0;

    if (indice >= 0) {
      _items[indice] = ItemCarrito(producto: producto, cantidad: nueva);
    } else {
      _items.add(ItemCarrito(producto: producto, cantidad: nueva));
    }
    notifyListeners();
    _programarGuardado();
    return agregadas;
  }

  /// Cambia la cantidad. Con 0 o menos (o si no queda stock) quita el producto.
  void cambiarCantidad(Producto producto, int cantidad) {
    final indice = _buscarIndice(producto.id);
    if (indice < 0) return;

    final item = _items[indice];
    final limite = limitePara(item.producto);
    if (cantidad <= 0 || limite <= 0) {
      _items.removeAt(indice);
    } else {
      _items[indice] = item.copyWith(
        cantidad: cantidad.clamp(1, limite).toInt(),
      );
    }
    notifyListeners();
    _programarGuardado();
  }

  /// Pone al día los productos del carrito con los datos recién bajados de la
  /// API (precio, stock, foto). Quita los que ya no existen, se agotaron o no
  /// tienen precio válido, y ajusta la cantidad de los que quedaron con menos stock.
  void actualizarProductos(List<Producto> productos) {
    final porId = {for (final p in productos) p.id: p};
    _items.removeWhere((item) {
      final nuevo = porId[item.producto.id];
      return nuevo == null || !nuevo.disponibleParaCompra;
    });
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final nuevo = porId[item.producto.id]!;
      final limite = limitePara(nuevo);
      _items[i] = ItemCarrito(
        producto: nuevo,
        cantidad: item.cantidad.clamp(1, limite).toInt(),
      );
    }
    notifyListeners();
    _programarGuardado();
  }

  void quitar(Producto producto) {
    final antes = _items.length;
    _items.removeWhere((item) => item.producto.id == producto.id);
    if (_items.length == antes) return;
    notifyListeners();
    _programarGuardado();
  }

  void vaciar() {
    _items.clear();
    notifyListeners();
    _programarGuardado();
  }

  /// Limpia solo el estado en memoria cuando la persistencia ya fue limpiada
  /// de forma atómica (por ejemplo al confirmar una compra).
  void limpiarSoloMemoria() {
    _items.clear();
    notifyListeners();
  }

  /// Vacía el carrito en memoria y espera a confirmar la limpieza en disco.
  Future<void> vaciarYPersistir() async {
    _items.clear();
    notifyListeners();
    final usuario = _usuarioActivo;
    _colaGuardado = _colaGuardado
        .catchError((_) {})
        .then((_) => _repositorio.vaciar(usuario: usuario))
        .catchError((Object e) {
          debugPrint('Error al vaciar carrito local: $e');
        });
    await _colaGuardado;
  }
}
