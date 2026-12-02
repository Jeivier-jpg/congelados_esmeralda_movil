import 'package:flutter/material.dart';

import 'package:congelados_esmeralda_movil/models/estado_pedido.dart';
import 'package:congelados_esmeralda_movil/models/pedido.dart';

class LineaEstados extends StatelessWidget {
  final Pedido pedido;

  const LineaEstados({super.key, required this.pedido});

  static const _morado = Color(0xFF4B0082);
  static const _azul = Color(0xFF1E1E58);
  static const _gris = Color(0xFF928EB9);
  static const _claro = Color(0xFFE6E4F5);

  static String formatoHora(DateTime f) {
    const meses = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
    final hh = f.hour.toString().padLeft(2, '0');
    final mm = f.minute.toString().padLeft(2, '0');
    return '${f.day} ${meses[f.month - 1]} · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final e = pedido.estado;
    final nivel = switch (e) {
      EstadoPedido.entregado => 2,
      EstadoPedido.enCamino => 1,
      _ => 0,
    };

    final pasos = [
      (
        Icons.receipt_long,
        'Pedido recibido',
        'Estamos preparando tus productos',
        formatoHora(pedido.fecha),
      ),
      (
        Icons.local_shipping_outlined,
        'En camino',
        pedido.repartidor == null
            ? 'Tu pedido va hacia tu dirección'
            : 'Lo lleva ${pedido.repartidor}${pedido.unidad == null ? '' : ' · ${pedido.unidad}'}',
        null,
      ),
      (
        Icons.home_outlined,
        'Entregado',
        '¡Disfruta tus productos!',
        pedido.entregadoEn == null ? null : formatoHora(pedido.entregadoEn!),
      ),
    ];

    return Column(
      children: [
        for (var i = 0; i < pasos.length; i++)
          _paso(
            icono: pasos[i].$1,
            titulo: pasos[i].$2,
            detalle: pasos[i].$3,
            hora: pasos[i].$4,
            hecho: i <= nivel,
            actual: i == nivel,
            conectorHecho: i < nivel,
            ultimo: i == pasos.length - 1,
          ),
      ],
    );
  }

  Widget _paso({
    required IconData icono,
    required String titulo,
    required String detalle,
    required String? hora,
    required bool hecho,
    required bool actual,
    required bool conectorHecho,
    required bool ultimo,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: hecho ? _morado : _claro,
                  shape: BoxShape.circle,
                  border: actual
                      ? Border.all(color: const Color(0xFFCBC3EE), width: 4)
                      : null,
                ),
                child: Icon(icono, size: 18, color: hecho ? Colors.white : _gris),
              ),
              if (!ultimo)
                Expanded(
                  child: Container(
                    width: 3,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: conectorHecho ? _morado : _claro,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 6, bottom: ultimo ? 0 : 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(titulo,
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: hecho ? _azul : _gris)),
                      ),
                      if (hora != null && hecho)
                        Text(hora,
                            style: const TextStyle(fontSize: 11, color: _gris)),
                    ],
                  ),
                  if (hecho) ...[
                    const SizedBox(height: 2),
                    Text(detalle,
                        style: const TextStyle(fontSize: 12, color: _gris)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
