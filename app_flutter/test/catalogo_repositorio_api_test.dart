import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_api.dart';
import 'package:app_flutter/repositorios/error_datos.dart';

void main() {
  test('Lee los campus de la API', () async {
    final cliente = MockClient((peticion) async {
      expect(peticion.url.path, '/api/v1/campus');
      return http.Response('[{"id_campus":1,"nombre":"Central"}]', 200);
    });
    final repositorio = CatalogoRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: cliente,
    );

    final campus = await repositorio.obtenerCampus();

    expect(campus.single.nombre, 'Central');
  });

  test(
    'Envía los filtros de campus y establecimiento al pedir productos',
    () async {
      final cliente = MockClient((peticion) async {
        expect(peticion.url.path, '/api/v1/productos');
        expect(peticion.url.queryParameters, {
          'id_campus': '1',
          'id_establecimiento': '10',
        });
        return http.Response('[]', 200);
      });
      final repositorio = CatalogoRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: cliente,
      );

      final productos = await repositorio.obtenerProductos(
        idCampus: 1,
        idEstablecimiento: '10',
      );

      expect(productos, isEmpty);
    },
  );

  test('Un error del servidor se convierte en un mensaje claro', () async {
    final cliente = MockClient((_) async => http.Response('error', 500));
    final repositorio = CatalogoRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: cliente,
    );

    expect(repositorio.obtenerCampus(), throwsA(isA<ErrorDatos>()));
  });

  test('Sin conexión se convierte en un mensaje claro', () async {
    final cliente = MockClient((_) async {
      throw http.ClientException('Sin conexión');
    });
    final repositorio = CatalogoRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: cliente,
    );

    expect(repositorio.obtenerCampus(), throwsA(isA<ErrorDatos>()));
  });

  testWidgets('Con la API desconectada muestra el error y permite reintentar', (
    tester,
  ) async {
    var intentos = 0;
    final cliente = MockClient((_) async {
      intentos++;
      if (intentos == 1) {
        throw http.ClientException('Sin conexión');
      }
      return http.Response('[{"id_campus":1,"nombre":"Campus Central"}]', 200);
    });
    final repositorio = CatalogoRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: cliente,
    );

    await tester.pumpWidget(
      MaterialApp(home: PantallaInicio(repositorio: repositorio)),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('No hay conexión'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Campus Central'), findsOneWidget);
  });
}
