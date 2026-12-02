import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:congelados_esmeralda_movil/models/estado_pedido.dart';
import 'package:congelados_esmeralda_movil/models/pedido.dart';
import 'package:congelados_esmeralda_movil/models/producto.dart';
import 'package:congelados_esmeralda_movil/repositories/carrito_repository.dart';
import 'package:congelados_esmeralda_movil/repositories/pedido_local_repository.dart';
import 'package:congelados_esmeralda_movil/services/local_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const producto = Producto(
    id: 2,
    nombre: 'Arrachera Susazón',
    categoria: 'Carnes',
    precio: 134,
    stock: 20,
  );

  late LocalStorageService storage;
  late CarritoRepository carritoRepo;
  late PedidoLocalRepository pedidoRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = LocalStorageService();
    carritoRepo = CarritoRepository(storage: storage);
    pedidoRepo = PedidoLocalRepository(storage: storage);
  });

  test('registrarCompraAtomica guarda pedido con precio histórico y vacía carrito', () async {
    const usuario = 'comprador@esmeralda.com';
    await storage.guardarCarrito(usuario, [
      {'producto': producto.toJson(), 'cantidad': 2},
    ]);

    final pedido = Pedido(
      id: 501,
      folio: 'CE-501',
      fecha: DateTime(2026, 12, 1, 14, 30),
      estado: EstadoPedido.pendiente,
      direccionEntrega: 'Av. Tulum 100',
      telefono: '9981234567',
      metodoPago: 'tarjeta',
      pagado: true,
      totalRegistrado: 268.0,
      productos: const [
        ProductoPedido(
          productoId: 2,
          nombre: 'Arrachera Susazón',
          cantidad: 2,
          precioUnitario: 134.0,
        ),
      ],
    );

    await pedidoRepo.registrarCompraAtomica(pedido, usuario: usuario);

    // Simular reinicio de app leyendo con nuevas instancias.
    final nuevoStorage = LocalStorageService();
    final nuevoCarritoRepo = CarritoRepository(storage: nuevoStorage);
    final nuevoPedidoRepo = PedidoLocalRepository(storage: nuevoStorage);

    final itemsDespues = await nuevoCarritoRepo.obtenerItems(usuario: usuario);
    final historial = await nuevoPedidoRepo.obtenerPedidos(usuario: usuario);

    expect(itemsDespues, isEmpty);
    expect(historial.length, 1);
    expect(historial.first.folio, 'CE-501');
    expect(historial.first.total, 268.0);
    expect(historial.first.productos.first.precioUnitario, 134.0);
    expect(historial.first.direccionEntrega, 'Av. Tulum 100');
    expect(historial.first.pagado, isTrue);
  });

  test('Historial ordena siempre de más reciente a más antiguo', () async {
    const usuario = 'comprador@esmeralda.com';
    final antiguo = Pedido(
      id: 10,
      folio: 'CE-10',
      fecha: DateTime(2026, 11, 10, 9, 0),
      estado: EstadoPedido.entregado,
      direccionEntrega: 'Calle 1',
      productos: const [
        ProductoPedido(
          productoId: 1,
          nombre: 'Fresas',
          cantidad: 1,
          precioUnitario: 97,
        ),
      ],
    );
    final reciente = Pedido(
      id: 12,
      folio: 'CE-12',
      fecha: DateTime(2026, 12, 2, 10, 0),
      estado: EstadoPedido.pendiente,
      direccionEntrega: 'Calle 2',
      productos: const [
        ProductoPedido(
          productoId: 2,
          nombre: 'Arrachera',
          cantidad: 1,
          precioUnitario: 134,
        ),
      ],
    );
    final intermedio = Pedido(
      id: 11,
      folio: 'CE-11',
      fecha: DateTime(2026, 11, 20, 15, 0),
      estado: EstadoPedido.cancelado,
      direccionEntrega: 'Calle 3',
      productos: const [
        ProductoPedido(
          productoId: 3,
          nombre: 'Nuggets',
          cantidad: 1,
          precioUnitario: 171,
        ),
      ],
    );

    await pedidoRepo.sincronizarPedidos(
      [antiguo, reciente, intermedio],
      usuario: usuario,
    );

    final resultado = await pedidoRepo.obtenerPedidos(usuario: usuario);
    expect(resultado.map((p) => p.id).toList(), [12, 11, 10]);
  });

  test('Round-trip toJson/fromJson conserva total histórico y estado rechazado', () {
    final original = Pedido(
      id: 77,
      folio: 'CE-77',
      fecha: DateTime(2026, 12, 1, 18, 45),
      estado: EstadoPedido.rechazado,
      direccionEntrega: 'Sm 15 Mz 2',
      telefono: '9980001122',
      metodoPago: 'transferencia',
      totalRegistrado: 305.5,
      motivoCancelacion: 'Fuera de zona',
      productos: const [
        ProductoPedido(
          productoId: 2,
          nombre: 'Arrachera Susazón',
          cantidad: 2,
          precioUnitario: 134.0,
        ),
      ],
    );

    final restaurado = Pedido.fromJson(original.toJson());
    expect(restaurado.id, 77);
    expect(restaurado.estado, EstadoPedido.rechazado);
    expect(restaurado.total, 305.5);
    expect(restaurado.motivoCancelacion, 'Fuera de zona');
    expect(restaurado.productos.length, 1);
    expect(restaurado.productos.first.precioUnitario, 134.0);
  });

  test('guardarPedido y eliminarPedido actualizan el almacenamiento local', () async {
    const usuario = 'comprador@esmeralda.com';
    final p = Pedido(
      id: 90,
      folio: 'CE-90',
      fecha: DateTime(2026, 12, 1),
      estado: EstadoPedido.pendiente,
      direccionEntrega: 'Av. Bonampak',
      productos: const [
        ProductoPedido(
          productoId: 1,
          nombre: 'Fresas',
          cantidad: 1,
          precioUnitario: 97,
        ),
      ],
    );

    await pedidoRepo.guardarPedido(p, usuario: usuario);
    final cancelado = Pedido(
      id: 90,
      folio: 'CE-90',
      fecha: p.fecha,
      estado: EstadoPedido.cancelado,
      direccionEntrega: p.direccionEntrega,
      productos: p.productos,
    );
    await pedidoRepo.guardarPedido(cancelado, usuario: usuario);

    var lista = await pedidoRepo.obtenerPedidos(usuario: usuario);
    expect(lista.length, 1);
    expect(lista.first.estado, EstadoPedido.cancelado);

    await pedidoRepo.eliminarPedido(90, usuario: usuario);
    lista = await pedidoRepo.obtenerPedidos(usuario: usuario);
    expect(lista, isEmpty);
    expect(await carritoRepo.obtenerItems(usuario: usuario), isEmpty);
  });
}
