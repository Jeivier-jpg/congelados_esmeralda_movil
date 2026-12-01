import 'package:congelados_esmeralda_movil/data/pedidos_data.dart';
import 'package:congelados_esmeralda_movil/models/pedido.dart';
import 'package:congelados_esmeralda_movil/services/api_client.dart';
import 'package:congelados_esmeralda_movil/services/auth_service.dart';
import 'package:congelados_esmeralda_movil/services/carrito_service.dart';
import 'package:congelados_esmeralda_movil/services/producto_service.dart';

class PedidoService {
  static const bool usarDatosDeEjemplo = false;

  static Future<List<Pedido>> obtenerMisPedidos() async {
    if (usarDatosDeEjemplo) {
      await Future.delayed(const Duration(milliseconds: 400));
      final lista = [...pedidosEjemplo];
      lista.sort((a, b) => b.fecha.compareTo(a.fecha));
      return lista;
    }

    if (AuthService.usuarioActual == null) {
      throw Exception('Inicia sesión para ver tus pedidos');
    }
    final datos = await ApiClient.get('/api/pedidos');
    return (datos as List)
        .map((e) => Pedido.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<Pedido> obtenerPedido(int id) async {
    final datos = await ApiClient.get('/api/pedidos/$id');
    return Pedido.fromJson(datos as Map<String, dynamic>);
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
      carrito.vaciar();
      return Pedido.fromJson(datos as Map<String, dynamic>);
    } finally {
      await _recargarProductos();
    }
  }

  static Future<Pedido> cancelarPedido(int id, {String motivo = ''}) async {
    final datos =
        await ApiClient.patch('/api/pedidos/$id/cancelar', {'motivo': motivo});
    await _recargarProductos();
    return Pedido.fromJson(datos as Map<String, dynamic>);
  }

  static Future<void> _recargarProductos() async {
    try {
      final productos = await ProductoService.obtenerProductos(recargar: true);
      CarritoService.instancia.actualizarProductos(productos);
    } catch (_) {}
  }
}
