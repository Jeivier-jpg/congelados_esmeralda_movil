import 'package:flutter/material.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/screens/detalle_producto_screen.dart';
import 'package:congelados_esmeralda_movil/services/producto_service.dart';
import 'package:congelados_esmeralda_movil/utils/busqueda_difusa.dart';
import 'package:congelados_esmeralda_movil/widgets/barra_navegacion.dart';
import 'package:congelados_esmeralda_movil/widgets/estado_carga.dart';
import 'package:congelados_esmeralda_movil/widgets/producto_card.dart';
import 'package:congelados_esmeralda_movil/widgets/sugerencia_busqueda_banner.dart';

class CatalogoScreen extends StatefulWidget {
  const CatalogoScreen({super.key});

  @override
  State<CatalogoScreen> createState() => _CatalogoScreenState();
}

class _CatalogoScreenState extends State<CatalogoScreen> {
  late Future<List<Producto>> _futuroProductos;
  final TextEditingController _busquedaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _futuroProductos = ProductoService.obtenerProductos();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Future<void> _recargar() async {
    final futuro = ProductoService.obtenerProductos(recargar: true);
    setState(() => _futuroProductos = futuro);
    try {
      await futuro;
    } catch (e) {
      debugPrint('Error al recargar catálogo: $e');
    }
  }

  String categoriaSeleccionada = 'Todos';
  String busqueda = '';
  String _orden = 'nombre';
  bool _soloDisponibles = false;

  static const _ordenes = {
    'nombre': 'Nombre (A-Z)',
    'precio_asc': 'Precio: menor a mayor',
    'precio_desc': 'Precio: mayor a menor',
    'stock': 'Más disponibles',
  };

  int get _filtrosActivos =>
      (_orden != 'nombre' ? 1 : 0) + (_soloDisponibles ? 1 : 0);

  List<Producto> _ordenar(List<Producto> lista) {
    int porPrecio(Producto a, Producto b, bool asc) {
      if (a.precio <= 0 && b.precio > 0) return 1;
      if (b.precio <= 0 && a.precio > 0) return -1;
      return asc ? a.precio.compareTo(b.precio) : b.precio.compareTo(a.precio);
    }

    final copia = [...lista];
    switch (_orden) {
      case 'precio_asc':
        copia.sort((a, b) => porPrecio(a, b, true));
      case 'precio_desc':
        copia.sort((a, b) => porPrecio(a, b, false));
      case 'stock':
        copia.sort((a, b) => b.stock.compareTo(a.stock));
      default:
        copia.sort(
          (a, b) => BusquedaDifusa.normalizarTexto(a.nombre)
              .compareTo(BusquedaDifusa.normalizarTexto(b.nombre)),
        );
    }
    return copia;
  }

  void _aplicarSugerencia(String sugerencia, List<Producto> productos) {
    _busquedaController.value = TextEditingValue(
      text: sugerencia,
      selection: TextSelection.collapsed(offset: sugerencia.length),
    );
    final coincideEnFiltroActual = productos.any((p) {
      final okCategoria = categoriaSeleccionada == 'Todos' ||
          p.categoria == categoriaSeleccionada;
      final okStock = !_soloDisponibles || !p.agotado;
      return okCategoria &&
          okStock &&
          BusquedaDifusa.coincideProducto(p, sugerencia);
    });

    final coincideConStock = productos.any(
      (p) =>
          (!_soloDisponibles || !p.agotado) &&
          BusquedaDifusa.coincideProducto(p, sugerencia),
    );

    setState(() {
      busqueda = sugerencia;
      if (!coincideEnFiltroActual) {
        categoriaSeleccionada = 'Todos';
        if (!coincideConStock) {
          _soloDisponibles = false;
        }
      }
    });
  }

