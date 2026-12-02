import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:congelados_esmeralda_movil/data/pedidos_data.dart';
import 'package:congelados_esmeralda_movil/models/pedido.dart';
import 'package:congelados_esmeralda_movil/repositories/pedido_local_repository.dart';
import 'package:congelados_esmeralda_movil/services/api_client.dart';
import 'package:congelados_esmeralda_movil/services/auth_service.dart';
import 'package:congelados_esmeralda_movil/services/carrito_service.dart';
import 'package:congelados_esmeralda_movil/services/producto_service.dart';

class PedidoService {
  static const bool usarDatosDeEjemplo = false;

  static PedidoLocalRepository _repoLocal = PedidoLocalRepository();

  /// Notifica a las pantallas de pedidos cuando cambia, se crea o se elimina un pedido.
  static final ValueNotifier<int> cambios = ValueNotifier<int>(0);
  static Pedido? ultimoPedidoActualizado;
  static int? ultimoPedidoEliminadoId;

  static void _notificarCambio({Pedido? actualizado, int? eliminadoId}) {
    ultimoPedidoActualizado = actualizado;
    ultimoPedidoEliminadoId = eliminadoId;
    cambios.value++;
  }

  @visibleForTesting
  static void configurarRepositorioLocal(PedidoLocalRepository repo) {
    _repoLocal = repo;
  }

  static String? get _usuario => AuthService.usuarioActual?.correo;

  static Future<List<Pedido>> obtenerMisPedidos() async {
    if (usarDatosDeEjemplo) {
      await Future.delayed(const Duration(milliseconds: 400));
      return PedidoLocalRepository.ordenarDescendente(pedidosEjemplo);
    }

    if (AuthService.usuarioActual == null) {
      throw Exception('Inicia sesión para ver tus pedidos');
    }

    try {
      final datos = await ApiClient.get('/api/pedidos');
      final lista = (datos as List)
          .whereType<Map>()
          .map((e) => Pedido.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final ordenados = PedidoLocalRepository.ordenarDescendente(lista);
      await _repoLocal.sincronizarPedidos(ordenados, usuario: _usuario);
      return ordenados;
    } on SesionExpiradaException {
      rethrow;
    } catch (e) {
      debugPrint(
        'No se pudieron obtener pedidos de la API, usando respaldo local: $e',
      );
      final locales = await _repoLocal.obtenerPedidos(usuario: _usuario);
      if (locales.isNotEmpty) return locales;
      rethrow;
    }
  }

  static Future<Pedido> obtenerPedido(int id) async {
    final datos = await ApiClient.get('/api/pedidos/$id');
    final pedido = Pedido.fromJson(datos as Map<String, dynamic>);
    await _repoLocal.guardarPedido(pedido, usuario: _usuario);
    _notificarCambio(actualizado: pedido);
    return pedido;
  }

  static Future<Pedido> crearPedido({
    required String direccion,
    String telefono = '',
    String metodoPago = 'efectivo',
  }) async {
    if (AuthService.usuarioActual == null) {
      throw Exception('Inicia sesión para hacer tu pedido');
    }
    final carrito = CarritoService.instancia;
    if (carrito.estaVacio) {
      throw Exception('Tu carrito está vacío');
    }

    var recargarPorConflicto = false;
    try {
      final datos = await ApiClient.post('/api/pedidos', {
        'cliente': {
          'telefono': telefono.trim(),
          'direccion': direccion.trim(),
        },
        'metodo_pago': metodoPago,
        'productos': [
          for (final i in carrito.items)
            {'producto_id': i.producto.id, 'cantidad': i.cantidad},
        ],
      });
      final pedido = Pedido.fromJson(datos as Map<String, dynamic>);
      await _repoLocal.registrarCompraAtomica(pedido, usuario: _usuario);
      carrito.limpiarSoloMemoria();
      _notificarCambio(actualizado: pedido);
      unawaited(_recargarProductos());
      return pedido;
    } catch (e) {
      final mensaje = e.toString().toLowerCase();
      if (mensaje.contains('inventario') ||
          mensaje.contains('stock') ||
          mensaje.contains('precio')) {
        recargarPorConflicto = true;
      }
      rethrow;
    } finally {
      if (recargarPorConflicto) {
        await _recargarProductos();
      }
    }
  }

  static Future<Pedido> cancelarPedido(int id, {String motivo = ''}) async {
    final datos =
        await ApiClient.patch('/api/pedidos/$id/cancelar', {'motivo': motivo});
    final pedido = Pedido.fromJson(datos as Map<String, dynamic>);
    await _repoLocal.guardarPedido(pedido, usuario: _usuario);
    _notificarCambio(actualizado: pedido);
    unawaited(_recargarProductos());
    return pedido;
  }

  /// Borra del historial un pedido cancelado o entregado.
  static Future<void> eliminarPedido(int id) async {
    await ApiClient.delete('/api/pedidos/$id');
    await _repoLocal.eliminarPedido(id, usuario: _usuario);
    _notificarCambio(eliminadoId: id);
  }

  static Future<void> _recargarProductos() async {
    try {
      final productos = await ProductoService.obtenerProductos(recargar: true);
      CarritoService.instancia.actualizarProductos(productos);
    } catch (e) {
      debugPrint('Error al recargar catálogo tras operación de pedido: $e');
    }
  }
}
