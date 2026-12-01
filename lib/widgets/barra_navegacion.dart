import 'package:flutter/material.dart';
import 'package:congelados_esmeralda_movil/screens/perfil_screen.dart';

import 'package:congelados_esmeralda_movil/screens/carrito_screen.dart';
import 'package:congelados_esmeralda_movil/screens/catalogo_screen.dart';
import 'package:congelados_esmeralda_movil/screens/home_screen.dart';
import 'package:congelados_esmeralda_movil/screens/mis_pedidos_screen.dart';
import 'package:congelados_esmeralda_movil/services/carrito_service.dart';

class BarraNavegacion extends StatelessWidget {
  final int indiceActual;

  const BarraNavegacion({super.key, required this.indiceActual});

  void _ir(BuildContext context, int i) {
    if (i == indiceActual) return;
    final Widget? destino = switch (i) {
      0 => const HomeScreen(),
      1 => const CatalogoScreen(),
      2 => const MisPedidosScreen(),
      3 => const CarritoScreen(),
      4 => const PerfilScreen(),
      _ => null,
    };
    if (destino == null) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => destino));
  }

  @override
  Widget build(BuildContext context) {
    final carrito = CarritoService.instancia;
    return ListenableBuilder(
      listenable: carrito,
      builder: (context, _) {
        final articulos = carrito.totalArticulos;
        return BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: indiceActual,
          onTap: (i) => _ir(context, i),
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF4B0082),
          unselectedItemColor: const Color(0xFF928EB9),
          selectedFontSize: 11,
          unselectedFontSize: 11,
          items: [
            const BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined), label: 'Inicio'),
            const BottomNavigationBarItem(
                icon: Icon(Icons.grid_view), label: 'Catálogo'),
            const BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long), label: 'Pedidos'),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: articulos > 0,
                label: Text('$articulos'),
                backgroundColor: const Color(0xFF4B0082),
                child: const Icon(Icons.shopping_bag_outlined),
              ),
              label: 'Carrito',
            ),
            const BottomNavigationBarItem(
                icon: Icon(Icons.person_outline), label: 'Perfil'),
          ],
        );
      },
    );
  }
}
