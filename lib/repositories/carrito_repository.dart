import 'package:flutter/foundation.dart';
import 'package:congelados_esmeralda_movil/models/item_carrito.dart';
import 'package:congelados_esmeralda_movil/services/local_storage_service.dart';

/// Repositorio de persistencia local para los artículos del carrito.
class CarritoRepository {
  CarritoRepository({LocalStorageService? storage})
      : _storage = storage ?? LocalStorageService.instancia;

  final LocalStorageService _storage;

  Future<List<ItemCarrito>> obtenerItems({String? usuario}) async {
    final registros = await _storage.leerCarrito(usuario);
    final items = <ItemCarrito>[];
    for (final registro in registros) {
      try {
        final item = ItemCarrito.fromJson(registro);
        if (item.producto.id > 0 && item.cantidad > 0) {
          items.add(item);
        }
      } catch (e) {
        debugPrint('Registro de carrito omitido por formato inválido: $e');
      }
    }
    return items;
  }

  Future<void> guardarItems(List<ItemCarrito> items, {String? usuario}) {
    final serializados = items.map((item) => item.toJson()).toList();
    return _storage.guardarCarrito(usuario, serializados);
  }

  Future<void> vaciar({String? usuario}) {
    return _storage.guardarCarrito(usuario, const []);
  }
}
