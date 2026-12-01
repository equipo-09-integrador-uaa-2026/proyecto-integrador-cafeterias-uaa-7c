import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';

Widget crearApp(Sesion sesion) {
  return ProveedorSesion(
    sesion: sesion,
    child: MaterialApp(
      home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
    ),
  );
}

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

void main() {
  testWidgets('El gestor ve el panel de su establecimiento', (tester) async {
    final sesion = await sesionDe('gestor@example.invalid');
    await tester.pumpWidget(crearApp(sesion));
    await tester.pumpAndSettle();

    await tocar(tester, find.byTooltip('Panel del responsable'));

    expect(find.text('Antojitos'), findsOneWidget);
    expect(find.text('Productos'), findsOneWidget);
    expect(find.text('Pedidos recibidos'), findsOneWidget);
    expect(find.text('Preguntas del establecimiento'), findsOneWidget);
    expect(find.text('Indicadores'), findsOneWidget);
  });

  testWidgets('Desde el panel se llega a los productos y al formulario', (
    tester,
  ) async {
    final sesion = await sesionDe('gestor@example.invalid');
    await tester.pumpWidget(crearApp(sesion));
    await tester.pumpAndSettle();

    await tocar(tester, find.byTooltip('Panel del responsable'));
    await tocar(tester, find.text('Productos'));

    expect(find.text('Molletes'), findsOneWidget);

    await tocar(tester, find.text('Agregar producto'));

    expect(find.text('Nuevo producto'), findsOneWidget);
    expect(find.text('Establecimiento: Antojitos'), findsOneWidget);
  });

  testWidgets('Un cliente no ve el acceso al panel', (tester) async {
    final sesion = await sesionDe('cliente@example.invalid');
    await tester.pumpWidget(crearApp(sesion));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Panel del responsable'), findsNothing);
    expect(find.byTooltip('Cerrar sesión'), findsOneWidget);
  });

  testWidgets('Sin sesión no se ve el acceso al panel', (tester) async {
    final sesion = Sesion(AutenticacionRepositorioPrueba());
    await tester.pumpWidget(crearApp(sesion));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Panel del responsable'), findsNothing);
    expect(find.byTooltip('Iniciar sesión'), findsOneWidget);
  });
}
