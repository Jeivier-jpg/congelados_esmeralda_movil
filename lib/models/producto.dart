import 'package:flutter/material.dart';

/// Producto del catálogo (tabla `productos`).
class Producto {
  // ----- Columnas de la tabla `productos` -----
  final int id;
  final String nombre;
  final String categoria;
  final double precio;
  final int stock;
  final int stockMinimo;

  /// Foto del producto. Puede ser:
  ///  - una foto tuya dentro de la app:  "assets/productos/tomahawk.jpg"
  ///  - una ruta del servidor:           "img/tomahawk.jpg"
  ///  - una URL completa:                "https://.../tomahawk.jpg"
  /// Si es null se muestra el ícono de la categoría.
  final String? imagen;

  // ----- Datos opcionales solo para la vista (no están en la BD) -----
  final String marca;
  final String detalle;
  final double? precioAnterior;
  final String? etiqueta;

  const Producto({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.precio,
    this.stock = 0,
    this.stockMinimo = 0,
    this.imagen,
    this.marca = '',
    this.detalle = '',
    this.precioAnterior,
    this.etiqueta,
  });

  /// Convierte un producto que manda la API (JSON) en un [Producto].
  /// Los nombres de las llaves son los de las columnas de MySQL.
  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: _aEntero(json['id']),
      nombre: (json['nombre'] ?? '').toString(),
      categoria: (json['categoria'] ?? '').toString(),
      precio: _aDouble(json['precio']),
      stock: _aEntero(json['stock']),
      stockMinimo: _aEntero(json['stock_minimo']),
      imagen: json['imagen']?.toString(),
      marca: (json['marca'] ?? '').toString(),
      detalle: (json['detalle'] ?? '').toString(),
      precioAnterior: json['precio_anterior'] == null
          ? null
          : _aDouble(json['precio_anterior']),
      etiqueta: json['etiqueta']?.toString(),
    );
  }

  bool get agotado => stock <= 0;
  bool get pocoStock => !agotado && stock <= stockMinimo;

  String get precioTexto => formatearPrecio(precio);
  String? get precioAnteriorTexto =>
      precioAnterior == null ? null : formatearPrecio(precioAnterior!);

  /// Ícono de respaldo cuando no hay foto.
  IconData get icono {
    final c = categoria.toLowerCase();
    if (c.contains('marisco') || c.contains('pescado')) return Icons.set_meal;
    if (c.contains('burger') || c.contains('hamburguesa')) {
      return Icons.lunch_dining;
    }
    return Icons.restaurant;
  }

  // MySQL puede mandar DECIMAL como texto ("29740.00"), por eso se aceptan
  // números y textos.
  static double _aDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0;
  }

  static int _aEntero(dynamic v) {
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}

/// 29740 -> "$29.740" (mismo formato que ya usaba la app).
String formatearPrecio(num valor) {
  final s = valor.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '\$$buf';
}
