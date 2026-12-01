import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/carrito.dart';
import 'package:app_flutter/estado/proveedor_carrito.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';

Widget crearApp() {
  return ProveedorCarrito(
    carrito: Carrito(),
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

Future<void> irAEdificio47(WidgetTester tester) async {
  await tester.pumpWidget(crearApp());
  await tester.pumpAndSettle();
  await tocar(tester, find.text('Campus Central'));
  await tocar(tester, find.text('Edificio 47'));
}

Future<void> esperarMensaje(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Agregar un producto lo muestra en el carrito con su total', (
    tester,
  ) async {
    await irAEdificio47(tester);
    await tocar(tester, find.text('Antojitos'));
    await tocar(tester, find.text('Molletes'));
    await tocar(tester, find.text('Agregar al carrito'));

    expect(find.text('Agregaste 1 × Molletes al carrito.'), findsOneWidget);
    await esperarMensaje(tester);

    await tocar(tester, find.byTooltip('Ver carrito'));

    expect(find.text('Molletes'), findsOneWidget);
    expect(find.text('Total: \$35.00'), findsOneWidget);
    expect(find.textContaining('mostrador'), findsOneWidget);
  });

  testWidgets('Avisa al intentar mezclar establecimientos', (tester) async {
    await irAEdificio47(tester);
    await tocar(tester, find.text('Antojitos'));
    await tocar(tester, find.text('Molletes'));
    await tocar(tester, find.text('Agregar al carrito'));
    await esperarMensaje(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tocar(tester, find.text('Café y postres'));
    await tocar(tester, find.text('Café americano'));
    await tocar(tester, find.text('Agregar al carrito'));

    expect(find.text('Carrito de otro establecimiento'), findsOneWidget);

    await tocar(tester, find.text('Cancelar'));
    expect(find.text('Carrito de otro establecimiento'), findsNothing);

    await tocar(tester, find.byTooltip('Ver carrito'));
    expect(find.text('Molletes'), findsOneWidget);
  });

  testWidgets('Un producto no disponible no se puede agregar', (tester) async {
    await irAEdificio47(tester);
    await tocar(tester, find.text('Antojitos'));
    await tocar(tester, find.text('Quesadilla'));
    await tocar(tester, find.text('Agregar al carrito'));
    await tocar(tester, find.byTooltip('Ver carrito'));

    expect(find.text('Tu carrito está vacío.'), findsOneWidget);
  });
}
