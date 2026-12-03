import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/modelos/usuario_administrable.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/error_datos.dart';
import 'package:app_flutter/repositorios/responsables_repositorio.dart';
import 'package:app_flutter/repositorios/responsables_repositorio_api.dart';

const String urlBase = 'http://api.prueba';

const UsuarioAdministrable gestor = UsuarioAdministrable(
  idUsuario: 'usuario-gestor',
  nombre: 'Gestor de prueba',
  correo: 'gestor@example.invalid',
);

const UsuarioAdministrable cliente = UsuarioAdministrable(
  idUsuario: 'usuario-cliente',
  nombre: 'Cliente de prueba',
  correo: 'cliente@example.invalid',
);

http.Response respuestaJson(Object datos, int codigo) => http.Response(
  jsonEncode(datos),
  codigo,
  headers: {'content-type': 'application/json'},
);

Matcher errorConMensaje(String texto) =>
    throwsA(isA<ErrorDatos>().having((e) => e.mensaje, 'mensaje', texto));

// Repositorio falso: cada prueba crea uno nuevo, así no se mezclan los datos.
class ResponsablesFalsos implements ResponsablesRepositorio {
  final Map<String, List<UsuarioAdministrable>> asignados = {
    '10': [gestor],
  };

  @override
  Future<UsuarioAdministrable> buscarUsuario({
    required String token,
    required String correo,
  }) async {
    for (final usuario in [gestor, cliente]) {
      if (usuario.correo == correo) return usuario;
    }
    throw const ErrorDatos('No hay ningún usuario registrado con ese correo.');
  }

  @override
  Future<List<UsuarioAdministrable>> listarResponsables({
    required String token,
    required String idEstablecimiento,
  }) async => List.of(asignados[idEstablecimiento] ?? []);

  @override
  Future<void> asignarResponsable({
    required String token,
    required String idEstablecimiento,
    required String idUsuario,
  }) async {
    final usuario = [gestor, cliente].firstWhere(
      (u) => u.idUsuario == idUsuario,
    );
    asignados.putIfAbsent(idEstablecimiento, () => []).add(usuario);
  }

  @override
  Future<void> revocarResponsable({
    required String token,
    required String idEstablecimiento,
    required String idUsuario,
  }) async {
    asignados[idEstablecimiento]?.removeWhere((u) => u.idUsuario == idUsuario);
  }
}

Future<Sesion> sesionDe(String correo) async {
  final sesion = Sesion(AutenticacionRepositorioPrueba());
  await sesion.iniciar(correo, AutenticacionRepositorioPrueba.contrasenaPrueba);
  return sesion;
}

Widget crearApp(Sesion sesion, ResponsablesRepositorio responsables) {
  return ProveedorSesion(
    sesion: sesion,
    child: MaterialApp(
      home: PantallaInicio(
        repositorio: CatalogoRepositorioPrueba(),
        responsables: responsables,
      ),
    ),
  );
}

