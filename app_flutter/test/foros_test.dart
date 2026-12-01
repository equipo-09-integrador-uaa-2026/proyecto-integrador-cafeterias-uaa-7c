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

void main() {
  testWidgets('El foro general solo muestra preguntas globales', (
    tester,
  ) async {
    await tester.pumpWidget(crearApp());
    await tester.pumpAndSettle();
    await tocar(tester, find.byTooltip('Foro general'));

    expect(find.text('¿Puedo pagar con tarjeta?'), findsOneWidget);
    expect(find.text('¿Los molletes llevan chorizo?'), findsNothing);
  });

  testWidgets('El foro del establecimiento solo muestra sus preguntas', (
    tester,
  ) async {
    await tester.pumpWidget(crearApp());
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Campus Central'));
    await tocar(tester, find.text('Edificio 47'));
    await tocar(tester, find.text('Antojitos'));
    await tocar(tester, find.byTooltip('Preguntas del establecimiento'));

    expect(find.text('¿Los molletes llevan chorizo?'), findsOneWidget);
    expect(find.text('No, solo llevan frijoles y queso.'), findsOneWidget);
    expect(find.text('¿Puedo pagar con tarjeta?'), findsNothing);
  });
}
