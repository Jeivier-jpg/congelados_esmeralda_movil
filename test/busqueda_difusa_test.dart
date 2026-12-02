import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:congelados_esmeralda_movil/data/productos_data.dart';
import 'package:congelados_esmeralda_movil/utils/busqueda_difusa.dart';
import 'package:congelados_esmeralda_movil/widgets/sugerencia_busqueda_banner.dart';

void main() {
  test('Normaliza mayúsculas, tildes, ñ y espacios múltiples', () {
    expect(
      BusquedaDifusa.normalizarTexto('  Arrachera   SUSAZÓN  '),
      'arrachera susazon',
    );
    expect(
      BusquedaDifusa.normalizarTexto('Jalapeño  Empanizado!'),
      'jalapeno empanizado',
    );
    expect(
      BusquedaDifusa.normalizarTexto('LÁCTEOS   '),
      'lacteos',
    );
  });

  test('coincideProducto soporta tildes faltantes, multi-token y categoría', () {
    final arrachera = productosEjemplo.firstWhere((p) => p.id == 2);
    final jalapeno = productosEjemplo.firstWhere((p) => p.id == 12);
    final papasVima = productosEjemplo.firstWhere((p) => p.id == 13);
    final queso = productosEjemplo.firstWhere((p) => p.id == 6);

    expect(BusquedaDifusa.coincideProducto(arrachera, 'arrachera susazon'), isTrue);
    expect(BusquedaDifusa.coincideProducto(jalapeno, 'jalapeno'), isTrue);
    expect(BusquedaDifusa.coincideProducto(papasVima, '  papas   vima '), isTrue);
    expect(BusquedaDifusa.coincideProducto(queso, 'lácteos'), isTrue);
    expect(BusquedaDifusa.coincideProducto(arrachera, ''), isTrue);
  });

  test('distanciaLevenshtein calcula ediciones correctamente', () {
    expect(BusquedaDifusa.distanciaLevenshtein('gato', 'gato'), 0);
    expect(BusquedaDifusa.distanciaLevenshtein('', 'abc'), 3);
    expect(BusquedaDifusa.distanciaLevenshtein('gato', 'pato'), 1);
    expect(BusquedaDifusa.distanciaLevenshtein('arachera', 'arrachera'), 1);
  });

  test('sugerirTermino propone correcciones válidas del catálogo y evita ruido', () {
    final casos = {
      'arachera': 'Arrachera',
      'nugets': 'Nuggets',
      'frezas': 'Fresas',
      'papaz': 'Papas',
      'jalapenio': 'Jalapeño',
      'laktios': 'Lácteos',
      'arachera susason': 'Arrachera Susazón',
    };

    for (final entrada in casos.entries) {
      final sugerencia = BusquedaDifusa.sugerirTermino(
        entrada.key,
        productosEjemplo,
      );
      expect(
        sugerencia,
        entrada.value,
        reason: 'Para "${entrada.key}" se esperaba "${entrada.value}"',
      );
      expect(
        productosEjemplo.any(
          (p) => BusquedaDifusa.coincideProducto(p, sugerencia!),
        ),
        isTrue,
      );
    }

    expect(
      BusquedaDifusa.sugerirTermino('xyz12399', productosEjemplo),
      isNull,
    );
    expect(
      BusquedaDifusa.sugerirTermino('a', productosEjemplo),
      isNull,
    );
  });

  testWidgets('SugerenciaBusquedaBanner muestra el término y responde al toque', (
    tester,
  ) async {
    var tocado = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SugerenciaBusquedaBanner(
            termino: 'Arrachera',
            onTap: () => tocado = true,
          ),
        ),
      ),
    );

    expect(find.textContaining('¿Quisiste buscar:'), findsOneWidget);
    expect(find.textContaining('Arrachera'), findsOneWidget);

    await tester.tap(find.byType(SugerenciaBusquedaBanner));
    await tester.pump();
    expect(tocado, isTrue);
  });
}