Future<void> tocar(WidgetTester tester, Finder elemento) async {
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

void main() {
  group('ResponsablesRepositorioApi', () {
    test('Busca un usuario por correo con el token', () async {
      late http.Request recibida;
      final repositorio = ResponsablesRepositorioApi(
        urlBase: urlBase,
        cliente: MockClient((peticion) async {
          recibida = peticion;
          return respuestaJson({
            'id_usuario': 'abc',
            'nombre': 'Cliente de prueba',
            'correo': 'cliente@example.invalid',
          }, 200);
        }),
      );

      final usuario = await repositorio.buscarUsuario(
        token: 'token-x',
        correo: ' cliente@example.invalid ',
      );

      expect(recibida.method, 'GET');
      expect(recibida.url.path, '/api/v1/admin/usuarios');
      expect(recibida.url.queryParameters['correo'], 'cliente@example.invalid');
      expect(recibida.headers['Authorization'], 'Bearer token-x');
      expect(usuario.idUsuario, 'abc');
      expect(usuario.nombre, 'Cliente de prueba');
    });

    test('Si el correo no existe muestra un mensaje claro', () async {
      final repositorio = ResponsablesRepositorioApi(
        urlBase: urlBase,
        cliente: MockClient(
          (_) async => respuestaJson({'detail': 'No encontrado'}, 404),
        ),
      );

      expect(
        repositorio.buscarUsuario(token: 't', correo: 'nadie@example.invalid'),
        errorConMensaje('No hay ningún usuario registrado con ese correo.'),
      );
    });

    test('Lista los responsables de un establecimiento', () async {
      late http.Request recibida;
      final repositorio = ResponsablesRepositorioApi(
        urlBase: urlBase,
        cliente: MockClient((peticion) async {
          recibida = peticion;
          return respuestaJson([
            {
              'id_usuario': 'u1',
              'nombre': 'Gestor de prueba',
              'correo': 'gestor@example.invalid',
              'id_establecimiento': 'e1',
            },
          ], 200);
        }),
      );

      final lista = await repositorio.listarResponsables(
        token: 't',
        idEstablecimiento: 'e1',
      );

      expect(
        recibida.url.path,
        '/api/v1/admin/establecimientos/e1/administradores',
      );
      expect(lista, hasLength(1));
      expect(lista.first.correo, 'gestor@example.invalid');
    });

    test('Asigna enviando el id del usuario', () async {
      late http.Request recibida;
      final repositorio = ResponsablesRepositorioApi(
        urlBase: urlBase,
        cliente: MockClient((peticion) async {
          recibida = peticion;
          return respuestaJson({}, 201);
        }),
      );

      await repositorio.asignarResponsable(
        token: 't',
        idEstablecimiento: 'e1',
        idUsuario: 'u2',
      );

      expect(recibida.method, 'POST');
      expect(
        recibida.url.path,
        '/api/v1/admin/establecimientos/e1/administradores',
      );
      expect(jsonDecode(recibida.body), {'id_usuario': 'u2'});
    });

    test('Al pasar el límite de 3 muestra un mensaje claro', () async {
      final repositorio = ResponsablesRepositorioApi(
        urlBase: urlBase,
        cliente: MockClient((_) async => respuestaJson({}, 409)),
      );

      expect(
        repositorio.asignarResponsable(
          token: 't',
          idEstablecimiento: 'e1',
          idUsuario: 'u4',
        ),
        errorConMensaje(
          'Ese usuario ya es responsable de este establecimiento, '
          'o el establecimiento ya tiene 3 responsables.',
        ),
      );
    });

    test('Quita con DELETE en la ruta del usuario', () async {
      late http.Request recibida;
      final repositorio = ResponsablesRepositorioApi(
        urlBase: urlBase,
        cliente: MockClient((peticion) async {
          recibida = peticion;
          return http.Response('', 204);
        }),
      );

      await repositorio.revocarResponsable(
        token: 't',
        idEstablecimiento: 'e1',
        idUsuario: 'u2',
      );

      expect(recibida.method, 'DELETE');
      expect(
        recibida.url.path,
        '/api/v1/admin/establecimientos/e1/administradores/u2',
      );
    });

    test('Sin el rol ADMIN_GENERAL muestra un mensaje claro', () async {
      final repositorio = ResponsablesRepositorioApi(
        urlBase: urlBase,
        cliente: MockClient((_) async => respuestaJson({}, 403)),
      );

      expect(
        repositorio.listarResponsables(token: 't', idEstablecimiento: 'e1'),
        errorConMensaje('Solo el administrador general puede hacer esto.'),
      );
    });
  });

  group('Pantallas de administración general', () {
    testWidgets('El administrador general ve el acceso', (tester) async {
      final sesion = await sesionDe('admin@example.invalid');
      await tester.pumpWidget(crearApp(sesion, ResponsablesFalsos()));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Administración general'), findsOneWidget);
    });

    testWidgets('Un cliente y un gestor no ven el acceso', (tester) async {
      for (final correo in [
        'cliente@example.invalid',
        'gestor@example.invalid',
      ]) {
        final sesion = await sesionDe(correo);
        await tester.pumpWidget(crearApp(sesion, ResponsablesFalsos()));
        await tester.pumpAndSettle();

        expect(find.byTooltip('Administración general'), findsNothing);
      }
    });

    testWidgets('Asigna y quita un responsable', (tester) async {
      final sesion = await sesionDe('admin@example.invalid');
      final responsables = ResponsablesFalsos();
      await tester.pumpWidget(crearApp(sesion, responsables));
      await tester.pumpAndSettle();

      await tocar(tester, find.byTooltip('Administración general'));
      await tocar(tester, find.text('Antojitos'));

      expect(find.text('Gestor de prueba'), findsOneWidget);
      expect(find.text('1 de 3 responsables'), findsOneWidget);

      // Asignar
      await tocar(tester, find.text('Asignar responsable'));
      await tester.enterText(
        find.byType(TextFormField),
        'cliente@example.invalid',
      );
      await tocar(tester, find.widgetWithText(FilledButton, 'Asignar'));

      expect(find.text('Cliente de prueba'), findsOneWidget);
      expect(find.text('2 de 3 responsables'), findsOneWidget);

      // Quitar con confirmación
      await tocar(tester, find.byTooltip('Quitar a Cliente de prueba'));
      expect(find.text('Quitar responsable'), findsOneWidget);
      await tocar(tester, find.widgetWithText(FilledButton, 'Quitar'));

      expect(find.text('Cliente de prueba'), findsNothing);
      expect(find.text('1 de 3 responsables'), findsOneWidget);
    });

    testWidgets('Un correo no registrado muestra el error', (tester) async {
      final sesion = await sesionDe('admin@example.invalid');
      await tester.pumpWidget(crearApp(sesion, ResponsablesFalsos()));
      await tester.pumpAndSettle();

      await tocar(tester, find.byTooltip('Administración general'));
      await tocar(tester, find.text('Antojitos'));
      await tocar(tester, find.text('Asignar responsable'));
      await tester.enterText(
        find.byType(TextFormField),
        'nadie@example.invalid',
      );
      await tocar(tester, find.widgetWithText(FilledButton, 'Asignar'));

      expect(
        find.text('No hay ningún usuario registrado con ese correo.'),
        findsOneWidget,
      );
      expect(find.text('1 de 3 responsables'), findsOneWidget);
    });
  });
}