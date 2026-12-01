import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/widgets/etiqueta_disponibilidad.dart';
import 'package:app_flutter/widgets/selector_cantidad.dart';
import 'package:app_flutter/widgets/tarjeta_opcion.dart';
import 'package:app_flutter/widgets/tarjeta_producto.dart';

Widget envolver(Widget hijo) {
  return MaterialApp(home: Scaffold(body: hijo));
}

void main() {
  testWidgets('La etiqueta muestra Disponible', (tester) async {
    await tester.pumpWidget(
      envolver(const EtiquetaDisponibilidad(disponible: true)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Disponible'), findsOneWidget);
  });

  testWidgets('La etiqueta muestra No disponible', (tester) async {
    await tester.pumpWidget(
      envolver(const EtiquetaDisponibilidad(disponible: false)),
    );
    await tester.pumpAndSettle();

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
    await tester.pumpAndSettle();

    expect(find.text('Molletes'), findsOneWidget);
    expect(find.text('\$35.00'), findsOneWidget);
    expect(find.text('Disponible'), findsOneWidget);
  });

  testWidgets('La tarjeta de opción muestra sus textos y responde al tocar', (
    tester,
  ) async {
    var tocada = false;

    await tester.pumpWidget(
      envolver(
        TarjetaOpcion(
          icono: Icons.local_cafe,
          titulo: 'Cafetería central',
          subtitulo: 'Edificio 1',
          alTocar: () => tocada = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cafetería central'), findsOneWidget);
    expect(find.text('Edificio 1'), findsOneWidget);

    await tester.tap(find.text('Cafetería central'));
    expect(tocada, isTrue);
  });

  testWidgets('El selector avisa la nueva cantidad al presionar +', (
    tester,
  ) async {
    int? nuevaCantidad;

    await tester.pumpWidget(
      envolver(
        SelectorCantidad(
          cantidad: 1,
          alCambiar: (valor) => nuevaCantidad = valor,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    expect(nuevaCantidad, 2);
  });

  testWidgets('El botón - no hace nada en la cantidad mínima', (tester) async {
    int? nuevaCantidad;

    await tester.pumpWidget(
      envolver(
        SelectorCantidad(
          cantidad: 1,
          alCambiar: (valor) => nuevaCantidad = valor,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.remove));
    expect(nuevaCantidad, isNull);
  });
}
