import 'package:flutter/material.dart';

/// Círculo de carga mientras llegan los productos.
class Cargando extends StatelessWidget {
  const Cargando({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: CircularProgressIndicator(color: Color(0xFF4B0082)),
      ),
    );
  }
}

/// Mensaje de error con botón para volver a intentar.
class ErrorCarga extends StatelessWidget {
  final String mensaje;
  final VoidCallback onReintentar;

  const ErrorCarga(
      {super.key, required this.mensaje, required this.onReintentar});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          const Icon(Icons.cloud_off, size: 48, color: Color(0xFF928EB9)),
          const SizedBox(height: 10),
          Text(mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF1E1E58))),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onReintentar,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
            style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF4B0082)),
          ),
        ],
      ),
    );
  }
}
