import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistencia local estructurada y versionada sobre SharedPreferences.
/// Serializa lecturas/escrituras mediante una cola para evitar condiciones de carrera
/// y aplica migraciones de esquema al detectar versiones anteriores.
class LocalStorageService {
  LocalStorageService({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static final LocalStorageService instancia = LocalStorageService();

  static const String claveBaseDatos = 'ce_local_db';
  static const String claveVersion = 'ce_local_db_version';
  static const int versionActual = 2;
  static const String usuarioInvitado = 'invitado';

  final Future<SharedPreferences> Function() _prefsProvider;
  Future<void> _cola = Future<void>.value();

  /// Normaliza el identificador de usuario para aislar carrito e historial.
  static String normalizarUsuario(String? correo) {
    final limpio = (correo ?? '').trim().toLowerCase();
    return limpio.isEmpty ? usuarioInvitado : limpio;
  }

  /// Ejecuta la migración incremental del esquema local desde [versionOrigen]
  /// hasta [versionDestino] conservando datos existentes válidos.
  static Map<String, dynamic> migrarEsquema(
    Map<String, dynamic>? datosActuales,
    int versionOrigen,
    int versionDestino,
  ) {
    var datos = datosActuales == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(datosActuales);

    if (versionOrigen < 1 && versionDestino >= 1) {
      datos = <String, dynamic>{
        'schema_version': 1,
        'carrito': _listaMapasSegura(datos['carrito']),
        'pedidos': _listaMapasSegura(datos['pedidos']),
      };
    }

    if (versionOrigen < 2 && versionDestino >= 2) {
      final usuariosSaneados = <String, dynamic>{};
      final usuariosPrevios = datos['usuarios'];
      if (usuariosPrevios is Map) {
        for (final entrada in usuariosPrevios.entries) {
          final clave = normalizarUsuario(entrada.key?.toString());
          final valor =
              entrada.value is Map ? entrada.value as Map : const {};
          usuariosSaneados[clave] = <String, dynamic>{
            'carrito': _listaMapasSegura(valor['carrito']),
            'pedidos': _listaMapasSegura(valor['pedidos']),
          };
        }
      }

      final carritoGlobal = _listaMapasSegura(datos['carrito']);
      final pedidosGlobal = _listaMapasSegura(datos['pedidos']);
      if (carritoGlobal.isNotEmpty ||
          pedidosGlobal.isNotEmpty ||
          !usuariosSaneados.containsKey(usuarioInvitado)) {
        final bucketInvitado =
            usuariosSaneados[usuarioInvitado] as Map<String, dynamic>? ??
            <String, dynamic>{
              'carrito': <Map<String, dynamic>>[],
              'pedidos': <Map<String, dynamic>>[],
            };
        if (carritoGlobal.isNotEmpty) {
          bucketInvitado['carrito'] = carritoGlobal;
        }
        if (pedidosGlobal.isNotEmpty) {
          bucketInvitado['pedidos'] = pedidosGlobal;
        }
        usuariosSaneados[usuarioInvitado] = bucketInvitado;
      }

      datos = <String, dynamic>{
        'schema_version': 2,
        'usuarios': usuariosSaneados,
      };
    }

    return _sanearEsquemaV2(datos, versionDestino);
  }

  static Map<String, dynamic> _esquemaVacio() => <String, dynamic>{
        'schema_version': versionActual,
        'usuarios': <String, dynamic>{},
      };

  static Map<String, dynamic> _sanearEsquemaV2(
    Map<String, dynamic> datos,
    int versionDestino,
  ) {
    final usuariosRaw = datos['usuarios'];
    final usuariosSaneados = <String, dynamic>{};
    if (usuariosRaw is Map) {
      for (final entrada in usuariosRaw.entries) {
        final clave = normalizarUsuario(entrada.key?.toString());
        final valor = entrada.value is Map ? entrada.value as Map : const {};
        usuariosSaneados[clave] = <String, dynamic>{
          'carrito': _listaMapasSegura(valor['carrito']),
          'pedidos': _listaMapasSegura(valor['pedidos']),
        };
      }
    }
    return <String, dynamic>{
      'schema_version': versionDestino,
      'usuarios': usuariosSaneados,
    };
  }

  static List<Map<String, dynamic>> _listaMapasSegura(dynamic origen) {
    if (origen is! List) return <Map<String, dynamic>>[];
    final resultado = <Map<String, dynamic>>[];
    for (final item in origen) {
      if (item is Map) {
        resultado.add(Map<String, dynamic>.from(item));
      }
    }
    return resultado;
  }

  Future<T> _encolar<T>(Future<T> Function() accion) {
    final completer = Completer<T>();
    _cola = _cola.catchError((_) {}).then((_) async {
      try {
        completer.complete(await accion());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<SharedPreferences?> _obtenerPrefs() async {
    try {
      return await _prefsProvider();
    } on FlutterError catch (e) {
      // Permite ejecutar pruebas unitarias síncronas sin binding inicializado.
      debugPrint('Almacenamiento local omitido: $e');
      return null;
    } catch (e) {
      debugPrint('No se pudo abrir SharedPreferences: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> _leerBaseDatos(SharedPreferences prefs) async {
    final raw = prefs.getString(claveBaseDatos);
    var versionLeida = prefs.getInt(claveVersion) ?? 0;

    if (raw == null || raw.trim().isEmpty) {
      final vacia = _esquemaVacio();
      if (versionLeida != versionActual) {
        await _guardarBaseDatos(prefs, vacia);
      }
      return vacia;
    }

    Map<String, dynamic>? decodificado;
    try {
      final parsed = jsonDecode(raw);
      if (parsed is Map) {
        decodificado = Map<String, dynamic>.from(parsed);
      }
    } catch (e) {
      debugPrint('JSON local corrupto, reiniciando esquema v$versionActual: $e');
    }

    if (decodificado == null) {
      final limpia = _esquemaVacio();
      await _guardarBaseDatos(prefs, limpia);
      return limpia;
    }

    if (versionLeida == 0 && decodificado['schema_version'] is num) {
      versionLeida = (decodificado['schema_version'] as num).toInt();
    }

    if (versionLeida < versionActual) {
      final migrada = migrarEsquema(decodificado, versionLeida, versionActual);
      await _guardarBaseDatos(prefs, migrada);
      return migrada;
    }

    return _sanearEsquemaV2(decodificado, versionActual);
  }

  Future<void> _guardarBaseDatos(
    SharedPreferences prefs,
    Map<String, dynamic> db,
  ) async {
    db['schema_version'] = versionActual;
    await prefs.setString(claveBaseDatos, jsonEncode(db));
    await prefs.setInt(claveVersion, versionActual);
  }

  Map<String, dynamic> _bucketUsuario(Map<String, dynamic> db, String? usuario) {
    final usuarios = db['usuarios'] as Map<String, dynamic>;
    final clave = normalizarUsuario(usuario);
    final existente = usuarios[clave];
    if (existente is Map<String, dynamic>) {
      return existente;
    }
    final nuevo = <String, dynamic>{
      'carrito': <Map<String, dynamic>>[],
      'pedidos': <Map<String, dynamic>>[],
    };
    usuarios[clave] = nuevo;
    return nuevo;
  }

  Future<List<Map<String, dynamic>>> leerCarrito(String? usuario) {
    return _encolar(() async {
      final prefs = await _obtenerPrefs();
      if (prefs == null) return <Map<String, dynamic>>[];
      final db = await _leerBaseDatos(prefs);
      final bucket = _bucketUsuario(db, usuario);
      return _listaMapasSegura(bucket['carrito']);
    });
  }

  Future<void> guardarCarrito(
    String? usuario,
    List<Map<String, dynamic>> items,
  ) {
    return _encolar(() async {
      final prefs = await _obtenerPrefs();
      if (prefs == null) return;
      final db = await _leerBaseDatos(prefs);
      final bucket = _bucketUsuario(db, usuario);
      bucket['carrito'] = items.map((e) => Map<String, dynamic>.from(e)).toList();
      await _guardarBaseDatos(prefs, db);
    });
  }

  Future<List<Map<String, dynamic>>> leerPedidos(String? usuario) {
    return _encolar(() async {
      final prefs = await _obtenerPrefs();
      if (prefs == null) return <Map<String, dynamic>>[];
      final db = await _leerBaseDatos(prefs);
      final bucket = _bucketUsuario(db, usuario);
      return _listaMapasSegura(bucket['pedidos']);
    });
  }

  Future<void> guardarPedidos(
    String? usuario,
    List<Map<String, dynamic>> pedidos,
  ) {
    return _encolar(() async {
      final prefs = await _obtenerPrefs();
      if (prefs == null) return;
      final db = await _leerBaseDatos(prefs);
      final bucket = _bucketUsuario(db, usuario);
      bucket['pedidos'] =
          pedidos.map((e) => Map<String, dynamic>.from(e)).toList();
      await _guardarBaseDatos(prefs, db);
    });
  }

  /// Registra el pedido en el historial local y limpia el carrito del usuario
  /// dentro de una única operación atómica serializada.
  Future<void> registrarPedidoYVaciarCarrito(
    String? usuario,
    Map<String, dynamic> pedidoJson,
  ) {
    return _encolar(() async {
      final prefs = await _obtenerPrefs();
      if (prefs == null) return;
      final db = await _leerBaseDatos(prefs);
      final bucket = _bucketUsuario(db, usuario);
      final pedidosActuales = _listaMapasSegura(bucket['pedidos']);

      final idNuevo = pedidoJson['id'];
      pedidosActuales.removeWhere((p) => p['id'] == idNuevo);
      pedidosActuales.insert(0, Map<String, dynamic>.from(pedidoJson));

      bucket['pedidos'] = pedidosActuales;
      bucket['carrito'] = <Map<String, dynamic>>[];
      await _guardarBaseDatos(prefs, db);
    });
  }

  Future<void> actualizarPedido(
    String? usuario,
    Map<String, dynamic> pedidoJson,
  ) {
    return _encolar(() async {
      final prefs = await _obtenerPrefs();
      if (prefs == null) return;
      final db = await _leerBaseDatos(prefs);
      final bucket = _bucketUsuario(db, usuario);
      final pedidosActuales = _listaMapasSegura(bucket['pedidos']);

      final idObjetivo = pedidoJson['id'];
      final indice = pedidosActuales.indexWhere((p) => p['id'] == idObjetivo);
      final copia = Map<String, dynamic>.from(pedidoJson);
      if (indice >= 0) {
        pedidosActuales[indice] = copia;
      } else {
        pedidosActuales.insert(0, copia);
      }

      bucket['pedidos'] = pedidosActuales;
      await _guardarBaseDatos(prefs, db);
    });
  }

  Future<void> eliminarPedido(String? usuario, int pedidoId) {
    return _encolar(() async {
      final prefs = await _obtenerPrefs();
      if (prefs == null) return;
      final db = await _leerBaseDatos(prefs);
      final bucket = _bucketUsuario(db, usuario);
      final pedidosActuales = _listaMapasSegura(bucket['pedidos']);
      pedidosActuales.removeWhere((p) {
        final rawId = p['id'];
        final id = rawId is num ? rawId.toInt() : int.tryParse('$rawId');
        return id == pedidoId;
      });
      bucket['pedidos'] = pedidosActuales;
      await _guardarBaseDatos(prefs, db);
    });
  }
}
