import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:congelados_esmeralda_movil/data/productos_data.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/services/api_config.dart';

class ProductoService {
  static const bool usarDatosDeEjemplo = false;

  static List<Producto>? _cache;

  static Future<List<Producto>> obtenerProductos({bool recargar = false}) async {
    if (_cache != null && !recargar) return _cache!;

    if (usarDatosDeEjemplo) {
      await Future.delayed(const Duration(milliseconds: 400));
      return _cache = productosEjemplo;
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/api/productos');
    final http.Response resp;
    try {
      resp = await http.get(uri).timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw Exception('El servidor tardó demasiado en responder');
    } on http.ClientException {
      throw Exception('No hay conexión con el servidor');
    }

    if (resp.statusCode != 200) {
      throw Exception('Error del servidor (${resp.statusCode})');
    }

    final datos = jsonDecode(utf8.decode(resp.bodyBytes));
    final lista = (datos is Map ? datos['data'] : datos) as List;
    return _cache = lista
        .map((e) => Producto.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static List<String> categoriasDe(List<Producto> productos) {
    final unicas = <String>{};
    for (final p in productos) {
      if (p.categoria.isNotEmpty) unicas.add(p.categoria);
    }
    return ['Todos', ...unicas];
  }
}
