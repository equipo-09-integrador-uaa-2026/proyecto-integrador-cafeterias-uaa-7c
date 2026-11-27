import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/carrito.dart';
import 'package:app_flutter/modelos/producto.dart';

const molletes = Producto(
  idProducto: '1',
  idEstablecimiento: '10',
  idCampus: 1, // Sin comillas
  nombre: 'Molletes',
  precioCentavos: 3500,
  disponible: true,
);

const enchiladas = Producto(
  idProducto: '2',
  idEstablecimiento: '10',
  idCampus: 1,
  nombre: 'Enchiladas verdes',
  precioCentavos: 5500,
  disponible: true,
);

const quesadilla = Producto(
  idProducto: '3',
  idEstablecimiento: '10',
  idCampus: 1,
  nombre: 'Quesadilla',
  precioCentavos: 2500,
  disponible: false,
);

const cafe = Producto(
  idProducto: '1',
  idEstablecimiento: '11',
  idCampus: 1,
  nombre: 'Café americano',
  precioCentavos: 2000,
  disponible: true,
);

void main() {
  test('Agrega productos y calcula el total', () {
    final carrito = Carrito();

    carrito.agregar(molletes, 2);
    carrito.agregar(enchiladas, 1);

    expect(carrito.cantidadTotal, 3);
    expect(carrito.totalCentavos, 3500 * 2 + 5500);
  });

  test('Agregar el mismo producto suma la cantidad', () {
    final carrito = Carrito();

    carrito.agregar(molletes, 1);
    carrito.agregar(molletes, 2);

    expect(carrito.articulos.length, 1);
    expect(carrito.articulos.first.cantidad, 3);
  });

  test('No permite mezclar establecimientos', () {
    final carrito = Carrito();
    carrito.agregar(molletes, 1);

    expect(carrito.esDelMismoEstablecimiento(cafe), isFalse);
    expect(() => carrito.agregar(cafe, 1), throwsStateError);
  });

  test('No permite agregar productos no disponibles', () {
    final carrito = Carrito();

    expect(() => carrito.agregar(quesadilla, 1), throwsStateError);
    expect(carrito.estaVacio, isTrue);
  });

  test('Vaciar deja el carrito sin productos y avisa el cambio', () {
    final carrito = Carrito();
    var avisos = 0;
    carrito.addListener(() => avisos++);

    carrito.agregar(molletes, 1);
    carrito.vaciar();

    expect(carrito.estaVacio, isTrue);
    expect(avisos, 2);
  });
}
