import 'dart:math' as math;

import 'package:congelados_esmeralda_movil/models/producto.dart';

/// Utilidad en Dart puro para normalización de texto en español,
/// filtrado tolerante a tildes/espacios y sugerencias de búsqueda
/// mediante distancia de Levenshtein.
class BusquedaDifusa {
  BusquedaDifusa._();

  static const Map<String, String> _reemplazosAcentos = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
    'ç': 'c',
  };

  static const Set<String> _conectores = {
    'a',
    'con',
    'de',
    'del',
    'el',
    'en',
    'la',
    'las',
    'los',
    'para',
    'por',
    'y',
  };

  static final RegExp _soloAlfanumerico = RegExp(r'[^a-z0-9]');
  static final RegExp _espaciosMultiples = RegExp(r'\s+');
  static final RegExp _separadorPalabras = RegExp(r'[^\s,.;:()/\-]+');

  /// Convierte a minúsculas, elimina tildes/diacríticos (incluyendo ñ -> n
  /// para tolerar búsquedas sin ñ), limpia signos y colapsa espacios extra.
  static String normalizarTexto(String texto) {
    final minusculas = texto.toLowerCase();
    final buffer = StringBuffer();
    for (var i = 0; i < minusculas.length; i++) {
      final caracter = minusculas[i];
      buffer.write(_reemplazosAcentos[caracter] ?? caracter);
    }
    return buffer
        .toString()
        .replaceAll(_soloAlfanumerico, ' ')
        .replaceAll(_espaciosMultiples, ' ')
        .trim();
  }

  /// Divide una cadena normalizada en tokens no vacíos.
  static List<String> tokenizar(String texto) {
    final normalizado = normalizarTexto(texto);
    if (normalizado.isEmpty) return const [];
    return normalizado.split(' ');
  }

  /// Calcula la distancia de edición de Levenshtein entre [a] y [b].
  static int distanciaLevenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final s1 = a.length >= b.length ? a : b;
    final s2 = a.length >= b.length ? b : a;
    final m = s1.length;
    final n = s2.length;

    var anterior = List<int>.generate(n + 1, (j) => j);
    var actual = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= m; i++) {
      actual[0] = i;
      final c1 = s1.codeUnitAt(i - 1);
      for (var j = 1; j <= n; j++) {
        final costo = c1 == s2.codeUnitAt(j - 1) ? 0 : 1;
        final insercion = actual[j - 1] + 1;
        final borrado = anterior[j] + 1;
        final sustitucion = anterior[j - 1] + costo;
        actual[j] = math.min(insercion, math.min(borrado, sustitucion));
      }
      final tmp = anterior;
      anterior = actual;
      actual = tmp;
    }

    return anterior[n];
  }

  /// Umbral máximo de distancia permitido en proporción a la longitud del término.
  static int distanciaMaximaPermitida(int longitud) {
    if (longitud <= 2) return 0;
    if (longitud <= 4) return 1;
    if (longitud <= 8) return 2;
    if (longitud <= 12) return 3;
    return (longitud * 0.30).floor();
  }

  /// Indica si [producto] coincide con [consulta] comparando todos sus tokens
  /// normalizados contra nombre, categoría, marca y etiqueta.
  static bool coincideProducto(Producto producto, String consulta) {
    final tokens = tokenizar(consulta);
    if (tokens.isEmpty) return true;

    final textoBuscable = normalizarTexto(
      '${producto.nombre} ${producto.categoria} ${producto.categoriaTexto} '
      '${producto.marca} ${producto.etiqueta ?? ''}',
    );
    return tokens.every(textoBuscable.contains);
  }

  /// Devuelve el término más cercano del catálogo cuando [consulta] tiene errores
  /// de escritura o no arroja coincidencias, o `null` si no hay una sugerencia confiable.
  static String? sugerirTermino(String consulta, List<Producto> catalogo) {
    final consultaNorm = normalizarTexto(consulta);
    if (consultaNorm.length < 2 || catalogo.isEmpty) return null;

    if (catalogo.any((p) => coincideProducto(p, consultaNorm))) {
      return null;
    }

    final palabras = <String, String>{};
    final frases = <String, String>{};

    void registrarPalabra(String original) {
      final limpia = original.trim();
      final norm = normalizarTexto(limpia);
      if (norm.length < 3 || _conectores.contains(norm)) return;
      palabras.putIfAbsent(norm, () => limpia);
    }

    void registrarFrase(String original) {
      final limpia = original.trim();
      final norm = normalizarTexto(limpia);
      if (norm.length < 3) return;
      frases.putIfAbsent(norm, () => limpia);
    }

    for (final p in catalogo) {
      registrarPalabra(p.categoriaTexto);
      registrarPalabra(p.categoria);
      registrarFrase(p.categoriaTexto);
      registrarFrase(p.nombre);
      if (p.marca.trim().isNotEmpty) registrarFrase(p.marca);
      if ((p.etiqueta ?? '').trim().isNotEmpty) registrarFrase(p.etiqueta!);

      for (final segmento in [
        p.nombre,
        p.marca,
        p.etiqueta ?? '',
      ]) {
        for (final match in _separadorPalabras.allMatches(segmento)) {
          registrarPalabra(match.group(0)!);
        }
      }
    }

    final tokensConsulta = tokenizar(consultaNorm);
    if (tokensConsulta.length == 1) {
      final token = tokensConsulta.first;
      final mejorPalabra = _mejorCandidato(token, palabras);
      final mejorFrase = _mejorCandidato(token, frases);
      final elegido = _elegirMejor(mejorPalabra, mejorFrase);
      if (elegido != null && _esSugerenciaValida(elegido.original, consultaNorm, catalogo)) {
        return elegido.original;
      }
      return null;
    }

    // Estrategia 1: corrección token por token.
    final tokensCorregidos = <String>[];
    var huboCambio = false;
    for (final token in tokensConsulta) {
      if (palabras.containsKey(token)) {
        tokensCorregidos.add(palabras[token]!);
        continue;
      }
      if (token.length >= 2) {
        final match = _mejorCandidato(token, palabras);
        if (match != null) {
          tokensCorregidos.add(match.original);
          huboCambio = true;
          continue;
        }
      }
      tokensCorregidos.add(token);
    }

    _CandidatoEvaluado? candidatoTokens;
    if (huboCambio) {
      final frase = tokensCorregidos.join(' ');
      if (_esSugerenciaValida(frase, consultaNorm, catalogo)) {
        final fraseNorm = normalizarTexto(frase);
        final maxLen = math.max(consultaNorm.length, fraseNorm.length);
        final dist = distanciaLevenshtein(consultaNorm, fraseNorm);
        candidatoTokens = _CandidatoEvaluado(
          original: frase,
          normalizado: fraseNorm,
          distancia: dist,
          similitud: 1.0 - (dist / maxLen),
          mismaInicial: fraseNorm.isNotEmpty && fraseNorm[0] == consultaNorm[0],
          diferenciaLongitud: (fraseNorm.length - consultaNorm.length).abs(),
        );
      }
    }

    // Estrategia 2: frase completa contra nombres/categorías completas del catálogo.
    final candidatoFrase = _mejorCandidato(consultaNorm, frases);
    _CandidatoEvaluado? candidatoFraseValido;
    if (candidatoFrase != null &&
        _esSugerenciaValida(candidatoFrase.original, consultaNorm, catalogo)) {
      candidatoFraseValido = candidatoFrase;
    }

    return _elegirMejor(candidatoTokens, candidatoFraseValido)?.original;
  }

  static bool _esSugerenciaValida(
    String sugerencia,
    String consultaNorm,
    List<Producto> catalogo,
  ) {
    final norm = normalizarTexto(sugerencia);
    if (norm.isEmpty || norm == consultaNorm) return false;
    return catalogo.any((p) => coincideProducto(p, sugerencia));
  }

  static _CandidatoEvaluado? _mejorCandidato(
    String consultaNorm,
    Map<String, String> candidatos,
  ) {
    _CandidatoEvaluado? mejor;
    for (final entrada in candidatos.entries) {
      final candNorm = entrada.key;
      final maxLen = math.max(consultaNorm.length, candNorm.length);
      final limite = distanciaMaximaPermitida(maxLen);
      if ((consultaNorm.length - candNorm.length).abs() > limite) continue;

      final dist = distanciaLevenshtein(consultaNorm, candNorm);
      if (dist == 0 || dist > limite) continue;

      final similitud = 1.0 - (dist / maxLen);
      if (similitud < 0.55) continue;

      final evaluado = _CandidatoEvaluado(
        original: entrada.value,
        normalizado: candNorm,
        distancia: dist,
        similitud: similitud,
        mismaInicial: candNorm[0] == consultaNorm[0],
        diferenciaLongitud: (candNorm.length - consultaNorm.length).abs(),
      );
      mejor = _elegirMejor(mejor, evaluado);
    }
    return mejor;
  }

  static _CandidatoEvaluado? _elegirMejor(
    _CandidatoEvaluado? actual,
    _CandidatoEvaluado? nuevo,
  ) {
    if (nuevo == null) return actual;
    if (actual == null) return nuevo;

    final diffSim = nuevo.similitud - actual.similitud;
    if (diffSim.abs() > 0.001) {
      return diffSim > 0 ? nuevo : actual;
    }
    if (nuevo.distancia != actual.distancia) {
      return nuevo.distancia < actual.distancia ? nuevo : actual;
    }
    if (nuevo.mismaInicial != actual.mismaInicial) {
      return nuevo.mismaInicial ? nuevo : actual;
    }
    if (nuevo.diferenciaLongitud != actual.diferenciaLongitud) {
      return nuevo.diferenciaLongitud < actual.diferenciaLongitud
          ? nuevo
          : actual;
    }
    return nuevo.normalizado.length < actual.normalizado.length ? nuevo : actual;
  }
}

class _CandidatoEvaluado {
  const _CandidatoEvaluado({
    required this.original,
    required this.normalizado,
    required this.distancia,
    required this.similitud,
    required this.mismaInicial,
    required this.diferenciaLongitud,
  });

  final String original;
  final String normalizado;
  final int distancia;
  final double similitud;
  final bool mismaInicial;
  final int diferenciaLongitud;
}
