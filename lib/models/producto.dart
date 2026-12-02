import 'package:flutter/material.dart';

class Producto {
  final int id;
  final String nombre;
  final String categoria;
  final double precio;
  final int stock;
  final int stockMinimo;

  final String? imagen;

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
  bool get tienePrecioValido => precio > 0;
  bool get disponibleParaCompra => !agotado && tienePrecioValido;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'categoria': categoria,
      'precio': precio,
      'stock': stock,
      'stock_minimo': stockMinimo,
      'imagen': imagen,
      'marca': marca,
      'detalle': detalle,
      'precio_anterior': precioAnterior,
      'etiqueta': etiqueta,
    };
  }

  String get precioTexto =>
      precio > 0 ? formatearPrecio(precio) : 'Sin precio';
  String? get precioAnteriorTexto =>
      precioAnterior == null ? null : formatearPrecio(precioAnterior!);

  String get categoriaTexto => nombreCategoria(categoria);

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

  static double _aDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0;
  }

  static int _aEntero(dynamic v) {
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }
}

String nombreCategoria(String valor) {
  const conAcento = {'Lacteos': 'Lácteos'};
  return conAcento[valor] ?? valor;
}

String formatearPrecio(num valor) {
  final centavos = (valor * 100).round();
  final signo = centavos < 0 ? '-' : '';
  final entero = (centavos.abs() ~/ 100).toString();
  final decimales = (centavos.abs() % 100).toString().padLeft(2, '0');
  final buf = StringBuffer();
  for (var i = 0; i < entero.length; i++) {
    if (i > 0 && (entero.length - i) % 3 == 0) buf.write(',');
    buf.write(entero[i]);
  }
  return '$signo\$$buf.$decimales';
}
