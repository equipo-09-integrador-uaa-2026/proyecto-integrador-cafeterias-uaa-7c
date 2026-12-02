import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';
import 'package:app_flutter/widgets/contenido_centrado.dart';
import 'package:app_flutter/widgets/tarjeta_opcion.dart';

Future<double> anchoDeTarjetas(WidgetTester tester, Size pantalla) async {
  tester.view.physicalSize = pantalla;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(home: PantallaInicio(repositorio: CatalogoRepositorioPrueba())),
  );
  await tester.pumpAndSettle();

  return tester.getSize(find.byType(TarjetaOpcion).first).width;
}

void main() {
  testWidgets('En pantallas amplias el contenido no pasa del ancho máximo', (
    tester,
  ) async {
    final ancho = await anchoDeTarjetas(tester, const Size(1600, 1000));

    expect(ancho, lessThanOrEqualTo(ContenidoCentrado.anchoMaximo));
  });

  testWidgets('En pantallas de celular usa casi todo el ancho', (tester) async {
    final ancho = await anchoDeTarjetas(tester, const Size(400, 800));

    expect(ancho, greaterThan(300));
  });
}
