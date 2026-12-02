import 'package:congelados_esmeralda_movil/models/estado_pedido.dart';

class ProductoPedido {
  final int productoId;
  final String nombre;
  final int cantidad;
  final double precioUnitario;
  final String? imagen;

  const ProductoPedido({
    this.productoId = 0,
    required this.nombre,
    required this.cantidad,
    required this.precioUnitario,
    this.imagen,
  });

  factory ProductoPedido.fromJson(Map<String, dynamic> json) {
    return ProductoPedido(
      productoId: _aEntero(json['producto_id']),
      nombre: (json['nombre'] ?? '').toString(),
      cantidad: _aEntero(json['cantidad']),
      precioUnitario: _aDouble(json['precio_unitario']),
      imagen: json['imagen']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'producto_id': productoId,
      'nombre': nombre,
      'cantidad': cantidad,
      'precio_unitario': precioUnitario,
      'imagen': imagen,
    };
  }

  double get subtotal => cantidad * precioUnitario;
}

class Pedido {
  final int id;
  final String folio;
  final DateTime fecha;
  final EstadoPedido estado;
  final List<ProductoPedido> productos;
  final String direccionEntrega;
  final String telefono;
  final String metodoPago;
  final bool pagado;
  final double? totalRegistrado;
  final DateTime? horaEntrega;
  final DateTime? entregadoEn;
  final DateTime? canceladoEn;
  final String? motivoCancelacion;
  final String? repartidor;
  final String? unidad;

  const Pedido({
    required this.id,
    required this.folio,
    required this.fecha,
    required this.estado,
    required this.productos,
    required this.direccionEntrega,
    this.telefono = '',
    this.metodoPago = 'efectivo',
    this.pagado = false,
    this.totalRegistrado,
    this.horaEntrega,
    this.entregadoEn,
    this.canceladoEn,
    this.motivoCancelacion,
    this.repartidor,
    this.unidad,
  });

  factory Pedido.fromJson(Map<String, dynamic> json) {
    final id = _aEntero(json['id']);
    final productos = (json['productos'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => ProductoPedido.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return Pedido(
      id: id,
      folio: (json['folio'] ?? 'CE-$id').toString(),
      fecha: _aFecha(json['creado_at']) ?? DateTime.now(),
      estado: EstadoPedido.desdeApi((json['estado'] ?? '').toString()),
      productos: productos,
      direccionEntrega: (json['direccion'] ?? '').toString(),
      telefono: (json['telefono'] ?? '').toString(),
      metodoPago: (json['metodo_pago'] ?? 'efectivo').toString(),
      pagado: json['pagado'] == true || json['pagado'] == 1,
      totalRegistrado: json['total'] == null ? null : _aDouble(json['total']),
      horaEntrega: _aFecha(json['hora_entrega']),
      entregadoEn: _aFecha(json['entregado_at']),
      canceladoEn: _aFecha(json['cancelado_at']),
      motivoCancelacion: json['motivo_cancelacion']?.toString(),
      repartidor: json['repartidor']?.toString(),
      unidad: json['unidad']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'folio': folio,
      'creado_at': fecha.toUtc().toIso8601String(),
      'estado': estado.valorApi,
      'direccion': direccionEntrega,
      'telefono': telefono,
      'metodo_pago': metodoPago,
      'pagado': pagado,
      'total': total,
      'hora_entrega': horaEntrega?.toUtc().toIso8601String(),
      'entregado_at': entregadoEn?.toUtc().toIso8601String(),
      'cancelado_at': canceladoEn?.toUtc().toIso8601String(),
      'motivo_cancelacion': motivoCancelacion,
      'repartidor': repartidor,
      'unidad': unidad,
      'productos': productos.map((p) => p.toJson()).toList(),
    };
  }

  int get totalArticulos =>
      productos.fold(0, (suma, p) => suma + p.cantidad);

  double get total {
    if (totalRegistrado != null &&
        (productos.isEmpty || totalRegistrado! > 0)) {
      return totalRegistrado!;
    }
    return productos.fold(0.0, (suma, p) => suma + p.subtotal);
  }

  String get metodoPagoTexto => switch (metodoPago) {
        'transferencia' => 'Transferencia',
        'tarjeta' => 'Tarjeta',
        _ => 'Efectivo',
      };
}

DateTime? _aFecha(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString())?.toLocal();
}

double _aDouble(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '') ?? 0;
}

int _aEntero(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? 0;
}
