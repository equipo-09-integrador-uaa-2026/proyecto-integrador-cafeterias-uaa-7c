import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/widgets/etiqueta_disponibilidad.dart';
import 'package:app_flutter/widgets/tarjeta_producto.dart';

Widget envolver(Widget hijo) {
  return MaterialApp(home: Scaffold(body: hijo));
}

void main() {
  testWidgets('La etiqueta muestra Disponible', (tester) async {
    await tester.pumpWidget(
      envolver(const EtiquetaDisponibilidad(disponible: true)),
    );

    expect(find.text('Disponible'), findsOneWidget);
  });

  testWidgets('La etiqueta muestra No disponible', (tester) async {
    await tester.pumpWidget(
      envolver(const EtiquetaDisponibilidad(disponible: false)),
    );

    expect(find.text('No disponible'), findsOneWidget);
  });

  testWidgets('La tarjeta de producto muestra sus datos', (tester) async {
    await tester.pumpWidget(
      envolver(
        const TarjetaProducto(
          nombre: 'Molletes',
          descripcion: 'Con frijoles y queso',
          precio: 35,
          disponible: true,
        ),
      ),
    );

    expect(find.text('Molletes'), findsOneWidget);
    expect(find.text('\$35.00'), findsOneWidget);
    expect(find.text('Disponible'), findsOneWidget);
  });
}
