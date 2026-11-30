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

  /// Foto del producto (columna `imagen`). Puede ser:
  ///  - una ruta del servidor:           "uploads/productos/arrachera.jpg"
  ///  - solo el nombre del archivo:      "arrachera.jpg"
  ///  - una foto dentro de la app:       "assets/productos/arrachera.jpg"
  ///  - una URL completa:                "https://.../arrachera.jpg"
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

  /// Tu BD crea los productos con precio 0.00: se muestra "Sin precio".
  String get precioTexto =>
      precio > 0 ? formatearPrecio(precio) : 'Sin precio';
  String? get precioAnteriorTexto =>
      precioAnterior == null ? null : formatearPrecio(precioAnterior!);

  /// Categoría con acentos para mostrar ("Lacteos" -> "Lácteos").
  String get categoriaTexto => nombreCategoria(categoria);

  /// Ícono de respaldo cuando no hay foto (según el ENUM de la BD).
  IconData get icono {
    switch (categoria) {
      case 'Carnes':
        return Icons.restaurant;
      case 'Pollo':
        return Icons.egg_alt_outlined;
      case 'Papas':
        return Icons.fastfood_outlined;
      case 'Botanas':
        return Icons.local_pizza_outlined;
      case 'Lacteos':
        return Icons.icecream_outlined;
      case 'Frutas':
        return Icons.eco_outlined;
      default:
        return Icons.ac_unit;
    }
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

/// Nombre bonito de una categoría del ENUM de MySQL.
/// El valor real ('Lacteos') se sigue usando para filtrar.
String nombreCategoria(String valor) {
  const conAcento = {'Lacteos': 'Lácteos'};
  return conAcento[valor] ?? valor;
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
