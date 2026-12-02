import 'package:flutter/material.dart';

import 'package:congelados_esmeralda_movil/models/pedido.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/screens/catalogo_screen.dart';
import 'package:congelados_esmeralda_movil/screens/mis_pedidos_screen.dart';
import 'package:congelados_esmeralda_movil/screens/seguimiento_pedido_screen.dart';

class PedidoEnviadoScreen extends StatelessWidget {
  final Pedido pedido;

  const PedidoEnviadoScreen({super.key, required this.pedido});

  static const _morado = Color(0xFF4B0082);
  static const _azul = Color(0xFF1E1E58);
  static const _gris = Color(0xFF928EB9);

  void _verSeguimiento(BuildContext context) {
    final navegador = Navigator.of(context);
    navegador.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MisPedidosScreen()),
        (_) => false);
    navegador.push(MaterialPageRoute(
        builder: (_) => SeguimientoPedidoScreen(pedido: pedido)));
  }

  @override
  Widget build(BuildContext context) {
    final articulos = pedido.totalArticulos == 1
        ? '1 artículo'
        : '${pedido.totalArticulos} artículos';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: Color(0xFFDDF5E6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    size: 56, color: Color(0xFF1B6B3A)),
              ),
              const SizedBox(height: 20),
              const Text('¡Pedido enviado!',
                  style: TextStyle(
                      fontSize: 26, fontWeight: FontWeight.bold, color: _azul)),
              const SizedBox(height: 6),
              const Text('Ya lo recibimos y lo estamos preparando',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: _gris)),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _fila('Folio', '#${pedido.folio}'),
                    _fila('Productos', articulos),
                    _fila('Pago', pedido.metodoPagoTexto),
                    if (pedido.direccionEntrega.isNotEmpty)
                      _fila('Entrega', pedido.direccionEntrega),
                    const Divider(height: 20, color: Color(0xFFE6E4F5)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, color: _azul)),
                        Text(formatearPrecio(pedido.total),
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: _morado)),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: () => _verSeguimiento(context),
                  icon: const Icon(Icons.local_shipping_outlined),
                  label: const Text('Ver seguimiento',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  style: FilledButton.styleFrom(
                    backgroundColor: _morado,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const CatalogoScreen()),
                      (_) => false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _morado,
                    side: const BorderSide(color: Color(0xFFCBC3EE)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Seguir comprando',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fila(String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo,
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B6890))),
          const SizedBox(width: 16),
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
