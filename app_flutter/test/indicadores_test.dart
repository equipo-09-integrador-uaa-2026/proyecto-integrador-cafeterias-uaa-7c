import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/modelos/establecimiento.dart';
import 'package:app_flutter/pantallas/pantalla_indicadores.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/error_datos.dart';
import 'package:app_flutter/repositorios/indicadores_repositorio_api.dart';

const Map<String, dynamic> respuestaApi = {
  'id_establecimiento': 'e1',
  'periodo': {
    'desde': '2026-11-27',
    'hasta': '2026-12-03',
    'zona_horaria': 'America/Mexico_City',
  },
  'pedidos_por_dia': [
    {'fecha': '2026-11-27', 'cantidad': 1},
    {'fecha': '2026-11-28', 'cantidad': 0},
    {'fecha': '2026-11-29', 'cantidad': 2},
    {'fecha': '2026-11-30', 'cantidad': 0},
    {'fecha': '2026-12-01', 'cantidad': 3},
    {'fecha': '2026-12-02', 'cantidad': 0},
    {'fecha': '2026-12-03', 'cantidad': 1},
  ],
  'productos_mas_vendidos': [
    {'id_producto': 'p1', 'nombre': 'Molletes', 'unidades_vendidas': 4},
  ],
};

Future<Sesion> sesionDe(String correo) async {
  final sesion = Sesion(AutenticacionRepositorioPrueba());
  await sesion.iniciar(correo, AutenticacionRepositorioPrueba.contrasenaPrueba);
  return sesion;
}

Future<void> tocar(WidgetTester tester, Finder elemento) async {
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

Widget pantallaDe(Sesion sesion, String idEstablecimiento) {
  return ProveedorSesion(
    sesion: sesion,
    child: MaterialApp(
      home: PantallaIndicadores(
        establecimiento: Establecimiento(
          idEstablecimiento: idEstablecimiento,
          idCafeteria: '100',
          idCampus: 1,
          nombre: 'Café y postres',
        ),
      ),
    ),
  );
}

void main() {
  group('IndicadoresRepositorioApi', () {
    test('Consulta la ruta del establecimiento con el token', () async {
      late http.Request recibida;
      final repositorio = IndicadoresRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: MockClient((peticion) async {
          recibida = peticion;
          return http.Response(
            jsonEncode(respuestaApi),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final datos = await repositorio.obtenerIndicadores(
        token: 'token-x',
        idEstablecimiento: 'e1',
      );

      expect(recibida.method, 'GET');
      expect(
        recibida.url.path,
        '/api/v1/admin/establecimientos/e1/indicadores',
      );
      expect(recibida.headers['Authorization'], 'Bearer token-x');
      expect(datos.pedidosPorDia, hasLength(7));
      expect(datos.totalPedidos, 7);
      expect(datos.desde, DateTime(2026, 11, 27));
      expect(datos.productosMasVendidos.single.nombre, 'Molletes');
      expect(datos.productosMasVendidos.single.unidades, 4);
    });

    test('Sin permiso muestra un mensaje claro', () async {
      final repositorio = IndicadoresRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: MockClient((_) async => http.Response('{}', 403)),
      );

      expect(
        repositorio.obtenerIndicadores(token: 't', idEstablecimiento: 'e1'),
        throwsA(
          isA<ErrorDatos>().having(
            (e) => e.mensaje,
            'mensaje',
            'No tienes permiso para ver los indicadores de este '
                'establecimiento.',
          ),
        ),
      );
    });

    test('Sin conexión muestra un mensaje claro', () async {
      final repositorio = IndicadoresRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: MockClient((_) async => throw http.ClientException('x')),
      );

      expect(
        repositorio.obtenerIndicadores(token: 't', idEstablecimiento: 'e1'),
        throwsA(
          isA<ErrorDatos>().having(
            (e) => e.mensaje,
            'mensaje',
            contains('No hay conexión'),
          ),
        ),
      );
    });
  });

  group('Pantalla de indicadores', () {
    testWidgets('El gestor llega desde el panel y ve las gráficas', (
      tester,
    ) async {
      final sesion = await sesionDe('gestor@example.invalid');
      await tester.pumpWidget(
        ProveedorSesion(
          sesion: sesion,
          child: MaterialApp(
            home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tocar(tester, find.byTooltip('Panel del responsable'));
      await tocar(tester, find.text('Indicadores'));

      expect(find.text('Pedidos por día'), findsOneWidget);
      expect(find.textContaining('12 pedidos en total'), findsOneWidget);
      expect(find.text('Productos más vendidos'), findsOneWidget);
      expect(find.text('Molletes'), findsOneWidget);
      expect(find.text('Enchiladas verdes'), findsOneWidget);
    });

    testWidgets('Sin ventas muestra mensajes en lugar de gráficas', (
      tester,
    ) async {
      final sesion = await sesionDe('gestor@example.invalid');
      await tester.pumpWidget(pantallaDe(sesion, '11'));
      await tester.pumpAndSettle();

      expect(
        find.text('No hubo pedidos en los últimos 7 días.'),
        findsOneWidget,
      );
      expect(
        find.text('Aún no hay pedidos entregados en este periodo.'),
        findsOneWidget,
      );
    });

    testWidgets('Sin sesión pide volver a iniciar sesión', (tester) async {
      final sesion = Sesion(AutenticacionRepositorioPrueba());
      await tester.pumpWidget(pantallaDe(sesion, '10'));
      await tester.pumpAndSettle();

      expect(
        find.text('Tu sesión expiró. Vuelve a iniciar sesión.'),
        findsOneWidget,
      );
    });
  });
}
