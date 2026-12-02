import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app_flutter/estado/almacen_carrito.dart';
import 'package:app_flutter/estado/carrito.dart';
import 'package:app_flutter/modelos/producto.dart';

const molletes = Producto(
  idProducto: 'p1',
  idEstablecimiento: '10',
  idCampus: 1,
  nombre: 'Molletes',
  descripcion: 'Dos piezas con frijoles y queso.',
  alergenos: 'Gluten, lácteos',
  precioCentavos: 3550,
  disponible: true,
  ingredientes: ['Pan bolillo', 'Frijoles', 'Queso'],
);

void main() {
  test('Restaura productos, cantidades y comentarios', () async {
    final almacen = AlmacenCarritoMemoria();
    final carrito = Carrito(almacen: almacen);
    carrito.agregar(molletes, 3);
    carrito.cambiarComentario(molletes, 'Sin frijoles');

    // Un carrito nuevo, como si se hubiera vuelto a abrir la app.
    final restaurado = Carrito(almacen: almacen);
    await restaurado.restaurar();

    expect(restaurado.articulos, hasLength(1));
    final articulo = restaurado.articulos.first;
    expect(articulo.producto.nombre, 'Molletes');
    expect(articulo.producto.precioCentavos, 3550);
    expect(articulo.producto.ingredientes, [
      'Pan bolillo',
      'Frijoles',
      'Queso',
    ]);
    expect(articulo.cantidad, 3);
    expect(articulo.comentario, 'Sin frijoles');
  });

  test('Al vaciar, el carrito guardado también queda vacío', () async {
    final almacen = AlmacenCarritoMemoria();
    final carrito = Carrito(almacen: almacen);
    carrito.agregar(molletes, 2);
    carrito.vaciar();

    final restaurado = Carrito(almacen: almacen);
    await restaurado.restaurar();

    expect(restaurado.estaVacio, isTrue);
  });

  test(
    'Si los datos guardados están dañados, el carrito queda vacío',
    () async {
      final almacen = AlmacenCarritoMemoria()..datos = 'esto no es JSON';

      final carrito = Carrito(almacen: almacen);
      await carrito.restaurar();

      expect(carrito.estaVacio, isTrue);
    },
  );

  test('Ignora cantidades fuera del rango permitido', () async {
    final almacen = AlmacenCarritoMemoria()
      ..datos = jsonEncode([
        {'producto': molletes.aJson(), 'cantidad': 50, 'comentario': ''},
      ]);

    final carrito = Carrito(almacen: almacen);
    await carrito.restaurar();

    expect(carrito.estaVacio, isTrue);
  });

  test('El almacén con shared_preferences guarda y lee el texto', () async {
    SharedPreferences.setMockInitialValues({});
    final almacen = AlmacenCarritoPreferencias();

    await almacen.escribir('[]');

    expect(await almacen.leer(), '[]');
  });
}
