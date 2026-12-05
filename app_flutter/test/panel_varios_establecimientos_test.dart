import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';

Future<void> tocar(WidgetTester tester, Finder elemento) async {
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

Future<void> abrirInicio(WidgetTester tester, String correo) async {
  final sesion = Sesion(AutenticacionRepositorioPrueba());
  await sesion.iniciar(correo, AutenticacionRepositorioPrueba.contrasenaPrueba);
  await tester.pumpWidget(
    ProveedorSesion(
      sesion: sesion,
      child: MaterialApp(
        home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Con varios establecimientos se elige cuál administrar', (
    tester,
  ) async {
    await abrirInicio(tester, 'gestor2@example.invalid');

    await tocar(tester, find.text('Panel del responsable'));
    expect(find.text('Elige un establecimiento'), findsOneWidget);
    expect(find.text('Antojitos'), findsOneWidget);
    expect(find.text('Café y postres'), findsOneWidget);

    await tocar(tester, find.text('Café y postres'));
    expect(find.text('Elige un establecimiento'), findsNothing);

    await tocar(tester, find.text('Pedidos recibidos'));
    expect(find.text('Café y postres'), findsOneWidget);
  });

  testWidgets('Con un solo establecimiento el panel se abre directo', (
    tester,
  ) async {
    await abrirInicio(tester, 'gestor@example.invalid');

    await tocar(tester, find.text('Panel del responsable'));
    expect(find.text('Elige un establecimiento'), findsNothing);
    expect(find.text('Pedidos recibidos'), findsOneWidget);
  });
}
