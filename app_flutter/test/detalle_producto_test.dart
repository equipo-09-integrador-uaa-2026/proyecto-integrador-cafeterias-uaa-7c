import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/carrito.dart';
import 'package:app_flutter/estado/proveedor_carrito.dart';
import 'package:app_flutter/modelos/cafeteria.dart';
import 'package:app_flutter/modelos/campus.dart';
import 'package:app_flutter/modelos/establecimiento.dart';
import 'package:app_flutter/modelos/producto.dart';
import 'package:app_flutter/pantallas/pantalla_detalle_producto.dart';

const String fotoAffogato =
    'https://ejemplo.invalid/media/productos/affogato.webp';

Producto affogato({String? foto}) {
  return Producto(
    idProducto: 'p1',
    idEstablecimiento: 'e1',
    idCampus: 1,
    nombre: 'Affogato',
    imagenUrlCompleta: foto,
    precioCentavos: 4500,
    disponible: true,
  );
}

Widget crearDetalle(Producto producto) {
  return ProveedorCarrito(
    carrito: Carrito(),
    child: MaterialApp(
      home: PantallaDetalleProducto(
        producto: producto,
        campus: const Campus(idCampus: 1, nombre: 'Campus Central'),
        cafeteria: const Cafeteria(
          idCafeteria: 'c1',
          idCampus: 1,
          nombre: 'Edificio 47',
        ),
        establecimiento: const Establecimiento(
          idEstablecimiento: 'e1',
          idCafeteria: 'c1',
          idCampus: 1,
          nombre: 'Café y postres',
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('El detalle muestra la foto del producto', (tester) async {
    await tester.pumpWidget(crearDetalle(affogato(foto: fotoAffogato)));

    final foto = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is NetworkImage &&
          (widget.image as NetworkImage).url == fotoAffogato,
    );
    expect(foto, findsOneWidget);
  });

  testWidgets('Sin foto se muestra el ícono', (tester) async {
    await tester.pumpWidget(crearDetalle(affogato()));

    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.fastfood), findsOneWidget);
  });

  testWidgets('En pantallas anchas va en dos columnas', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(crearDetalle(affogato()));

    expect(find.byKey(const ValueKey('detalle-dos-columnas')), findsOneWidget);
    expect(find.text('Agregar al carrito'), findsOneWidget);
  });

  testWidgets('En el celular la foto va de portada', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(crearDetalle(affogato()));

    expect(find.byKey(const ValueKey('detalle-dos-columnas')), findsNothing);
    expect(find.text('Agregar al carrito'), findsOneWidget);
  });
}
