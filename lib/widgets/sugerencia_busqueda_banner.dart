import 'package:flutter/material.dart';
import 'package:congelados_esmeralda_movil/theme/app_theme.dart';

/// Banner interactivo estilo YouTube que sugiere un término cercano
/// cuando la búsqueda del usuario tiene errores de escritura.
class SugerenciaBusquedaBanner extends StatelessWidget {
  final String termino;
  final VoidCallback onTap;

  const SugerenciaBusquedaBanner({
    super.key,
    required this.termino,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '¿Quisiste buscar $termino?',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borde),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search,
                    size: 18,
                    color: AppColors.morado,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: '¿Quisiste buscar: ',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textoSecundario,
                        ),
                        children: [
                          TextSpan(
                            text: termino,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontStyle: FontStyle.italic,
                              color: AppColors.morado,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.morado,
                            ),
                          ),
                          const TextSpan(text: '?'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.north_west,
                    size: 16,
                    color: AppColors.morado,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
