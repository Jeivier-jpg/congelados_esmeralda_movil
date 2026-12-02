import 'package:flutter/material.dart';

import 'package:congelados_esmeralda_movil/models/estado_pedido.dart';
import 'package:congelados_esmeralda_movil/models/pedido.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/services/pedido_service.dart';
import 'package:congelados_esmeralda_movil/widgets/estado_chip.dart';
import 'package:congelados_esmeralda_movil/widgets/imagen_flexible.dart';
import 'package:congelados_esmeralda_movil/widgets/linea_estados.dart';

class SeguimientoPedidoScreen extends StatefulWidget {
  final Pedido pedido;

  const SeguimientoPedidoScreen({super.key, required this.pedido});

  @override
  State<SeguimientoPedidoScreen> createState() =>
      _SeguimientoPedidoScreenState();
}

class _SeguimientoPedidoScreenState extends State<SeguimientoPedidoScreen> {
  static const _morado = Color(0xFF4B0082);
  static const _azul = Color(0xFF1E1E58);
  static const _gris = Color(0xFF928EB9);
  static const _rojo = Color(0xFF9B1C1C);

  late Pedido _pedido = widget.pedido;
  bool _cancelando = false;

  Future<void> _recargar({bool silencioso = false}) async {
    try {
      final nuevo = await PedidoService.obtenerPedido(_pedido.id);
      if (mounted) setState(() => _pedido = nuevo);
    } catch (e) {
      if (!silencioso) {
        _avisar(e);
      } else {
        debugPrint('Error al sincronizar pedido #${_pedido.id}: $e');
      }
    }
  }

  void _avisar(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
  }

  Future<void> _cancelar() async {
    if (_cancelando) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Cancelar el pedido #${_pedido.folio}?'),
        content: const Text(
            'Los productos regresan al inventario y el pedido pasa al historial.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: _rojo),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _cancelando = true);
    try {
      final nuevo = await PedidoService.cancelarPedido(_pedido.id,
          motivo: 'Cancelado por el cliente');
      if (!mounted) return;
      setState(() {
        _pedido = nuevo;
        _cancelando = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Pedido #${_pedido.folio} cancelado')),
        );
    } catch (e) {
      _avisar(e);
      await _recargar(silencioso: true);
      if (mounted) setState(() => _cancelando = false);
    }
  }

  Future<void> _eliminar() async {
    if (_cancelando) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Eliminar el pedido #${_pedido.folio}?'),
        content: const Text(
            'Se borrará de tu historial y no se podrá recuperar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: _rojo),
            child: const Text('Sí, eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _cancelando = true);
    try {
      await PedidoService.eliminarPedido(_pedido.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pedido #${_pedido.folio} eliminado')));
      Navigator.of(context).pop();
    } catch (e) {
      _avisar(e);
      if (mounted) setState(() => _cancelando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _pedido;
    final puedeEliminar = p.estado == EstadoPedido.cancelado ||
        p.estado == EstadoPedido.rechazado ||
        p.estado == EstadoPedido.entregado;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF4F6FB),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _azul),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Pedido #${p.folio}',
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600, color: _azul)),
      ),
      body: RefreshIndicator(
        onRefresh: _recargar,
        color: _morado,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _tarjeta(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Estado del pedido',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _azul)),
                      ),
                      EstadoChip(estado: p.estado),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (p.estado == EstadoPedido.cancelado ||
                      p.estado == EstadoPedido.rechazado)
                    _cancelado(p)
                  else
                    LineaEstados(pedido: p),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _tarjeta(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Productos',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _azul)),
                  const SizedBox(height: 10),
                  for (final item in p.productos) _renglon(item),
                  const Divider(height: 24, color: Color(0xFFE6E4F5)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: _azul)),
                      Text(formatearPrecio(p.total),
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _morado)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _tarjeta(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Entrega y pago',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _azul)),
                  const SizedBox(height: 8),
                  _dato(Icons.location_on_outlined, 'Dirección',
                      p.direccionEntrega.isEmpty ? '—' : p.direccionEntrega),
                  if (p.telefono.isNotEmpty)
                    _dato(Icons.phone_outlined, 'Teléfono', p.telefono),
                  _dato(Icons.payments_outlined, 'Pago',
                      '${p.metodoPagoTexto} · ${p.pagado ? 'Pagado' : 'Pendiente de pago'}'),
                  _dato(Icons.schedule, 'Pedido',
                      LineaEstados.formatoHora(p.fecha)),
                  if (p.horaEntrega != null)
                    _dato(Icons.event_available_outlined, 'Entrega programada',
                        LineaEstados.formatoHora(p.horaEntrega!)),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: p.estado == EstadoPedido.pendiente
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: _cancelando ? null : _cancelar,
                    icon: _cancelando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: _rojo))
                        : const Icon(Icons.cancel_outlined),
                    label: Text(
                        _cancelando ? 'Cancelando...' : 'Cancelar pedido',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _rojo,
                      side: const BorderSide(color: _rojo),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ),
            )
          : puedeEliminar
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _cancelando ? null : _eliminar,
                        icon: _cancelando
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: _rojo))
                            : const Icon(Icons.delete_outline),
                        label: Text(
                            _cancelando
                                ? 'Eliminando...'
                                : 'Eliminar del historial',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _rojo,
                          side: const BorderSide(color: _rojo),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ),
                )
              : null,
    );
  }

  Widget _tarjeta({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  Widget _cancelado(Pedido p) {
    final esRechazado = p.estado == EstadoPedido.rechazado;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE2E2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              esRechazado
                  ? 'Este pedido fue rechazado'
                  : 'Este pedido fue cancelado',
              style: const TextStyle(fontWeight: FontWeight.bold, color: _rojo)),
          if (p.canceladoEn != null) ...[
            const SizedBox(height: 2),
            Text(LineaEstados.formatoHora(p.canceladoEn!),
                style: const TextStyle(fontSize: 12, color: _rojo)),
          ],
          if ((p.motivoCancelacion ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(p.motivoCancelacion!,
                style: const TextStyle(fontSize: 13, color: _azul)),
          ],
        ],
      ),
    );
  }

  Widget _renglon(ProductoPedido item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 44,
              height: 44,
              color: const Color(0xFFDFE8F1),
              child: ImagenFlexible(
                ruta: item.imagen,
                respaldo: const Icon(Icons.ac_unit, color: _gris, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.nombre,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, color: _azul)),
                Text(
                    '${item.cantidad} × ${formatearPrecio(item.precioUnitario)}',
                    style: const TextStyle(fontSize: 12, color: _gris)),
              ],
            ),
          ),
          Text(formatearPrecio(item.subtotal),
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: _azul)),
        ],
      ),
    );
  }

  Widget _dato(IconData icono, String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 18, color: _gris),
          const SizedBox(width: 10),
          SizedBox(
            width: 92,
            child: Text(titulo,
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B6890))),
          ),
          Expanded(
            child: Text(valor,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: _azul)),
          ),
        ],
      ),
    );
  }
}
