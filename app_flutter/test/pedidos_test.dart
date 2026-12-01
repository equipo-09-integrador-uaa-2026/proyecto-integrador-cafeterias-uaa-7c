import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/carrito.dart';
import 'package:app_flutter/estado/proveedor_carrito.dart';
import 'package:app_flutter/estado/proveedor_pedidos.dart';
import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/modelos/pedido.dart';
import 'package:app_flutter/modelos/producto.dart';
import 'package:app_flutter/pantallas/pantalla_carrito.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/error_datos.dart';
import 'package:app_flutter/repositorios/pedidos_repositorio.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/pantallas/pantalla_mis_pedidos.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';

const molletes = Producto(
  idProducto: 'p1',
  idEstablecimiento: '10',
  idCampus: 1,
  nombre: 'Molletes',
  precioCentavos: 3550,
  disponible: true,
);

// Guarda lo que recibe y responde como la API.
class PedidosQueRegistra implements PedidosRepositorio {
  String? idEstablecimientoEnviado;
  List<String> comentariosEnviados = [];
  List<int> cantidadesEnviadas = [];

  @override
  Future<PedidoCreado> registrarPedido({
    required String token,
    required String idEstablecimiento,
    required List<ArticuloCarrito> articulos,
  }) async {
    idEstablecimientoEnviado = idEstablecimiento;
    comentariosEnviados = [for (final a in articulos) a.comentario];
    cantidadesEnviadas = [for (final a in articulos) a.cantidad];
    return const PedidoCreado(
      idPedido: 'pedido-1',
      estado: 'PENDIENTE',
      totalCentavos: 7100,
    );
  }

  @override
  Future<List<ResumenPedido>> obtenerMisPedidos(String token) async => [];
}

// Simula que la API rechaza el pedido porque un producto ya no está disponible.
class PedidosRechazados extends PedidosQueRegistra {
  @override
  Future<PedidoCreado> registrarPedido({
    required String token,
    required String idEstablecimiento,
    required List<ArticuloCarrito> articulos,
  }) async {
    throw const ErrorDatos(
      'Uno o más productos ya no están disponibles. Revisa tu carrito.',
    );
  }
}

// Responde con un pedido en el historial.
class PedidosConHistorial extends PedidosQueRegistra {
  @override
  Future<List<ResumenPedido>> obtenerMisPedidos(String token) async => [
    ResumenPedido(
      idPedido: 'pedido-1',
      idEstablecimiento: '10',
      fechaHora: DateTime(2026, 11, 30, 13, 5),
      estado: 'LISTO_PARA_RECOGER',
      totalCentavos: 7100,
      metodoPago: 'EFECTIVO',
    ),
  ];
}

Future<void> abrirMisPedidos(
  WidgetTester tester,
  PedidosRepositorio pedidos,
) async {
  await tester.pumpWidget(
    ProveedorSesion(
      sesion: await sesionCliente(),
      child: ProveedorPedidos(
        repositorio: pedidos,
        child: const MaterialApp(home: PantallaMisPedidos()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<Sesion> sesionCliente() async {
  final sesion = Sesion(AutenticacionRepositorioPrueba());
  await sesion.iniciar(
    'cliente@example.invalid',
    AutenticacionRepositorioPrueba.contrasenaPrueba,
  );
  return sesion;
}

Carrito carritoConMolletes() {
  final carrito = Carrito();
  carrito.agregar(molletes, 2);
  carrito.cambiarComentario(molletes, 'Sin frijoles');
  return carrito;
}

Future<void> abrirCarrito(
  WidgetTester tester, {
  required Sesion sesion,
  required Carrito carrito,
  required PedidosRepositorio pedidos,
}) async {
  await tester.pumpWidget(
    ProveedorSesion(
      sesion: sesion,
      child: ProveedorCarrito(
        carrito: carrito,
        child: ProveedorPedidos(
          repositorio: pedidos,
          child: const MaterialApp(home: PantallaCarrito()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tocarHacerPedido(WidgetTester tester) async {
  final boton = find.text('Hacer pedido');
  await tester.ensureVisible(boton);
  await tester.pumpAndSettle();
  await tester.tap(boton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Sin sesión pide iniciar sesión y no envía el pedido', (
    tester,
  ) async {
    final pedidos = PedidosQueRegistra();
    final carrito = carritoConMolletes();
    await abrirCarrito(
      tester,
      sesion: Sesion(AutenticacionRepositorioPrueba()),
      carrito: carrito,
      pedidos: pedidos,
    );

    await tocarHacerPedido(tester);

    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(pedidos.idEstablecimientoEnviado, isNull);
    expect(carrito.estaVacio, isFalse);
  });

  testWidgets('Con sesión envía el pedido, muestra la confirmación y vacía '
      'el carrito', (tester) async {
    final pedidos = PedidosQueRegistra();
    final carrito = carritoConMolletes();
    await abrirCarrito(
      tester,
      sesion: await sesionCliente(),
      carrito: carrito,
      pedidos: pedidos,
    );

    await tocarHacerPedido(tester);

    expect(pedidos.idEstablecimientoEnviado, '10');
    expect(pedidos.cantidadesEnviadas, [2]);
    expect(pedidos.comentariosEnviados, ['Sin frijoles']);
    expect(find.text('Pedido registrado'), findsOneWidget);
    expect(find.textContaining('Pendiente'), findsOneWidget);
    expect(find.textContaining('\$71.00'), findsOneWidget);
    expect(carrito.estaVacio, isTrue);
  });

  testWidgets('Si la API rechaza el pedido, muestra el error y conserva '
      'el carrito', (tester) async {
    final carrito = carritoConMolletes();
    await abrirCarrito(
      tester,
      sesion: await sesionCliente(),
      carrito: carrito,
      pedidos: PedidosRechazados(),
    );

    await tocarHacerPedido(tester);

    expect(
      find.text(
        'Uno o más productos ya no están disponibles. Revisa tu carrito.',
      ),
      findsOneWidget,
    );
    expect(carrito.estaVacio, isFalse);
  });

  test('Convierte los estados de la API en texto legible', () {
    expect(convertirEstado('LISTO_PARA_RECOGER'), 'Listo para recoger');
    expect(convertirEstado('PENDIENTE'), 'Pendiente');
  });

    testWidgets('Mis pedidos muestra fecha, estado y total', (tester) async {
    await abrirMisPedidos(tester, PedidosConHistorial());

    expect(find.text('Pedido del 30/11/2026 13:05'), findsOneWidget);
    expect(find.text('Estado: Listo para recoger'), findsOneWidget);
    expect(find.text('\$71.00'), findsOneWidget);
  });

  testWidgets('Mis pedidos avisa si aún no hay pedidos', (tester) async {
    await abrirMisPedidos(tester, PedidosQueRegistra());

    expect(find.text('Aún no has hecho pedidos.'), findsOneWidget);
  });

  testWidgets('Con sesión se ve el acceso a Mis pedidos', (tester) async {
    await tester.pumpWidget(
      ProveedorSesion(
        sesion: await sesionCliente(),
        child: MaterialApp(
          home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Mis pedidos'), findsOneWidget);
  });
}
