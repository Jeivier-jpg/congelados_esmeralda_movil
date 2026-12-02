import 'package:flutter/foundation.dart';
import 'package:congelados_esmeralda_movil/models/pedido.dart';
import 'package:congelados_esmeralda_movil/services/local_storage_service.dart';

/// Repositorio de persistencia local para el historial de pedidos del usuario.
class PedidoLocalRepository {
  PedidoLocalRepository({LocalStorageService? storage})
      : _storage = storage ?? LocalStorageService.instancia;

  final LocalStorageService _storage;

  static List<Pedido> ordenarDescendente(Iterable<Pedido> pedidos) {
    final lista = pedidos.toList();
    lista.sort((a, b) {
      final cmpFecha = b.fecha.compareTo(a.fecha);
      if (cmpFecha != 0) return cmpFecha;
      return b.id.compareTo(a.id);
    });
    return lista;
  }

  Future<List<Pedido>> obtenerPedidos({String? usuario}) async {
    final registros = await _storage.leerPedidos(usuario);
    final pedidos = <Pedido>[];
    for (final registro in registros) {
      try {
        final pedido = Pedido.fromJson(registro);
        if (pedido.id > 0) {
          pedidos.add(pedido);
        }
      } catch (e) {
        debugPrint('Registro de pedido local omitido: $e');
      }
    }
    return ordenarDescendente(pedidos);
  }

  Future<void> sincronizarPedidos(List<Pedido> pedidos, {String? usuario}) {
    final ordenados = ordenarDescendente(pedidos);
    final serializados = ordenados.map((p) => p.toJson()).toList();
    return _storage.guardarPedidos(usuario, serializados);
  }

  Future<void> registrarCompraAtomica(Pedido pedido, {String? usuario}) {
    return _storage.registrarPedidoYVaciarCarrito(usuario, pedido.toJson());
  }

  Future<void> guardarPedido(Pedido pedido, {String? usuario}) {
    return _storage.actualizarPedido(usuario, pedido.toJson());
  }

  Future<void> eliminarPedido(int id, {String? usuario}) {
    return _storage.eliminarPedido(usuario, id);
  }
}
