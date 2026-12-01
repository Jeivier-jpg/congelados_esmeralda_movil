import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:congelados_esmeralda_movil/services/api_config.dart';

class SesionExpiradaException implements Exception {
  final String mensaje;

  const SesionExpiradaException(this.mensaje);

  @override
  String toString() => 'Exception: $mensaje';
}

class ApiClient {
  static String? token;

  static Map<String, String> get _encabezados => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Future<dynamic> get(String ruta, {Map<String, String>? consulta}) =>
      _enviar(() => http.get(_uri(ruta, consulta), headers: _encabezados));

  static Future<dynamic> post(String ruta, [Object? cuerpo]) => _enviar(() =>
      http.post(_uri(ruta), headers: _encabezados, body: jsonEncode(cuerpo ?? {})));

  static Future<dynamic> put(String ruta, [Object? cuerpo]) => _enviar(() =>
      http.put(_uri(ruta), headers: _encabezados, body: jsonEncode(cuerpo ?? {})));

  static Future<dynamic> patch(String ruta, [Object? cuerpo]) => _enviar(() =>
      http.patch(_uri(ruta), headers: _encabezados, body: jsonEncode(cuerpo ?? {})));

  static Uri _uri(String ruta, [Map<String, String>? consulta]) {
    final uri = Uri.parse('${ApiConfig.baseUrl}$ruta');
    return consulta == null ? uri : uri.replace(queryParameters: consulta);
  }

  static Future<dynamic> _enviar(Future<http.Response> Function() peticion) async {
    final http.Response resp;
    try {
      resp = await peticion().timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw Exception('El servidor tardó demasiado en responder');
    } on http.ClientException {
      throw Exception('No hay conexión con el servidor');
    }

    dynamic datos;
    try {
      datos = jsonDecode(utf8.decode(resp.bodyBytes));
    } catch (_) {
      datos = null;
    }

    if (resp.statusCode >= 200 && resp.statusCode < 300) return datos;

    final mensaje = datos is Map && datos['error'] != null
        ? datos['error'].toString()
        : 'Error del servidor (${resp.statusCode})';
    if (resp.statusCode == 401 && token != null) {
      throw SesionExpiradaException(mensaje);
    }
    throw Exception(mensaje);
  }
}
