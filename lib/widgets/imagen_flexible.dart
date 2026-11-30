import 'package:flutter/material.dart';
import 'package:congelados_esmeralda_movil/services/api_config.dart';

/// Muestra una imagen sin importar de dónde venga:
///  - "assets/..."      -> foto incluida en la app (Image.asset)
///  - "http(s)://..."   -> URL completa (Image.network)
///  - "img/foto.jpg"    -> ruta del servidor, se le pega ApiConfig.baseUrl
/// Si no hay imagen o falla la carga, muestra [respaldo].
class ImagenFlexible extends StatelessWidget {
  final String? ruta;
  final Widget respaldo;
  final BoxFit fit;

  const ImagenFlexible({
    super.key,
    required this.ruta,
    this.respaldo = const SizedBox(),
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final r = ruta?.trim() ?? '';
    if (r.isEmpty) return respaldo;

    if (r.startsWith('assets/')) {
      return Image.asset(
        r,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stack) => respaldo,
      );
    }

    final url = r.startsWith('http') ? r : ApiConfig.urlImagen(r);
    return Image.network(
      url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, progreso) {
        if (progreso == null) return child;
        return const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stack) => respaldo,
    );
  }
}
