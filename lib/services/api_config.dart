/// Dirección del servidor (la API de Node que está en la carpeta `api/`).
///
/// - Emulador de Android: 10.0.2.2 es "localhost" de tu computadora.
/// - Celular físico: usa la IP de tu PC en la red Wi-Fi, ej. 192.168.1.50.
/// - Chrome / escritorio: http://localhost:3000
class ApiConfig {
  static const String baseUrl = 'http://10.0.2.2:3000';

  /// Arma la URL completa de una imagen que el servidor guarda como ruta
  /// relativa, ej. "img/tomahawk.jpg" -> http://10.0.2.2:3000/img/tomahawk.jpg
  static String urlImagen(String ruta) {
    final limpia = ruta.startsWith('/') ? ruta.substring(1) : ruta;
    return '$baseUrl/$limpia';
  }
}
