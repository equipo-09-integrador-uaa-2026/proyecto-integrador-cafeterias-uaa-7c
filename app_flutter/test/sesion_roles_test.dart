import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/rol_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';

Future<Sesion> sesionDe(String correo) async {
  final sesion = Sesion(AutenticacionRepositorioPrueba());
  await sesion.iniciar(correo, AutenticacionRepositorioPrueba.contrasenaPrueba);
  return sesion;
}

Widget crearApp(Sesion sesion) {
  return ProveedorSesion(
    sesion: sesion,
    child: MaterialApp(
      home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
    ),
  );
}

Future<void> tocar(WidgetTester tester, Finder elemento) async {
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

void main() {
  test('La sesión identifica el usuario y el rol de cada cuenta', () async {
    final cliente = await sesionDe('cliente@example.invalid');
    final gestor = await sesionDe('gestor@example.invalid');
    final admin = await sesionDe('admin@example.invalid');

    expect(cliente.usuario, 'cliente');
    expect(cliente.rol, RolSesion.usuario);
    expect(gestor.rol, RolSesion.responsable);
    expect(admin.rol, RolSesion.administrador);

    admin.cerrar();
    expect(admin.correo, isNull);
    expect(admin.rol, isNull);
  });

  testWidgets('Cada rol ve en el inicio solo sus accesos', (tester) async {
    await tester.pumpWidget(crearApp(await sesionDe('admin@example.invalid')));
    await tester.pumpAndSettle();
    expect(
      find.text('Sesión iniciada como admin · Administrador general'),
      findsOneWidget,
    );
    expect(find.text('Administración general'), findsOneWidget);
    expect(find.text('Panel del responsable'), findsNothing);

    await tester.pumpWidget(crearApp(await sesionDe('gestor@example.invalid')));
    await tester.pumpAndSettle();
    expect(find.text('Panel del responsable'), findsOneWidget);
    expect(find.text('Administración general'), findsNothing);

    await tester.pumpWidget(
      crearApp(await sesionDe('cliente@example.invalid')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sesión iniciada como cliente · Usuario'), findsOneWidget);
    expect(find.text('Panel del responsable'), findsNothing);
    expect(find.text('Administración general'), findsNothing);
  });

  testWidgets('Se cierra sesión desde el botón de cuenta', (tester) async {
    await tester.pumpWidget(crearApp(await sesionDe('gestor@example.invalid')));
    await tester.pumpAndSettle();

    await tocar(tester, find.byTooltip('Cuenta'));
    expect(find.text('gestor@example.invalid'), findsOneWidget);
    expect(find.text('Responsable'), findsOneWidget);

    await tocar(tester, find.text('Cerrar sesión'));
    expect(find.text('Sesión cerrada.'), findsOneWidget);
    expect(find.byTooltip('Iniciar sesión'), findsOneWidget);
    expect(find.textContaining('Sesión iniciada como'), findsNothing);
  });

  testWidgets('Al iniciar sesión aparece un aviso', (tester) async {
    await tester.pumpWidget(crearApp(Sesion(AutenticacionRepositorioPrueba())));
    await tester.pumpAndSettle();

    await tocar(tester, find.byTooltip('Iniciar sesión'));
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'cliente@example.invalid',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      AutenticacionRepositorioPrueba.contrasenaPrueba,
    );
    await tocar(tester, find.widgetWithText(FilledButton, 'Iniciar sesión'));

    expect(find.text('Sesión iniciada como cliente.'), findsOneWidget);
  });


  testWidgets('Al expirar la sesión, el inicio deja de mostrarla', (
    tester,
  ) async {
    var ahora = DateTime(2026, 12, 4, 12);
    final sesion = Sesion(AutenticacionRepositorioPrueba(), ahora: () => ahora);
    await sesion.iniciar(
      'admin@example.invalid',
      AutenticacionRepositorioPrueba.contrasenaPrueba,
    );

    await tester.pumpWidget(crearApp(sesion));
    await tester.pumpAndSettle();
    expect(find.text('Administración general'), findsOneWidget);

    // Pasan 31 minutos y una pantalla revisa la sesión.
    ahora = ahora.add(const Duration(minutes: 31));
    expect(sesion.iniciada, isFalse);
    await tester.pumpAndSettle();

    expect(find.text('Administración general'), findsNothing);
    expect(find.textContaining('Sesión iniciada como'), findsNothing);
    expect(find.byTooltip('Iniciar sesión'), findsOneWidget);
  });
}
