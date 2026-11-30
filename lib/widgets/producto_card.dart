import 'package:flutter/material.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/widgets/imagen_flexible.dart';

class ProductoCard extends StatelessWidget {
  final Producto producto;

  const ProductoCard({super.key, required this.producto});

  @override
  Widget build(BuildContext context) {
    final p = producto;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  color: const Color(0xFFDFE8F1),
                  child: _buildImagen(p),
                ),
                if (p.agotado || p.pocoStock)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.agotado
                            ? const Color(0xFFFDE2E2)
                            : const Color(0xFFFFF1D6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        p.agotado ? 'Agotado' : 'Últimas ${p.stock}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: p.agotado
                              ? const Color(0xFF9B1C1C)
                              : const Color(0xFF8A5A00),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E1E58))),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(p.precioTexto,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E1E58))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  /// Foto del producto (asset, servidor o URL); si no hay, el ícono.
  Widget _buildImagen(Producto p) {
    return ImagenFlexible(
      ruta: p.imagen,
      respaldo: Center(
          child: Icon(p.icono, size: 50, color: const Color(0xFF928EB9))),
    );
  }
}