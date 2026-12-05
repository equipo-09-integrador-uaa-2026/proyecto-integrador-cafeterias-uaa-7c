import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/error_datos.dart';
import 'package:app_flutter/repositorios/pedidos_establecimiento_repositorio_api.dart';
import 'package:app_flutter/repositorios/pedidos_establecimiento_repositorio_prueba.dart';

Future<void> tocar(WidgetTester tester, Finder elemento) async {
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

Future<void> abrirPedidos(WidgetTester tester) async {
  final sesion = Sesion(AutenticacionRepositorioPrueba());
  await sesion.iniciar(
    'gestor@example.invalid',
    AutenticacionRepositorioPrueba.contrasenaPrueba,
  );
  await tester.pumpWidget(
    ProveedorSesion(
      sesion: sesion,
      child: MaterialApp(
        home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tocar(tester, find.text('Panel del responsable'));
  await tocar(tester, find.text('Pedidos recibidos'));
}

void main() {
  setUp(PedidosEstablecimientoRepositorioPrueba.reiniciar);

  group('PedidosEstablecimientoRepositorioApi', () {
    test('Lista los pedidos del establecimiento con el token', () async {
      late http.Request recibida;
      final repositorio = PedidosEstablecimientoRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: MockClient((peticion) async {
          recibida = peticion;
          return http.Response(
            jsonEncode([
              {
                'id_pedido': 'p1',
                'nombre_cliente': 'Ana Cliente',
                'fecha_hora': '2026-12-03T12:00:00+00:00',
                'estado': 'PENDIENTE',
                'total_centavos': 7100,
                'productos': [
                  {
                    'id_producto': 'x',
                    'nombre': 'Molletes',
                    'cantidad': 2,
                    'comentario': 'Sin cebolla',
                  },
                ],
                'transiciones_permitidas': ['ACEPTADO', 'CANCELADO'],
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final pedidos = await repositorio.obtenerPedidos(
        token: 'token-x',
        idEstablecimiento: 'e1',
      );

      expect(recibida.method, 'GET');
      expect(recibida.url.path, '/api/v1/admin/establecimientos/e1/pedidos');
      expect(recibida.url.queryParameters['limite'], '50');
      expect(recibida.headers['Authorization'], 'Bearer token-x');
      expect(pedidos.single.totalCentavos, 7100);
      expect(pedidos.single.productos.single.nombre, 'Molletes');
      expect(pedidos.single.nombreCliente, 'Ana Cliente');
      expect(pedidos.single.productos.single.comentario, 'Sin cebolla');
      expect(pedidos.single.transiciones, ['ACEPTADO', 'CANCELADO']);
    });

    test('Cambia el estado con PATCH', () async {
      late http.Request recibida;
      final repositorio = PedidosEstablecimientoRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: MockClient((peticion) async {
          recibida = peticion;
          return http.Response('{}', 200);
        }),
      );

      await repositorio.cambiarEstado(
        token: 't',
        idPedido: 'p1',
        estado: 'ACEPTADO',
      );

      expect(recibida.method, 'PATCH');
      expect(recibida.url.path, '/api/v1/admin/pedidos/p1/estado');
      expect(jsonDecode(recibida.body), {'estado': 'ACEPTADO'});
    });

    test('Un cambio ya no permitido muestra un mensaje claro', () async {
      final repositorio = PedidosEstablecimientoRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: MockClient((_) async => http.Response('{}', 409)),
      );

      expect(
        repositorio.cambiarEstado(
          token: 't',
          idPedido: 'p1',
          estado: 'ACEPTADO',
        ),
        throwsA(
          isA<ErrorDatos>().having(
            (e) => e.mensaje,
            'mensaje',
            contains('ya cambió de estado'),
          ),
        ),
      );
    });
  });

  group('Pantalla de pedidos recibidos', () {
    testWidgets('El responsable acepta un pedido', (tester) async {
      await abrirPedidos(tester);

      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('En preparación'), findsOneWidget);
      expect(find.text('Entregado'), findsOneWidget);

      await tocar(tester, find.widgetWithText(FilledButton, 'Aceptar'));

      expect(find.text('Pedido actualizado: Aceptado.'), findsOneWidget);
      expect(find.text('Aceptado'), findsOneWidget);
      expect(find.text('Empezar a preparar'), findsOneWidget);
    });

    testWidgets('Se ven el cliente y las notas de los productos', (
      tester,
    ) async {
      await abrirPedidos(tester);

      expect(find.text('Ana Martínez'), findsOneWidget);
      expect(find.text('Nota: Con la salsa aparte'), findsOneWidget);
    });
    
    testWidgets('Cancelar pide confirmación', (tester) async {
      await abrirPedidos(tester);

      await tocar(
        tester,
        find.widgetWithText(OutlinedButton, 'Cancelar').first,
      );
      expect(find.text('Cancelar pedido'), findsOneWidget);

      await tocar(tester, find.text('Volver'));
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('Cancelado'), findsNothing);
    });
  });
}
