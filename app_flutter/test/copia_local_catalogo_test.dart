import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:app_flutter/datos_locales/cache_catalogo.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_api.dart';
import 'package:app_flutter/repositorios/error_datos.dart';
import 'package:app_flutter/widgets/aviso_sin_conexion.dart';

// API simulada que se puede "desconectar" durante la prueba.
class ApiSimulada {
  bool conectada = true;
  String nombreCampus = 'Campus Central';

  late final MockClient cliente = MockClient((peticion) async {
    if (!conectada) {
      throw http.ClientException('Sin red');
    }
    return http.Response(
      jsonEncode([
        {'id_campus': 1, 'nombre': nombreCampus},
      ]),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

void main() {
  late ApiSimulada api;
  late CacheCatalogoMemoria cache;
  late CatalogoRepositorioApi repositorio;

  setUp(() {
    api = ApiSimulada();
    cache = CacheCatalogoMemoria();
    repositorio = CatalogoRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: api.cliente,
      cache: cache,
    );
  });

  group('Copia local del catálogo', () {
    test('Con conexión usa la API y guarda una copia', () async {
      final campus = await repositorio.obtenerCampus();

      expect(campus.single.nombre, 'Campus Central');
      expect(cache.cantidad, 1);
      expect(cache.copiaLocalDesde.value, isNull);
    });

    test('Sin conexión muestra la copia guardada y avisa', () async {
      await repositorio.obtenerCampus();
      api.conectada = false;

      final campus = await repositorio.obtenerCampus();

      expect(campus.single.nombre, 'Campus Central');
      expect(cache.copiaLocalDesde.value, isNotNull);
    });

    test('Sin conexión y sin copia muestra el error de siempre', () async {
      api.conectada = false;

      expect(
        repositorio.obtenerCampus(),
        throwsA(
          isA<ErrorDatos>().having(
            (e) => e.mensaje,
            'mensaje',
            contains('No hay conexión'),
          ),
        ),
      );
    });

    test('Al actualizar reemplaza la copia sin duplicar', () async {
      await repositorio.obtenerCampus();
      api.nombreCampus = 'Campus Central (actualizado)';
      await repositorio.obtenerCampus();

      expect(cache.cantidad, 1);

      api.conectada = false;
      final campus = await repositorio.obtenerCampus();
      expect(campus.single.nombre, 'Campus Central (actualizado)');
    });

    test('Al volver la conexión se quita el aviso', () async {
      await repositorio.obtenerCampus();
      api.conectada = false;
      await repositorio.obtenerCampus();
      expect(cache.copiaLocalDesde.value, isNotNull);

      api.conectada = true;
      await repositorio.obtenerCampus();
      expect(cache.copiaLocalDesde.value, isNull);
    });
  });

  group('AvisoSinConexion', () {
    testWidgets('Se muestra solo cuando hay datos guardados en uso', (
      tester,
    ) async {
      final copiaLocalDesde = ValueNotifier<DateTime?>(null);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              AvisoSinConexion(copiaLocalDesde: copiaLocalDesde, child: child!),
          home: const Scaffold(body: Text('Contenido')),
        ),
      );

      expect(find.text('Contenido'), findsOneWidget);
      expect(find.textContaining('Sin conexión'), findsNothing);

      copiaLocalDesde.value = DateTime(2026, 12, 3, 9, 5);
      await tester.pump();
      expect(
        find.text(
          'Sin conexión: mostrando datos guardados el 03/12/2026 09:05.',
        ),
        findsOneWidget,
      );

      copiaLocalDesde.value = null;
      await tester.pump();
      expect(find.textContaining('Sin conexión'), findsNothing);
    });
  });
}
