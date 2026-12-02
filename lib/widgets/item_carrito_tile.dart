import 'package:flutter/material.dart';
import 'package:congelados_esmeralda_movil/models/item_carrito.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/services/carrito_service.dart';
import 'package:congelados_esmeralda_movil/theme/app_theme.dart';
import 'package:congelados_esmeralda_movil/widgets/imagen_flexible.dart';
import 'package:congelados_esmeralda_movil/widgets/selector_cantidad.dart';

/// Renglón del carrito: foto, nombre, precio, cantidad y botón de quitar.
class ItemCarritoTile extends StatelessWidget {
  final ItemCarrito item;
  final ValueChanged<int> onCambiarCantidad;
  final VoidCallback onQuitar;
  final VoidCallback? onSolicitarEliminarPorDecremento;

  const ItemCarritoTile({
    super.key,
    required this.item,
    required this.onCambiarCantidad,
    required this.onQuitar,
    this.onSolicitarEliminarPorDecremento,
  });

  Widget _imagen() {
    final p = item.producto;
    final icono = Center(
      child: Icon(p.icono, size: 32, color: AppColors.gris),
    );
    return ImagenFlexible(ruta: p.imagen, respaldo: icono);
  }

  @override
  Widget build(BuildContext context) {
    final p = item.producto;
    final limite = CarritoService.limitePara(p);
    final maximoSelector = limite > 0 ? limite : 1;
    final alcanzoLimite = limite > 0 && item.cantidad >= limite;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 76,
              height: 76,
              color: const Color(0xFFDFE8F1),
              child: _imagen(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        p.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.azulOscuro,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onQuitar,
                      tooltip: 'Eliminar ${p.nombre}',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 22,
                        color: AppColors.rojoAccion,
                      ),
                    ),
                  ],
                ),
                if (p.detalle.isNotEmpty)
                  Text(
                    p.detalle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.gris,
                    ),
                  ),
                Text(
                  '${formatearPrecio(item.precioUnitario)} c/u',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textoSecundario,
                  ),
                ),
                if (alcanzoLimite)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Máximo disponible: $limite',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.gris,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      formatearPrecio(item.subtotal),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.azulOscuro,
                      ),
                    ),
                    SelectorCantidad(
                      cantidad: item.cantidad,
                      maximo: maximoSelector,
                      permitirEliminarEnMinimo: true,
                      onEliminarEnMinimo:
                          onSolicitarEliminarPorDecremento ?? onQuitar,
                      onCambiar: onCambiarCantidad,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}