import 'package:flutter/material.dart';
import 'package:congelados_esmeralda_movil/theme/app_theme.dart';

/// Botones  −  1  +  para cambiar la cantidad.
class SelectorCantidad extends StatelessWidget {
  final int cantidad;
  final ValueChanged<int> onCambiar;
  final int minimo;
  final int maximo;
  final bool permitirEliminarEnMinimo;
  final VoidCallback? onEliminarEnMinimo;

  const SelectorCantidad({
    super.key,
    required this.cantidad,
    required this.onCambiar,
    this.minimo = 1,
    this.maximo = 10,
    this.permitirEliminarEnMinimo = false,
    this.onEliminarEnMinimo,
  });

  Widget _boton({
    required IconData icono,
    required Color color,
    required String etiqueta,
    required VoidCallback? onTap,
  }) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: etiqueta,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            child: Center(
              child: Icon(icono, size: 16, color: color),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eliminarEnMinimo =
        cantidad <= minimo &&
        permitirEliminarEnMinimo &&
        onEliminarEnMinimo != null;
    final puedeRestar = cantidad > minimo || eliminarEnMinimo;
    final puedeSumar = cantidad < maximo;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.borde,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _boton(
            icono: eliminarEnMinimo ? Icons.delete_outline : Icons.remove,
            color: eliminarEnMinimo
                ? AppColors.rojoAccion
                : (puedeRestar
                    ? AppColors.azulOscuro
                    : const Color(0xFFBDBAD9)),
            etiqueta:
                eliminarEnMinimo ? 'Quitar producto' : 'Disminuir cantidad',
            onTap: eliminarEnMinimo
                ? onEliminarEnMinimo
                : (cantidad > minimo ? () => onCambiar(cantidad - 1) : null),
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$cantidad',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.azulOscuro,
              ),
            ),
          ),
          _boton(
            icono: Icons.add,
            color:
                puedeSumar ? AppColors.azulOscuro : const Color(0xFFBDBAD9),
            etiqueta: 'Aumentar cantidad',
            onTap: puedeSumar ? () => onCambiar(cantidad + 1) : null,
          ),
        ],
      ),
    );
  }
}