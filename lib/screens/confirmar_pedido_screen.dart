import 'package:flutter/material.dart';

import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/screens/pedido_enviado_screen.dart';
import 'package:congelados_esmeralda_movil/services/auth_service.dart';
import 'package:congelados_esmeralda_movil/services/carrito_service.dart';
import 'package:congelados_esmeralda_movil/services/pedido_service.dart';

class ConfirmarPedidoScreen extends StatefulWidget {
  const ConfirmarPedidoScreen({super.key});

  @override
  State<ConfirmarPedidoScreen> createState() => _ConfirmarPedidoScreenState();
}

class _ConfirmarPedidoScreenState extends State<ConfirmarPedidoScreen> {
  static const _morado = Color(0xFF4B0082);
  static const _azul = Color(0xFF1E1E58);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _direccion;
  late final TextEditingController _telefono;
  String _metodoPago = 'efectivo';
  bool _enviando = false;

  CarritoService get _carrito => CarritoService.instancia;

  @override
  void initState() {
    super.initState();
    final u = AuthService.usuarioActual;
    _direccion = TextEditingController(text: u?.direccion ?? '');
    _telefono = TextEditingController(text: u?.telefono ?? '');
  }

  @override
  void dispose() {
    _direccion.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (_enviando || _carrito.estaVacio) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _enviando = true);
    try {
      final pedido = await PedidoService.crearPedido(
        direccion: _direccion.text,
        telefono: _telefono.text,
        metodoPago: _metodoPago,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => PedidoEnviadoScreen(pedido: pedido)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString().replaceFirst('Exception: ', '')),
      ));
    }
  }

  InputDecoration _decoracion(String etiqueta, IconData icono) {
    return InputDecoration(
      labelText: etiqueta,
      prefixIcon: Icon(icono, color: _morado),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _filaResumen(String titulo, String valor, {bool destacado = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(titulo,
              style: TextStyle(
                  fontSize: destacado ? 16 : 13,
                  fontWeight: destacado ? FontWeight.bold : FontWeight.normal,
                  color: destacado ? _azul : const Color(0xFF6B6890))),
          Text(valor,
              style: TextStyle(
                  fontSize: destacado ? 18 : 13,
                  fontWeight: FontWeight.bold,
                  color: destacado ? _morado : _azul)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _carrito,
      builder: (context, _) {
        final carritoVacio = _carrito.estaVacio;
        return Scaffold(
          backgroundColor: const Color(0xFFF4F6FB),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: _azul),
            title: const Text('Confirmar pedido',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: _azul)),
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (carritoVacio) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE2E2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tu carrito quedó vacío',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF9B1C1C),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Los productos ya no están disponibles o el carrito se vació. Regresa para agregar artículos.',
                          style: TextStyle(fontSize: 13, color: _azul),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Volver al carrito'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const Text('Entrega',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _azul)),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _direccion,
                  enabled: !_enviando,
                  textInputAction: TextInputAction.next,
                  decoration:
                      _decoracion('Dirección de entrega', Icons.place_outlined),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Ingresa la dirección de entrega'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _telefono,
                  enabled: !_enviando,
                  keyboardType: TextInputType.phone,
                  decoration: _decoracion('Teléfono', Icons.phone_outlined),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Ingresa un teléfono de contacto'
                      : null,
                ),
                const SizedBox(height: 20),
                const Text('Método de pago',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _azul)),
                const SizedBox(height: 6),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: RadioGroup<String>(
                    groupValue: _metodoPago,
                    onChanged: (v) {
                      if (!_enviando && v != null) {
                        setState(() => _metodoPago = v);
                      }
                    },
                    child: const Column(
                      children: [
                        RadioListTile<String>(
                            value: 'efectivo',
                            activeColor: _morado,
                            title: Text('Efectivo')),
                        RadioListTile<String>(
                            value: 'transferencia',
                            activeColor: _morado,
                            title: Text('Transferencia')),
                        RadioListTile<String>(
                            value: 'tarjeta',
                            activeColor: _morado,
                            title: Text('Tarjeta')),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (!carritoVacio) ...[
                  const Text('Productos',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _azul)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        for (final item in _carrito.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.cantidad} × ${item.producto.nombre}',
                                    style: const TextStyle(
                                        fontSize: 13, color: _azul),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  formatearPrecio(item.subtotal),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _azul,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      _filaResumen(
                          'Subtotal', formatearPrecio(_carrito.subtotal)),
                      _filaResumen(
                          'Envío',
                          _carrito.costoEnvio == 0
                              ? 'Gratis'
                              : formatearPrecio(_carrito.costoEnvio)),
                      const Divider(height: 20, color: Color(0xFFE6E4F5)),
                      _filaResumen('Total', formatearPrecio(_carrito.total),
                          destacado: true),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: (_enviando || carritoVacio) ? null : _confirmar,
                  style: FilledButton.styleFrom(
                    backgroundColor: _morado,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _enviando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(
                          carritoVacio
                              ? 'Carrito vacío'
                              : 'Confirmar pedido · ${formatearPrecio(_carrito.total)}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
