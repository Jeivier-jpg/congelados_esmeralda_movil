import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/repositories/carrito_repository.dart';
import 'package:congelados_esmeralda_movil/screens/carrito_screen.dart';
import 'package:congelados_esmeralda_movil/services/carrito_service.dart';
import 'package:congelados_esmeralda_movil/services/local_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const arrachera = Producto(
    id: 2,
    nombre: 'Arrachera Susazón',
    categoria: 'Carnes',
    precio: 134,
    stock: 15,
  );
  const nuggets = Producto(
    id: 3,
    nombre: 'Nuggets Congeladas',
    categoria: 'Pollo',
    precio: 171,
    stock: 3,
  );
  const agotado = Producto(
    id: 6,
    nombre: 'Lata de queso chedar',
    categoria: 'Lacteos',
    precio: 132,
    stock: 0,
  );
  const sinPrecio = Producto(
    id: 99,
    nombre: 'Producto sin precio',
    categoria: 'Carnes',
    precio: 0,
    stock: 10,
  );

  group('Persistencia local de carrito', () {
    late LocalStorageService storage;
    late CarritoRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = LocalStorageService();
      repo = CarritoRepository(storage: storage);
      CarritoService.instancia.configurarRepositorio(
        repo,
        usuario: 'cliente@esmeralda.com',
      );
      await CarritoService.instancia.vaciarYPersistir();
    });

    tearDown(() async {
      await CarritoService.instancia.esperarGuardado();
      CarritoService.instancia.configurarRepositorio(CarritoRepository());
      CarritoService.instancia.limpiarSoloMemoria();
    });

    test('Persiste carrito en disco y lo recupera al simular reinicio', () async {
      final carrito = CarritoService.instancia;

      expect(carrito.agregar(arrachera, 2), 2);
      // Agregar el mismo producto suma cantidad en la misma fila.
      expect(carrito.agregar(arrachera, 3), 3);
      expect(carrito.agregar(nuggets, 2), 2);
      expect(carrito.items.length, 2);
      expect(carrito.cantidadDe(arrachera.id), 5);
      expect(carrito.totalArticulos, 7);
      expect(carrito.subtotal, 5 * 134 + 2 * 171);

      await carrito.esperarGuardado();

      // Simular reinicio limpiando RAM y creando un nuevo repositorio/servicio.
      carrito.limpiarSoloMemoria();
      expect(carrito.estaVacio, isTrue);

      final nuevoStorage = LocalStorageService();
      final nuevoRepo = CarritoRepository(storage: nuevoStorage);
      carrito.configurarRepositorio(nuevoRepo, usuario: 'cliente@esmeralda.com');
      await carrito.cargar(usuario: 'cliente@esmeralda.com');

      expect(carrito.items.length, 2);
      expect(carrito.cantidadDe(arrachera.id), 5);
      expect(carrito.cantidadDe(nuggets.id), 2);
      expect(carrito.total, 5 * 134 + 2 * 171);
    });

    test('Eliminar individual y vaciar reflejan cambio inmediato en UI y BD local', () async {
      final carrito = CarritoService.instancia;
      carrito.agregar(arrachera, 2);
      carrito.agregar(nuggets, 1);
      await carrito.esperarGuardado();

      carrito.quitar(arrachera);
      expect(carrito.items.length, 1);
      expect(carrito.cantidadDe(arrachera.id), 0);
      await carrito.esperarGuardado();

      var enDisco = await repo.obtenerItems(usuario: 'cliente@esmeralda.com');
      expect(enDisco.length, 1);
      expect(enDisco.first.producto.id, nuggets.id);

      carrito.vaciar();
      expect(carrito.estaVacio, isTrue);
      await carrito.esperarGuardado();

      enDisco = await repo.obtenerItems(usuario: 'cliente@esmeralda.com');
      expect(enDisco, isEmpty);
    });

    test('Casos borde: stock 0/negativo, precio 0, cantidad <= 0 y límite 10', () async {
      final carrito = CarritoService.instancia;

      expect(carrito.agregar(agotado, 1), 0);
      expect(carrito.agregar(sinPrecio, 1), 0);
      expect(
        carrito.agregar(
          const Producto(
            id: 50,
            nombre: 'Stock negativo',
            categoria: 'Carnes',
            precio: 100,
            stock: -3,
          ),
          1,
        ),
        0,
      );
      expect(carrito.agregar(arrachera, 0), 0);
      expect(carrito.agregar(arrachera, -2), 0);

      // Tope de 10 por producto aunque haya 15 en stock.
      expect(carrito.agregar(arrachera, 15), 10);
      expect(carrito.disponibleParaAgregar(arrachera), 0);

      // Bajar cantidad a 0 elimina sin lanzar ArgumentError.
      carrito.cambiarCantidad(arrachera, 0);
      expect(carrito.cantidadDe(arrachera.id), 0);

      // Si un producto en carrito queda con stock 0, cambiarCantidad lo elimina sin crash.
      carrito.agregar(nuggets, 2);
      carrito.actualizarProductos([
        const Producto(
          id: 3,
          nombre: 'Nuggets Congeladas',
          categoria: 'Pollo',
          precio: 171,
          stock: 0,
        ),
      ]);
      expect(carrito.estaVacio, isTrue);
    });

    test('Aislamiento de carrito entre usuarios distintos', () async {
      final carrito = CarritoService.instancia;

      await carrito.cargar(usuario: 'ana@esmeralda.com');
      carrito.agregar(arrachera, 2);
      await carrito.esperarGuardado();

      await carrito.cargar(usuario: 'luis@esmeralda.com');
      expect(carrito.estaVacio, isTrue);
      carrito.agregar(nuggets, 1);
      await carrito.esperarGuardado();

      await carrito.cargar(usuario: 'ana@esmeralda.com');
      expect(carrito.items.length, 1);
      expect(carrito.items.first.producto.id, arrachera.id);
      expect(carrito.cantidadDe(arrachera.id), 2);
    });

    test('Migración de esquema v1 -> v2 y recuperación ante JSON corrupto', () async {
      final migradoV0 = LocalStorageService.migrarEsquema(null, 0, 2);
      expect(migradoV0['schema_version'], 2);
      expect(migradoV0['usuarios'], isA<Map>());

      final v1 = <String, dynamic>{
        'schema_version': 1,
        'carrito': [
          {'producto': arrachera.toJson(), 'cantidad': 2},
        ],
        'pedidos': <dynamic>[],
      };
      final migradoV1 = LocalStorageService.migrarEsquema(v1, 1, 2);
      expect(migradoV1['schema_version'], 2);
      final usuarios = migradoV1['usuarios'] as Map<String, dynamic>;
      final invitado =
          usuarios[LocalStorageService.usuarioInvitado] as Map<String, dynamic>;
      expect((invitado['carrito'] as List).length, 1);

      // JSON corrupto no debe crashear ni borrar token_sesion.
      SharedPreferences.setMockInitialValues({
        'token_sesion': 'token_valido',
        LocalStorageService.claveBaseDatos: '{corrupto_json',
        LocalStorageService.claveVersion: 2,
      });
      final s = LocalStorageService();
      final items = await s.leerCarrito('cliente@esmeralda.com');
      expect(items, isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('token_sesion'), 'token_valido');
    });
  });

  testWidgets('CarritoScreen elimina producto y muestra estado vacío inmediato', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStorageService();
    final repo = CarritoRepository(storage: storage);
    final carrito = CarritoService.instancia;
    carrito.configurarRepositorio(repo, usuario: 'ui@esmeralda.com');

    carrito.agregar(nuggets, 1);
    await tester.runAsync(() => carrito.esperarGuardado());

    await tester.pumpWidget(
      const MaterialApp(home: CarritoScreen()),
    );
    expect(find.text('Nuggets Congeladas'), findsOneWidget);
    expect(find.text('1 artículo'), findsOneWidget);

    await tester.tap(find.byTooltip('Eliminar Nuggets Congeladas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => carrito.esperarGuardado());

    expect(find.text('Tu carrito está vacío'), findsOneWidget);
    expect(carrito.estaVacio, isTrue);

    final enDisco = await tester.runAsync(
      () => repo.obtenerItems(usuario: 'ui@esmeralda.com'),
    );
    expect(enDisco, isEmpty);

    carrito.configurarRepositorio(CarritoRepository());
    carrito.limpiarSoloMemoria();
  });
}
