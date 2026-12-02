import 'package:flutter/foundation.dart';
import 'package:congelados_esmeralda_movil/models/usuario.dart';
import 'package:congelados_esmeralda_movil/services/api_client.dart';
import 'package:congelados_esmeralda_movil/services/carrito_service.dart';
import 'package:congelados_esmeralda_movil/services/storage_service.dart';

class AuthService {
  static final RegExp _formatoCorreo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static Usuario? usuarioActual;

  Future<String?> registrar(
      String nombre, String correo, String contrasena) async {
    final n = nombre.trim();
    final c = correo.trim().toLowerCase();

    if (n.isEmpty) return 'Ingresa tu nombre';
    if (!_formatoCorreo.hasMatch(c)) return 'Ingresa un correo válido';
    if (contrasena.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }

    return _entrar(() => ApiClient.post('/api/auth/registro',
        {'nombre': n, 'correo': c, 'contrasena': contrasena}));
  }

  Future<String?> iniciarSesion(String correo, String contrasena) async {
    final c = correo.trim().toLowerCase();

    if (!_formatoCorreo.hasMatch(c)) return 'Ingresa un correo válido';
    if (contrasena.isEmpty) return 'Ingresa tu contraseña';

    return _entrar(() => ApiClient.post(
        '/api/auth/login', {'correo': c, 'contrasena': contrasena}));
  }

  Future<String?> _entrar(Future<dynamic> Function() peticion) async {
    try {
      final datos = await peticion() as Map<String, dynamic>;
      final token = datos['token'].toString();
      ApiClient.token = token;
      usuarioActual =
          Usuario.fromJson(datos['usuario'] as Map<String, dynamic>);
      await StorageService.guardarToken(token);
      await CarritoService.instancia.cargar(usuario: usuarioActual!.correo);
      return null;
    } catch (e) {
      return _mensaje(e);
    }
  }

  static Future<bool> restaurarSesion() async {
    final token = await StorageService.leerToken();
    if (token == null || token.isEmpty) {
      await CarritoService.instancia.cargar();
      return false;
    }
    ApiClient.token = token;
    try {
      await refrescarUsuario();
      await CarritoService.instancia.cargar(usuario: usuarioActual?.correo);
      return true;
    } on SesionExpiradaException {
      await cerrarSesion();
      return false;
    } catch (e) {
      debugPrint('Error al restaurar sesión: $e');
      ApiClient.token = null;
      usuarioActual = null;
      return false;
    }
  }

  static Future<Usuario> refrescarUsuario() async {
    final datos = await ApiClient.get('/api/auth/yo');
    return usuarioActual = Usuario.fromJson(datos as Map<String, dynamic>);
  }

  static Future<Usuario> actualizarPerfil({
    required String nombre,
    required String telefono,
    required String direccion,
  }) async {
    final datos = await ApiClient.put('/api/perfil', {
      'nombre': nombre.trim(),
      'telefono': telefono.trim(),
      'direccion': direccion.trim(),
    });
    return usuarioActual = Usuario.fromJson(datos as Map<String, dynamic>);
  }

  static Future<void> cambiarContrasena(String actual, String nueva) async {
    if (nueva.length < 6) {
      throw Exception('La contraseña nueva debe tener al menos 6 caracteres');
    }
    await ApiClient.put(
        '/api/perfil/contrasena', {'actual': actual, 'nueva': nueva});
  }

  static Future<void> cerrarSesion() async {
    await CarritoService.instancia.vaciarYPersistir();
    usuarioActual = null;
    ApiClient.token = null;
    await StorageService.borrarToken();
    await CarritoService.instancia.cargar();
  }

  static String _mensaje(Object e) =>
      e.toString().replaceFirst('Exception: ', '');
}
