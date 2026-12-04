import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_api.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/error_datos.dart';

Future<void> abrirLogin(WidgetTester tester) async {
  final sesion = Sesion(AutenticacionRepositorioPrueba());
  await tester.pumpWidget(
    ProveedorSesion(
      sesion: sesion,
      child: MaterialApp(
        home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Iniciar sesión'));
  await tester.pumpAndSettle();
}

Future<void> escribirYEntrar(
  WidgetTester tester,
  String correo,
  String contrasena,
) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Correo'), correo);
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Contraseña'),
    contrasena,
  );
  await tester.tap(find.text('Iniciar sesión'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Muestra errores si faltan el correo y la contraseña', (
    tester,
  ) async {
    await abrirLogin(tester);

    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('El correo es obligatorio.'), findsOneWidget);
    expect(find.text('La contraseña es obligatoria.'), findsOneWidget);
  });

  testWidgets('Con contraseña incorrecta muestra un mensaje claro', (
    tester,
  ) async {
    await abrirLogin(tester);

    await escribirYEntrar(tester, 'gestor@example.invalid', 'incorrecta');

    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets('Con datos correctos regresa al inicio con la sesión iniciada', (
    tester,
  ) async {
    await abrirLogin(tester);

    await escribirYEntrar(
      tester,
      'gestor@example.invalid',
      AutenticacionRepositorioPrueba.contrasenaPrueba,
    );

    expect(
      find.text('Sesión iniciada como gestor · Responsable'),
      findsOneWidget,
    );
    expect(find.text('Panel del responsable'), findsOneWidget);
  });

  test('La API devuelve el token con credenciales correctas', () async {
    final cliente = MockClient((peticion) async {
      expect(peticion.url.path, '/api/v1/auth/login');
      return http.Response(
        '{"access_token":"abc","token_type":"bearer","expires_in":1800}',
        200,
      );
    });
    final repositorio = AutenticacionRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: cliente,
    );

    expect(await repositorio.iniciarSesion('a@example.invalid', 'x'), 'abc');
  });

  test('La API con 401 se convierte en un mensaje claro', () async {
    final cliente = MockClient((_) async => http.Response('{}', 401));
    final repositorio = AutenticacionRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: cliente,
    );

    expect(
      repositorio.iniciarSesion('a@example.invalid', 'x'),
      throwsA(
        isA<ErrorDatos>().having(
          (error) => error.mensaje,
          'mensaje',
          'Correo o contraseña incorrectos.',
        ),
      ),
    );
  });

  test('Si la API no tiene perfil, no se puede administrar', () async {
    final cliente = MockClient((peticion) async {
      if (peticion.url.path == '/api/v1/auth/login') {
        return http.Response('{"access_token":"abc"}', 200);
      }
      return http.Response('{"detail":"Not Found"}', 404);
    });
    final sesion = Sesion(
      AutenticacionRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: cliente,
      ),
    );

    await sesion.iniciar('a@example.invalid', 'x');

    expect(sesion.iniciada, isTrue);
    expect(sesion.puedeAdministrar, isFalse);
  });
}
