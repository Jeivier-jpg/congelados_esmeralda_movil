/// Dirección del servidor (la API de Node que está en la carpeta `api/`).
///
/// - Emulador de Android: 10.0.2.2 es "localhost" de tu computadora.
/// - Celular físico: usa la IP de tu PC en la red Wi-Fi, ej. 192.168.1.50.
/// - Chrome / escritorio: http://localhost:3000
class ApiConfig {
  static const String baseUrl = 'http://10.0.2.2:3000';

  /// Carpeta del servidor donde están las fotos de productos.
  static const String carpetaFotos = 'uploads/productos';

  /// Arma la URL completa de la columna `productos.imagen`:
  ///  "uploads/productos/arrachera.jpg" -> http://10.0.2.2:3000/uploads/productos/arrachera.jpg
  ///  "arrachera.jpg" (solo el nombre)  -> http://10.0.2.2:3000/uploads/productos/arrachera.jpg
  static String urlImagen(String ruta) {
    var limpia = ruta.replaceAll('\\', '/');
    if (limpia.startsWith('/')) limpia = limpia.substring(1);
    if (!limpia.contains('/')) limpia = '$carpetaFotos/$limpia';
    return '$baseUrl/${Uri.encodeFull(limpia)}';
  }
}
