import 'package:flutter/material.dart';
import 'package:congelados_esmeralda_movil/models/pedido.dart';
import 'package:congelados_esmeralda_movil/repositories/pedido_local_repository.dart';
import 'package:congelados_esmeralda_movil/screens/seguimiento_pedido_screen.dart';
import 'package:congelados_esmeralda_movil/services/pedido_service.dart';
import 'package:congelados_esmeralda_movil/widgets/barra_navegacion.dart';
import 'package:congelados_esmeralda_movil/widgets/pedido_card.dart';

class MisPedidosScreen extends StatefulWidget {
  const MisPedidosScreen({super.key});

  @override
  State<MisPedidosScreen> createState() => _MisPedidosScreenState();
}

class _MisPedidosScreenState extends State<MisPedidosScreen> {
  bool verActivos = true;
  List<Pedido> _pedidos = const [];
  bool _cargando = true;
  String? _error;
  int _versionCarga = 0;

  @override
  void initState() {
    super.initState();
    PedidoService.cambios.addListener(_onCambioPedidos);
    _cargarPedidos();
  }

  @override
  void dispose() {
    PedidoService.cambios.removeListener(_onCambioPedidos);
    super.dispose();
  }

  void _onCambioPedidos() {
    if (!mounted) return;
    _versionCarga++;
    final actualizado = PedidoService.ultimoPedidoActualizado;
    final eliminadoId = PedidoService.ultimoPedidoEliminadoId;

    if (actualizado != null) {
      final copia = [..._pedidos];
      final indice = copia.indexWhere((p) => p.id == actualizado.id);
      if (indice >= 0) {
        copia[indice] = actualizado;
      } else {
        copia.insert(0, actualizado);
      }
      setState(() {
        _pedidos = PedidoLocalRepository.ordenarDescendente(copia);
        _cargando = false;
        _error = null;
      });
    } else if (eliminadoId != null) {
      setState(() {
        _pedidos = _pedidos.where((p) => p.id != eliminadoId).toList();
      });
    }

    _cargarPedidos(silencioso: true);
  }

  Future<void> _cargarPedidos({bool silencioso = false}) async {
    final cargaId = ++_versionCarga;
    if (!silencioso && mounted) {
      setState(() {
        _cargando = _pedidos.isEmpty;
        _error = null;
      });
    }
    try {
      final lista = await PedidoService.obtenerMisPedidos();
      if (!mounted || cargaId != _versionCarga) return;
      setState(() {
        _pedidos = PedidoLocalRepository.ordenarDescendente(lista);
        _cargando = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('Error al recargar pedidos: $e');
      if (!mounted || cargaId != _versionCarga) return;
      setState(() {
        _cargando = false;
        if (_pedidos.isEmpty) {
          _error = e.toString().replaceFirst('Exception: ', '');
        }
      });
    }
  }

  Future<void> _recargar() => _cargarPedidos(silencioso: true);

  Future<void> _verSeguimiento(Pedido pedido) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SeguimientoPedidoScreen(pedido: pedido)));
    if (mounted) await _cargarPedidos(silencioso: true);
  }

  PreferredSizeWidget _barraSuperior() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF4B0082),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.ac_unit, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          const Text('Congelados Esmeralda',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E1E58))),
        ],
      ),
      actions: const [
        Padding(
          padding: EdgeInsets.only(right: 16),
          child: CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFFE6E4F5),
            child: Icon(Icons.person_outline,
                color: Color(0xFF4B0082), size: 20),
          ),
        ),
      ],
    );
  }

  Widget _pestanas(int activos, int historial) {
    Widget pestana(String texto, bool seleccionada, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: seleccionada ? const Color(0xFF4B0082) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(texto,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: seleccionada
                        ? Colors.white
                        : const Color(0xFF1E1E58))),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          pestana('Activos ($activos)', verActivos,
              () => setState(() => verActivos = true)),
          pestana('Historial ($historial)', !verActivos,
              () => setState(() => verActivos = false)),
        ],
      ),
    );
  }

  Widget _mensaje(IconData icono, String titulo, String detalle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 50),
      child: Column(
        children: [
          Icon(icono, size: 56, color: const Color(0xFF928EB9)),
          const SizedBox(height: 12),
          Text(titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E1E58))),
          const SizedBox(height: 4),
          Text(detalle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF928EB9))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todos = _pedidos;
    final activos = todos.where((p) => p.estado.esActivo).toList();
    final historial = todos.where((p) => !p.estado.esActivo).toList();
    final lista = verActivos ? activos : historial;

    Widget contenido;
    if (_cargando) {
      contenido = const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF4B0082)),
        ),
      );
    } else if (_error != null) {
      contenido = _mensaje(
          Icons.cloud_off,
          'No pudimos cargar tus pedidos',
          '$_error\nDesliza hacia abajo para intentar de nuevo');
    } else if (lista.isEmpty) {
      contenido = verActivos
          ? _mensaje(Icons.receipt_long, 'No tienes pedidos activos',
              'Cuando hagas un pedido lo verás aquí')
          : _mensaje(Icons.history, 'Sin pedidos anteriores',
              'Aquí aparecerán tus pedidos entregados o cancelados');
    } else {
      contenido = Column(
        children: [
          for (final p in lista)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PedidoCard(
                key: ValueKey(p.id),
                pedido: p,
                onTap: () => _verSeguimiento(p),
                onVerSeguimiento: () => _verSeguimiento(p),
              ),
            ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: _barraSuperior(),
      body: RefreshIndicator(
        onRefresh: _recargar,
        color: const Color(0xFF4B0082),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            const Text('Mis pedidos',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E1E58))),
            const SizedBox(height: 4),
            const Text('Revisa el estado de tus compras',
                style: TextStyle(fontSize: 13, color: Color(0xFF928EB9))),
            const SizedBox(height: 14),
            _pestanas(activos.length, historial.length),
            const SizedBox(height: 16),
            contenido,
          ],
        ),
      ),
      bottomNavigationBar: const BarraNavegacion(indiceActual: 2),
    );
  }
}
