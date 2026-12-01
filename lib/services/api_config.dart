import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String ipManual = '';

  static String get baseUrl {
    if (ipManual.isNotEmpty) return ipManual;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static const String carpetaFotos = 'uploads/productos';

  static String urlImagen(String ruta) {
    var limpia = ruta.replaceAll('\\', '/');
    if (limpia.startsWith('/')) limpia = limpia.substring(1);
    if (!limpia.contains('/')) limpia = '$carpetaFotos/$limpia';
    return '$baseUrl/${Uri.encodeFull(limpia)}';
  }
}
