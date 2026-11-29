import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/pantallas/pantalla_formulario_producto.dart';
import 'package:app_flutter/repositorios/administracion_repositorio.dart';
import 'package:app_flutter/repositorios/administracion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/error_datos.dart';

// Simula que la API rechaza el alta porque el usuario no tiene permiso (403).
class AdministracionSinPermiso extends AdministracionRepositorioPrueba {
  const AdministracionSinPermiso();

  @override
  Future<String> crearProducto({
    required String token,
    required String idEstablecimiento,
    required String idCategoria,
    required String nombre,
    required String descripcion,
    required int precioCentavos,
    required bool disponible,
  }) async {
    throw const ErrorDatos(
      'No tienes permiso para administrar este establecimiento.',
    );
  }
}

Future<Sesion> sesionGestor() async {
  final sesion = Sesion(AutenticacionRepositorioPrueba());
  await sesion.iniciar(
    'gestor@example.invalid',
    AutenticacionRepositorioPrueba.contrasenaPrueba,
  );
  return sesion;
}

// Pantalla inicial con un botón que abre el formulario, para comprobar
// que al guardar se regresa a la pantalla anterior.
Widget crearApp(
  Sesion sesion, {
  AdministracionRepositorio administracion =
      const AdministracionRepositorioPrueba(),
}) {
  return ProveedorSesion(
    sesion: sesion,
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PantallaFormularioProducto(
                    idEstablecimiento: '10',
                    nombreEstablecimiento: 'Antojitos',
                    administracion: administracion,
                  ),
                ),
              ),
              child: const Text('Abrir formulario'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> abrirFormulario(
  WidgetTester tester, {
  AdministracionRepositorio administracion =
      const AdministracionRepositorioPrueba(),
}) async {
  final sesion = await sesionGestor();
  await tester.pumpWidget(crearApp(sesion, administracion: administracion));
  await tester.tap(find.text('Abrir formulario'));
  await tester.pumpAndSettle();
}

Future<void> llenarDatosValidos(WidgetTester tester) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Nombre *'),
    'Molletes',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Precio *'),
    '35.50',
  );

  final selector = find.byType(DropdownButtonFormField<String>);
  await tester.ensureVisible(selector);
  await tester.tap(selector);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Comida').last);
  await tester.pumpAndSettle();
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
    await abrirFormulario(tester);

    await guardar(tester);

    expect(find.text('El nombre es obligatorio.'), findsOneWidget);
    expect(find.text('El precio es obligatorio.'), findsOneWidget);
    expect(find.text('Elige una categoría.'), findsOneWidget);
  });

  testWidgets('Muestra un error informativo si el precio no es válido', (
    tester,
  ) async {
    await abrirFormulario(tester);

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

  testWidgets('Guarda el producto y regresa a la pantalla anterior', (
    tester,
  ) async {
    await abrirFormulario(tester);

    await llenarDatosValidos(tester);
    await guardar(tester);

    expect(find.text('Producto guardado.'), findsOneWidget);
    expect(find.text('Nuevo producto'), findsNothing);
    expect(find.text('Abrir formulario'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('Muestra el error si la API rechaza el alta', (tester) async {
    await abrirFormulario(
      tester,
      administracion: const AdministracionSinPermiso(),
    );

    await llenarDatosValidos(tester);
    await guardar(tester);

    expect(
      find.text('No tienes permiso para administrar este establecimiento.'),
      findsOneWidget,
    );
    expect(find.text('Nuevo producto'), findsOneWidget);
  });
}
