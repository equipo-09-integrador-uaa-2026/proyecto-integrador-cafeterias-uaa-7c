import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/pantallas/pantalla_productos_responsable.dart';
import 'package:app_flutter/repositorios/administracion_repositorio.dart';
import 'package:app_flutter/repositorios/administracion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/error_datos.dart';

// Guarda los cambios que recibe, para comprobar qué mandó la pantalla.
class AdministracionQueRegistra extends AdministracionRepositorioPrueba {
  AdministracionQueRegistra();

  final List<bool?> cambios = [];

  @override
  Future<void> cambiarMenu({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    int? precioCentavos,
    bool? disponible,
  }) async {
    cambios.add(disponible);
  }
}

// Simula que la API rechaza el cambio porque el usuario no tiene permiso.
class AdministracionSinPermiso extends AdministracionRepositorioPrueba {
  const AdministracionSinPermiso();

  @override
  Future<void> cambiarMenu({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    int? precioCentavos,
    bool? disponible,
  }) async {
    throw const ErrorDatos(
      'No tienes permiso para administrar este establecimiento.',
    );
  }
}

Future<void> abrirProductos(
  WidgetTester tester,
  AdministracionRepositorio administracion,
) async {
  final sesion = Sesion(AutenticacionRepositorioPrueba());
  await sesion.iniciar(
    'gestor@example.invalid',
    AutenticacionRepositorioPrueba.contrasenaPrueba,
  );

  final catalogo = CatalogoRepositorioPrueba();
  final establecimiento = await catalogo.obtenerEstablecimiento('10');

  await tester.pumpWidget(
    ProveedorSesion(
      sesion: sesion,
      child: MaterialApp(
        home: PantallaProductosResponsable(
          repositorio: catalogo,
          administracion: administracion,
          establecimiento: establecimiento,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Cada producto tiene su interruptor de disponibilidad', (
    tester,
  ) async {
    await abrirProductos(tester, const AdministracionRepositorioPrueba());

    expect(find.text('Molletes'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsWidgets);
  });

  testWidgets('Al mover el interruptor se envía el cambio a la API', (
    tester,
  ) async {
    final administracion = AdministracionQueRegistra();
    await abrirProductos(tester, administracion);

    final interruptor = find.byType(Switch).first;
    final antes = tester.widget<Switch>(interruptor).value;

    await tester.tap(interruptor);
    await tester.pumpAndSettle();

    expect(administracion.cambios, [!antes]);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('Muestra el error si la API rechaza el cambio', (tester) async {
    await abrirProductos(tester, const AdministracionSinPermiso());

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    expect(
      find.text('No tienes permiso para administrar este establecimiento.'),
      findsOneWidget,
    );
  });
    testWidgets('El botón de editar abre el formulario con los datos', (
    tester,
  ) async {
    await abrirProductos(tester, const AdministracionRepositorioPrueba());

    final editar = find.byTooltip('Editar Molletes');
    await tester.ensureVisible(editar);
    await tester.tap(editar);
    await tester.pumpAndSettle();

    expect(find.text('Editar producto'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Molletes'), findsOneWidget);
  });
}
