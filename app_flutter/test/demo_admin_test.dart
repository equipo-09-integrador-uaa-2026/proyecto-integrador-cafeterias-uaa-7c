import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';
import 'package:app_flutter/widgets/aviso_demostracion.dart';

Future<void> tocar(WidgetTester tester, Finder elemento) async {
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('La franja de demostración se muestra con el contenido', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => AvisoDemostracion(child: child!),
        home: const Scaffold(body: Text('Contenido')),
      ),
    );

    expect(find.text('Contenido'), findsOneWidget);
    expect(find.text(AvisoDemostracion.texto), findsOneWidget);
  });

  testWidgets(
    'El admin general consulta los indicadores de un establecimiento',
    (tester) async {
      final sesion = Sesion(AutenticacionRepositorioPrueba());
      await sesion.iniciar(
        'admin@example.invalid',
        AutenticacionRepositorioPrueba.contrasenaPrueba,
      );

      await tester.pumpWidget(
        ProveedorSesion(
          sesion: sesion,
          child: MaterialApp(
            home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tocar(tester, find.text('Administración general'));
      await tocar(tester, find.byTooltip('Indicadores de Antojitos'));

      expect(find.text('Pedidos por día'), findsOneWidget);
      expect(find.text('Molletes'), findsOneWidget);
    },
  );
}
