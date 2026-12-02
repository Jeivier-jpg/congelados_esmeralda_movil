import 'package:flutter/material.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/services/carrito_service.dart';
import 'package:congelados_esmeralda_movil/widgets/imagen_flexible.dart';

class DetalleProductoScreen extends StatefulWidget {
  final Producto producto;

  const DetalleProductoScreen({super.key, required this.producto});

  @override
  State<DetalleProductoScreen> createState() => _DetalleProductoScreenState();
}

class _DetalleProductoScreenState extends State<DetalleProductoScreen> {
  int cantidad = 1;

  Producto get p => widget.producto;

  void _cambiarCantidad(int nueva, int maximo) {
    if (maximo < 1) return;
    setState(() => cantidad = nueva.clamp(1, maximo));
  }

  void _agregar(int cantidadActual) {
    final agregados = CarritoService.instancia.agregar(p, cantidadActual);
    final enCarrito = CarritoService.instancia.cantidadDe(p.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(agregados > 0
            ? '$agregados × ${p.nombre} agregado al carrito'
            : enCarrito >= CarritoService.maxPorProducto
                ? 'Ya tienes el máximo de ${CarritoService.maxPorProducto} unidades de ${p.nombre}'
                : 'Ya tienes en el carrito todo el stock de ${p.nombre}'),
        duration: const Duration(seconds: 2),
      ));
    if (agregados > 0) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CarritoService.instancia,
      builder: (context, _) {
        final enCarrito = CarritoService.instancia.cantidadDe(p.id);
        final maximo = CarritoService.instancia.disponibleParaAgregar(p);
        final cantidadActual = maximo < 1 ? 1 : cantidad.clamp(1, maximo);
        final total = p.precio * cantidadActual;
        final puedeAgregar = p.disponibleParaCompra && maximo >= 1;

        final String textoBoton;
        if (p.agotado) {
          textoBoton = 'Agotado';
        } else if (!p.tienePrecioValido) {
          textoBoton = 'Sin precio disponible';
        } else if (maximo < 1) {
          textoBoton = enCarrito >= CarritoService.maxPorProducto
              ? 'Límite de ${CarritoService.maxPorProducto} en tu carrito'
              : 'Ya está todo en tu carrito';
        } else {
          textoBoton = 'Agregar · ${formatearPrecio(total)}';
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF4F6FB),
          appBar: AppBar(
            backgroundColor: const Color(0xFFF4F6FB),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Color(0xFF1E1E58)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: const Text('Detalle',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E1E58))),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 1.05,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        color: const Color(0xFFDFE8F1),
                        child: _imagen(),
                      ),
                      if (p.etiqueta != null)
                        Positioned(
                          top: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE3C2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(p.etiqueta!,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFB45F00))),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(p.nombre,
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E1E58))),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(p.precioTexto,
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF4B0082))),
                      if (p.precioAnteriorTexto != null)
                        Text(p.precioAnteriorTexto!,
                            style: const TextStyle(
                                fontSize: 12,
                                decoration: TextDecoration.lineThrough,
                                color: Color(0xFF928EB9))),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text([p.marca, p.detalle].where((t) => t.isNotEmpty).join(' · '),
                  style: const TextStyle(
                      fontSize: 13, color: Color(0xFF6B6890))),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Sobre este producto',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E1E58))),
                    const SizedBox(height: 10),
                    _fila(
                        Icons.category_outlined, 'Categoría', p.categoriaTexto),
                    _fila(Icons.inventory_2_outlined, 'Disponibles',
                        p.agotado ? 'Agotado' : '${p.stock}'),
                    if (enCarrito > 0)
                      _fila(Icons.shopping_bag_outlined, 'En tu carrito',
                          '$enCarrito'),
                    if (p.detalle.isNotEmpty)
                      _fila(Icons.scale_outlined, 'Presentación', p.detalle),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              color: Colors.white,
              child: Row(
                children: [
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
                          icon: Icon(
                            Icons.remove,
                            color: maximo < 1 || cantidadActual <= 1
                                ? const Color(0xFFBDBAD9)
                                : const Color(0xFF1E1E58),
                          ),
                          onPressed: maximo < 1 || cantidadActual <= 1
                              ? null
                              : () =>
                                  _cambiarCantidad(cantidadActual - 1, maximo),
                        ),
                        Text('$cantidadActual',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E1E58))),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.add,
                            color: maximo < 1 || cantidadActual >= maximo
                                ? const Color(0xFFBDBAD9)
                                : const Color(0xFF1E1E58),
                          ),
                          onPressed: maximo < 1 || cantidadActual >= maximo
                              ? null
                              : () =>
                                  _cambiarCantidad(cantidadActual + 1, maximo),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: puedeAgregar
                            ? () => _agregar(cantidadActual)
                            : null,
                        icon:
                            const Icon(Icons.shopping_bag_outlined, size: 18),
                        label: Text(textoBoton,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF4B0082),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _fila(IconData icono, String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icono, size: 18, color: const Color(0xFF928EB9)),
          const SizedBox(width: 10),
          Text(titulo,
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B6890))),
          const Spacer(),
          Text(valor,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E1E58))),
        ],
      ),
    );
  }

  Widget _imagen() {
    return ImagenFlexible(
      ruta: p.imagen,
      respaldo: Center(
          child: Icon(p.icono, size: 90, color: const Color(0xFF928EB9))),
    );
  }
}