  Future<void> _abrirFiltros() async {
    var orden = _orden;
    var soloDisponibles = _soloDisponibles;

    final aplicar = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Filtros',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E1E58))),
                    ),
                    TextButton(
                      onPressed: () => setSheet(() {
                        orden = 'nombre';
                        soloDisponibles = false;
                      }),
                      child: const Text('Limpiar',
                          style: TextStyle(color: Color(0xFF4B0082))),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Ordenar por',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF6B6890))),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final o in _ordenes.entries)
                      ChoiceChip(
                        label: Text(o.value),
                        selected: orden == o.key,
                        onSelected: (_) => setSheet(() => orden = o.key),
                        selectedColor: const Color(0xFF4B0082),
                        showCheckmark: false,
                        labelStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: orden == o.key
                                ? Colors.white
                                : const Color(0xFF1E1E58)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Solo productos disponibles',
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E1E58))),
                  subtitle: const Text('Oculta los agotados',
                      style: TextStyle(fontSize: 12, color: Color(0xFF928EB9))),
                  value: soloDisponibles,
                  activeThumbColor: const Color(0xFF4B0082),
                  onChanged: (v) => setSheet(() => soloDisponibles = v),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF4B0082),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Aplicar',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (aplicar == true && mounted) {
      setState(() {
        _orden = orden;
        _soloDisponibles = soloDisponibles;
      });
    }
  }

  Widget _botonFiltros() {
    final activos = _filtrosActivos;
    return GestureDetector(
      onTap: _abrirFiltros,
      child: Badge(
        isLabelVisible: activos > 0,
        label: Text('$activos'),
        backgroundColor: const Color(0xFF4B0082),
        child: Container(
          height: 48,
          width: 48,
          decoration: BoxDecoration(
            color: activos > 0 ? const Color(0xFFE6E4F5) : Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.tune, color: Color(0xFF1E1E58)),
        ),
      ),
    );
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

  Widget _chipsCategorias(List<String> categorias) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categorias.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = categorias[index];
          final activo = cat == categoriaSeleccionada;
          return GestureDetector(
            onTap: () => setState(() => categoriaSeleccionada = cat),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: activo
                    ? const Color(0xFF4B0082)
                    : const Color(0xFFE6E4F5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(nombreCategoria(cat),
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: activo ? Colors.white : const Color(0xFF1E1E58))),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: _barraSuperior(),
      body: FutureBuilder<List<Producto>>(
        future: _futuroProductos,
        builder: (context, snapshot) {
          final productos = snapshot.data ?? const <Producto>[];
          final categorias = ProductoService.categoriasDe(productos);

          final filtradosContexto = productos.where((p) {
            final okCategoria = categoriaSeleccionada == 'Todos' ||
                p.categoria == categoriaSeleccionada;
            final okStock = !_soloDisponibles || !p.agotado;
            return okCategoria && okStock;
          }).toList();

          final lista = _ordenar(
            filtradosContexto
                .where((p) => BusquedaDifusa.coincideProducto(p, busqueda))
                .toList(),
          );

          final String? sugerencia =
              snapshot.connectionState == ConnectionState.done &&
                      !snapshot.hasError &&
                      busqueda.trim().isNotEmpty &&
                      lista.isEmpty
                  ? (BusquedaDifusa.sugerirTermino(
                          busqueda,
                          filtradosContexto,
                        ) ??
                        BusquedaDifusa.sugerirTermino(busqueda, productos))
                  : null;

          return RefreshIndicator(
            onRefresh: _recargar,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                const Text('Catálogo',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E1E58))),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _busquedaController,
                        textInputAction: TextInputAction.search,
                        onChanged: (v) => setState(() => busqueda = v),
                        style:
                            const TextStyle(fontSize: 14, color: Color(0xFF1E1E58)),
                        decoration: InputDecoration(
                          hintText: 'Buscar arrachera, papas, nuggets...',
                          hintStyle: const TextStyle(
                              fontSize: 13, color: Color(0xFF928EB9)),
                          prefixIcon:
                              const Icon(Icons.search, color: Color(0xFF1E1E58)),
                          suffixIcon: busqueda.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    color: Color(0xFF6B6890),
                                  ),
                                  tooltip: 'Limpiar búsqueda',
                                  onPressed: () {
                                    _busquedaController.clear();
                                    setState(() => busqueda = '');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: EdgeInsets.zero,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _botonFiltros(),
                  ],
                ),
                const SizedBox(height: 12),
                _chipsCategorias(categorias),
                const SizedBox(height: 14),
                if (sugerencia != null) ...[
                  SugerenciaBusquedaBanner(
                    termino: sugerencia,
                    onTap: () => _aplicarSugerencia(sugerencia, productos),
                  ),
                  const SizedBox(height: 14),
                ],
                _contenidoProductos(snapshot, lista),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: const BarraNavegacion(indiceActual: 1),
    );
  }

  Widget _contenidoProductos(
      AsyncSnapshot<List<Producto>> snapshot, List<Producto> lista) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const Cargando();
    }
    if (snapshot.hasError) {
      return ErrorCarga(
        mensaje: snapshot.error.toString().replaceFirst('Exception: ', ''),
        onReintentar: _recargar,
      );
    }
    if (lista.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text('No encontramos productos',
              style: TextStyle(color: Color(0xFF928EB9))),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: lista.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.6,
      ),
      itemBuilder: (context, index) {
        final p = lista[index];
        return GestureDetector(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => DetalleProductoScreen(producto: p))),
          child: ProductoCard(producto: p),
        );
      },
    );
  }
}