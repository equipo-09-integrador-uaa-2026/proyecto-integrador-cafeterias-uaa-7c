import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';

Widget crearApp() {
  return MaterialApp(
    home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
  );
}

Future<void> tocar(WidgetTester tester, Finder elemento) async {
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('El panel muestra sus secciones', (tester) async {
    await tester.pumpWidget(crearApp());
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
    await tester.pumpWidget(crearApp());
    await tester.pumpAndSettle();
    await tocar(tester, find.byTooltip('Panel del responsable'));
    await tocar(tester, find.text('Productos'));

    expect(find.text('Molletes'), findsOneWidget);

    await tocar(tester, find.text('Agregar producto'));

    expect(find.text('Nuevo producto'), findsOneWidget);
    expect(find.text('Establecimiento: Antojitos'), findsOneWidget);
  });
}
