import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';

import 'package:app_flutter/estado/carrito.dart';
import 'package:app_flutter/estado/proveedor_carrito.dart';

Widget crearApp() {
  return ProveedorCarrito(
    carrito: Carrito(),
    child: MaterialApp(
      home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
    ),
  );
}

Future<void> irAlMenuDeAntojitos(WidgetTester tester) async {
  await tester.pumpWidget(crearApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Campus Central'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edificio 47'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Antojitos'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('La pantalla de inicio muestra los tres campus', (tester) async {
    await tester.pumpWidget(crearApp());
    await tester.pumpAndSettle();

    expect(find.text('Campus Central'), findsOneWidget);
    expect(find.text('Campus Sur'), findsOneWidget);
    expect(find.text('Posta Zootécnica'), findsOneWidget);
  });

  testWidgets('Al elegir un campus se ven sus cafeterías y se puede regresar', (
    tester,
  ) async {
    await tester.pumpWidget(crearApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Campus Central'));
    await tester.pumpAndSettle();

    expect(find.text('Edificio 47'), findsOneWidget);
    expect(find.text('Cafetería Ingenierías'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Elige un campus'), findsOneWidget);
  });

  testWidgets('Al elegir una cafetería se ven sus establecimientos', (
    tester,
  ) async {
    await tester.pumpWidget(crearApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Campus Central'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edificio 47'));
    await tester.pumpAndSettle();

    expect(find.text('Campus Central › Edificio 47'), findsOneWidget);
    expect(find.text('Antojitos'), findsOneWidget);
    expect(find.text('Café y postres'), findsOneWidget);
  });

  testWidgets('El menú muestra productos con ingredientes y disponibilidad', (
    tester,
  ) async {
    await irAlMenuDeAntojitos(tester);

    expect(find.text('Molletes'), findsOneWidget);
    expect(
      find.text('Ingredientes: Pan bolillo, Frijoles, Queso'),
      findsOneWidget,
    );
    expect(find.text('No disponible'), findsOneWidget);
  });

  testWidgets('Al tocar un producto se abre su detalle y se puede regresar', (
    tester,
  ) async {
    await irAlMenuDeAntojitos(tester);

    await tester.tap(find.text('Molletes'));
    await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
      find.text('• Pan bolillo'),
      100,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.text('Alérgenos'), findsOneWidget);
    expect(find.text('Ingredientes'), findsOneWidget);
    expect(find.text('• Pan bolillo'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Menú'), findsOneWidget);
  });
}
