import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';

void main() {
  final repositorio = CatalogoRepositorioPrueba();

  test('Hay tres campus: Central, Sur y Posta', () {
    final nombres = repositorio.obtenerCampus().map((c) => c.nombre).toList();

    expect(nombres, ['Central', 'Sur', 'Posta']);
  });

  test('Las cafeterías pertenecen al campus pedido', () {
    final cafeterias = repositorio.obtenerCafeterias(1);

    expect(cafeterias, isNotEmpty);
    expect(cafeterias.every((c) => c.idCampus == 1), isTrue);
  });

  test('Los productos pertenecen al establecimiento pedido', () {
    final productos = repositorio.obtenerProductos(10);

    expect(productos, isNotEmpty);
    expect(productos.every((p) => p.idEstablecimiento == 10), isTrue);
  });

  test('El precio se convierte de centavos a pesos', () {
    final molletes = repositorio.obtenerProductos(10).first;

    expect(molletes.precioCentavos, 3500);
    expect(molletes.precioPesos, 35.0);
  });
}
