import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/modelos/producto.dart';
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

// Guarda lo que recibe al editar, para comprobar qué mandó el formulario.
class AdministracionQueRegistra extends AdministracionRepositorioPrueba {
  AdministracionQueRegistra();

  final List<String> llamadas = [];
  List<String>? ingredientesEnviados;
  int? precioEnviado;

  @override
  Future<void> editarProducto({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    required String idCategoria,
    required String nombre,
    required String descripcion,
    required List<String> ingredientes,
    required String alergenos,
    required String? imagenUrl,
  }) async {
    llamadas.add('editar');
    ingredientesEnviados = ingredientes;
  }

  @override
  Future<void> cambiarMenu({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    int? precioCentavos,
    bool? disponible,
  }) async {
    llamadas.add('menu');
    precioEnviado = precioCentavos;
  }
}

const productoExistente = Producto(
  idProducto: 'p1',
  idEstablecimiento: '10',
  idCampus: 1,
  nombre: 'Molletes',
  precioCentavos: 3550,
  disponible: true,
  ingredientes: ['Pan bolillo'],
  alergenos: 'Gluten',
);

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
  Producto? producto,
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
                    producto: producto,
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
  Producto? producto,
}) async {
  final sesion = await sesionGestor();
  await tester.pumpWidget(
    crearApp(sesion, administracion: administracion, producto: producto),
  );
  await tester.tap(find.text('Abrir formulario'));
  await tester.pumpAndSettle();
}

Future<void> elegirCategoria(WidgetTester tester) async {
  final selector = find.byType(DropdownButtonFormField<String>);
  await tester.ensureVisible(selector);
  await tester.tap(selector);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Comida').last);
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
  await elegirCategoria(tester);
}

Future<void> guardar(WidgetTester tester) async {
  final boton = find.text('Guardar producto');
  // Baja por el formulario hasta que el botón exista y se vea.
  await tester.scrollUntilVisible(
    boton,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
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

  testWidgets('Al editar conserva los ingredientes y envía el nuevo precio', (
    tester,
  ) async {
    final administracion = AdministracionQueRegistra();
    await abrirFormulario(
      tester,
      administracion: administracion,
      producto: productoExistente,
    );

    expect(find.text('Editar producto'), findsOneWidget);
    final campoPrecio = tester.widget<TextFormField>(
      find.widgetWithText(TextFormField, 'Precio *'),
    );
    expect(campoPrecio.controller!.text, '35.50');
    
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Precio *'),
      '40',
    );
    await elegirCategoria(tester);
    await guardar(tester);

    expect(administracion.llamadas, ['editar', 'menu']);
    expect(administracion.ingredientesEnviados, ['Pan bolillo']);
    expect(administracion.precioEnviado, 4000);
    expect(find.text('Producto actualizado.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
