import 'dart:convert';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/modelos/analisis_catalogo.dart';
import 'package:app_flutter/pantallas/pantalla_administracion_general.dart';
import 'package:app_flutter/repositorios/analisis_catalogo_repositorio.dart';
import 'package:app_flutter/repositorios/analisis_catalogo_repositorio_api.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/error_datos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// PNG de 1x1 pixel generado para pruebas, no contiene informacion real.
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4//8/'
    'AAX+Av4N70a4AAAAAElFTkSuQmCC';

Map<String, dynamic> get _respuesta => {
  'total_campus': 3,
  'total_establecimientos_activos': 2,
  'total_productos_menu': 11,
  'graficas': {
    'establecimientos_por_campus': _png,
    'disponibilidad_menu_por_campus': _png,
    'precio_promedio_por_campus': _png,
  },
};

class _RepositorioSimulado implements AnalisisCatalogoRepositorio {
  @override
  Future<AnalisisCatalogo> obtenerAnalisis({required String token}) async =>
      AnalisisCatalogo.desdeJson(_respuesta);
}

void main() {
  test('Solicita tres PNG privados con Bearer y decodifica base64', () async {
    late http.Request recibida;
    final repositorio = AnalisisCatalogoRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: MockClient((peticion) async {
        recibida = peticion;
        return http.Response(jsonEncode(_respuesta), 200);
      }),
    );
    final datos = await repositorio.obtenerAnalisis(token: 'token-prueba');
    expect(recibida.method, 'GET');
    expect(recibida.url.path, '/api/v1/admin/analisis-catalogo');
    expect(recibida.headers['Authorization'], 'Bearer token-prueba');
    expect(datos.totalCampus, 3);
    expect(datos.graficas, hasLength(3));
    expect(datos.graficas['precio_promedio_por_campus'], isNotEmpty);
  });

  test('Sin permiso no expone el analisis', () async {
    final repositorio = AnalisisCatalogoRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: MockClient((_) async => http.Response('{}', 403)),
    );
    expect(
      repositorio.obtenerAnalisis(token: 't'),
      throwsA(
        isA<ErrorDatos>().having(
          (e) => e.mensaje,
          'mensaje',
          contains('administrador general'),
        ),
      ),
    );
  });

  testWidgets('El administrador general ve el acceso y tres imagenes', (
    tester,
  ) async {
    final sesion = Sesion(AutenticacionRepositorioPrueba());
    await sesion.iniciar(
      'admin@example.invalid',
      AutenticacionRepositorioPrueba.contrasenaPrueba,
    );
    await tester.pumpWidget(
      ProveedorSesion(
        sesion: sesion,
        child: MaterialApp(
          home: PantallaAdministracionGeneral(
            repositorio: CatalogoRepositorioPrueba(),
            analisisCatalogo: _RepositorioSimulado(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Análisis del catálogo'));
    await tester.pumpAndSettle();
    expect(find.text('Establecimientos activos por campus'), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Precio promedio por campus'),
      350,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Precio promedio por campus'), findsOneWidget);
  });
}
