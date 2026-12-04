import 'dart:convert';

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

Future<void> tocar(WidgetTester tester, Finder elemento) async {
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

void main() {
  group('Registro en la API', () {
    test('Envía los datos a la ruta de registro', () async {
      late http.Request recibida;
      final repositorio = AutenticacionRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: MockClient((peticion) async {
          recibida = peticion;
          return http.Response('{}', 201);
        }),
      );

      await repositorio.registrar(
        nombre: 'Ana López',
        correo: 'ana@example.invalid',
        contrasena: 'una-contrasena-larga',
      );

      expect(recibida.method, 'POST');
      expect(recibida.url.path, '/api/v1/auth/registro');
      expect(jsonDecode(recibida.body), {
        'nombre': 'Ana López',
        'correo': 'ana@example.invalid',
        'contrasena': 'una-contrasena-larga',
      });
    });

    test('Un correo ya registrado muestra un mensaje claro', () async {
      final repositorio = AutenticacionRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: MockClient((_) async => http.Response('{}', 409)),
      );

      expect(
        repositorio.registrar(
          nombre: 'Ana',
          correo: 'ana@example.invalid',
          contrasena: 'una-contrasena-larga',
        ),
        throwsA(
          isA<ErrorDatos>().having(
            (e) => e.mensaje,
            'mensaje',
            contains('ya está registrado'),
          ),
        ),
      );
    });

    test('Datos inválidos muestran un mensaje claro', () async {
      final repositorio = AutenticacionRepositorioApi(
        urlBase: 'http://api.prueba',
        cliente: MockClient((_) async => http.Response('{}', 422)),
      );

      expect(
        repositorio.registrar(
          nombre: 'Ana',
          correo: 'ana@example.invalid',
          contrasena: 'corta',
        ),
        throwsA(
          isA<ErrorDatos>().having(
            (e) => e.mensaje,
            'mensaje',
            contains('12 caracteres'),
          ),
        ),
      );
    });
  });

  test('En modo de prueba la cuenta registrada puede iniciar sesión', () async {
    final sesion = Sesion(AutenticacionRepositorioPrueba());
    await sesion.registrar(
      nombre: 'Otra Persona',
      correo: 'otra@example.invalid',
      contrasena: 'contrasena-larga-1',
    );

    expect(sesion.iniciada, isTrue);
    expect(sesion.usuario, 'otra');
    expect(sesion.perfil?.roles, ['USUARIO_GENERAL']);

    sesion.cerrar();
    expect(
      sesion.registrar(
        nombre: 'Repetida',
        correo: 'otra@example.invalid',
        contrasena: 'contrasena-larga-2',
      ),
      throwsA(isA<ErrorDatos>()),
    );
  });

  testWidgets('Se crea una cuenta desde la app y queda con sesión', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProveedorSesion(
        sesion: Sesion(AutenticacionRepositorioPrueba()),
        child: MaterialApp(
          home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tocar(tester, find.byTooltip('Iniciar sesión'));
    await tocar(tester, find.text('¿No tienes cuenta? Crear cuenta'));

    // Sin datos: se muestran las validaciones.
    await tocar(tester, find.widgetWithText(FilledButton, 'Crear cuenta'));
    expect(find.text('El nombre es obligatorio.'), findsOneWidget);
    expect(find.text('El correo es obligatorio.'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Nueva Cuenta');
    await tester.enterText(campos.at(1), 'nueva.cuenta@example.invalid');
    await tester.enterText(campos.at(2), 'corta');
    await tester.enterText(campos.at(3), 'distinta');
    await tocar(tester, find.widgetWithText(FilledButton, 'Crear cuenta'));
    expect(
      find.text('La contraseña debe tener al menos 12 caracteres.'),
      findsOneWidget,
    );
    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);

    await tester.enterText(campos.at(2), 'contrasena-nueva-1');
    await tester.enterText(campos.at(3), 'contrasena-nueva-1');
    await tocar(tester, find.widgetWithText(FilledButton, 'Crear cuenta'));

    expect(
      find.text('Cuenta creada. Sesión iniciada como nueva.cuenta.'),
      findsOneWidget,
    );
    expect(
      find.text('Sesión iniciada como nueva.cuenta · Usuario'),
      findsOneWidget,
    );
  });
}
