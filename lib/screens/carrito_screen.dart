import 'package:flutter/material.dart';

import 'package:congelados_esmeralda_movil/models/item_carrito.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/screens/catalogo_screen.dart';
import 'package:congelados_esmeralda_movil/screens/pedido_enviado_screen.dart';
import 'package:congelados_esmeralda_movil/services/auth_service.dart';
import 'package:congelados_esmeralda_movil/services/carrito_service.dart';
import 'package:congelados_esmeralda_movil/services/pedido_service.dart';
import 'package:congelados_esmeralda_movil/widgets/barra_navegacion.dart';
import 'package:congelados_esmeralda_movil/widgets/imagen_flexible.dart';

class CarritoScreen extends StatefulWidget {
  const CarritoScreen({super.key});

  @override
  State<CarritoScreen> createState() => _CarritoScreenState();
}

class _CarritoScreenState extends State<CarritoScreen> {
  static const _morado = Color(0xFF4B0082);
  static const _azul = Color(0xFF1E1E58);
  static const _gris = Color(0xFF928EB9);

  static const _metodos = {
    'efectivo': 'Efectivo',
    'transferencia': 'Transferencia',
    'tarjeta': 'Tarjeta',
  };

  final _carrito = CarritoService.instancia;
  final _formKey = GlobalKey<FormState>();
  final _direccion =
      TextEditingController(text: AuthService.usuarioActual?.direccion ?? '');
  final _telefono =
      TextEditingController(text: AuthService.usuarioActual?.telefono ?? '');
  String _metodoPago = 'efectivo';
  bool _enviando = false;

  @override
  void dispose() {
    _direccion.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _enviando = true);
    final messenger = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    try {
      final pedido = await PedidoService.crearPedido(
        direccion: _direccion.text,
        telefono: _telefono.text,
        metodoPago: _metodoPago,
      );
      navegador.pushReplacement(MaterialPageRoute(
          builder: (_) => PedidoEnviadoScreen(pedido: pedido)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      messenger.showSnackBar(SnackBar(
        content: Text(e.toString().replaceFirst('Exception: ', '')),
        backgroundColor: const Color(0xFF9B1C1C),
        duration: const Duration(seconds: 4),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text('Mi carrito',
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: _azul)),
        actions: [
          ListenableBuilder(
            listenable: _carrito,
            builder: (context, _) => _carrito.estaVacio
                ? const SizedBox.shrink()
                : TextButton(
                    onPressed: _enviando ? null : _carrito.vaciar,
                    child: const Text('Vaciar',
                        style: TextStyle(color: _morado)),
                  ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _carrito,
        builder: (context, _) =>
            _carrito.estaVacio ? _vacio() : _contenido(),
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: _carrito,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_carrito.estaVacio) _barraConfirmar(),
            const BarraNavegacion(indiceActual: 3),
          ],
        ),
      ),
    );
  }

  Widget _vacio() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shopping_bag_outlined, size: 64, color: _gris),
            const SizedBox(height: 12),
            const Text('Tu carrito está vacío',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold, color: _azul)),
            const SizedBox(height: 4),
            const Text('Agrega productos desde el catálogo',
                style: TextStyle(fontSize: 13, color: _gris)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const CatalogoScreen())),
              style: FilledButton.styleFrom(backgroundColor: _morado),
              child: const Text('Ir al catálogo'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contenido() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          for (final item in _carrito.items) ...[
            _renglon(item),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 10),
          const Text('Entrega',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: _azul)),
          const SizedBox(height: 10),
          _campo(
            controlador: _direccion,
            texto: 'Dirección de entrega',
            icono: Icons.location_on_outlined,
            validador: (v) => (v ?? '').trim().length < 5
                ? 'Escribe la dirección de entrega'
                : null,
          ),
          const SizedBox(height: 10),
          _campo(
            controlador: _telefono,
            texto: 'Teléfono (opcional)',
            icono: Icons.phone_outlined,
            teclado: TextInputType.phone,
          ),
          const SizedBox(height: 18),
          const Text('Método de pago',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: _azul)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final m in _metodos.entries)
                ChoiceChip(
                  label: Text(m.value),
                  selected: _metodoPago == m.key,
                  onSelected: _enviando
                      ? null
                      : (_) => setState(() => _metodoPago = m.key),
                  selectedColor: _morado,
                  labelStyle: TextStyle(
                      color: _metodoPago == m.key ? Colors.white : _azul,
                      fontWeight: FontWeight.w600),
                  showCheckmark: false,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _campo({
    required TextEditingController controlador,
    required String texto,
    required IconData icono,
    String? Function(String?)? validador,
    TextInputType? teclado,
  }) {
    return TextFormField(
      controller: controlador,
      validator: validador,
      keyboardType: teclado,
      enabled: !_enviando,
      decoration: InputDecoration(
        labelText: texto,
        prefixIcon: Icon(icono, color: _gris),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _renglon(ItemCarrito item) {
    final p = item.producto;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 64,
              height: 64,
              color: const Color(0xFFDFE8F1),
              child: ImagenFlexible(
                ruta: p.imagen,
                respaldo: Icon(p.icono, color: _gris),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: _azul)),
                const SizedBox(height: 2),
                Text('${p.precioTexto} c/u · quedan ${p.stock}',
                    style: const TextStyle(fontSize: 12, color: _gris)),
                const SizedBox(height: 4),
                Text(formatearPrecio(item.subtotal),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: _morado)),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFE6E4F5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(item.cantidad == 1 ? Icons.delete_outline : Icons.remove,
                      size: 18, color: _azul),
                  onPressed: _enviando
                      ? null
                      : () => _carrito.cambiarCantidad(p.id, item.cantidad - 1),
                ),
                Text('${item.cantidad}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: _azul)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.add, size: 18, color: _azul),
                  onPressed: _enviando || item.cantidad >= p.stock
                      ? null
                      : () => _carrito.cambiarCantidad(p.id, item.cantidad + 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _barraConfirmar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      color: Colors.white,
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  _carrito.totalArticulos == 1
                      ? '1 artículo'
                      : '${_carrito.totalArticulos} artículos',
                  style: const TextStyle(fontSize: 12, color: _gris)),
              Text(formatearPrecio(_carrito.total),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold, color: _azul)),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _enviando ? null : _confirmar,
                style: FilledButton.styleFrom(
                  backgroundColor: _morado,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: _enviando
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Confirmar pedido',
                        style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
