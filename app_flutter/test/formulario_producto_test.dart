import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/pantallas/pantalla_formulario_producto.dart';

Widget crearFormulario() {
  return const MaterialApp(
    home: PantallaFormularioProducto(nombreEstablecimiento: 'Antojitos'),
  );
}

Future<void> guardar(WidgetTester tester) async {
  final boton = find.text('Guardar producto');
  await tester.ensureVisible(boton);
  await tester.tap(boton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Muestra errores si faltan los campos obligatorios', (
    tester,
  ) async {
    await tester.pumpWidget(crearFormulario());
    
    await tester.pumpAndSettle();

    await guardar(tester);

    expect(find.text('El nombre es obligatorio.'), findsOneWidget);
    expect(find.text('El precio es obligatorio.'), findsOneWidget);
  });

  testWidgets('Muestra un error informativo si el precio no es válido', (
    tester,
  ) async {
    await tester.pumpWidget(crearFormulario());

    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre *'),
      'Molletes',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Precio *'),
      'abc',
    );
    await guardar(tester);

    expect(find.textContaining('Escribe un precio válido'), findsOneWidget);
  });

  testWidgets('Acepta datos válidos', (tester) async {
    await tester.pumpWidget(crearFormulario());

    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre *'),
      'Molletes',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Precio *'),
      '35.50',
    );
    await guardar(tester);

    expect(find.textContaining('Datos válidos'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
