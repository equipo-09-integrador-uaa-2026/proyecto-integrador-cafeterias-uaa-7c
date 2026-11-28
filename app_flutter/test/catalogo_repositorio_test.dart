import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/modelos/cafeteria.dart';
import 'package:app_flutter/modelos/producto.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';

void main() {
  final repositorio = CatalogoRepositorioPrueba();

  test('Hay tres campus en el orden de PostgreSQL', () async {
    final campus = await repositorio.obtenerCampus();

    expect(campus.map((c) => c.nombre).toList(), [
      'Campus Central',
      'Posta Zootécnica',
      'Campus Sur',
    ]);
    expect(campus.map((c) => c.idCampus).toList(), [1, 2, 3]);
  });

  test('Las cafeterías pertenecen al campus pedido', () async {
    final cafeterias = await repositorio.obtenerCafeterias(1);

    expect(cafeterias, isNotEmpty);
    expect(cafeterias.every((c) => c.idCampus == 1), isTrue);
  });

  test('Los productos pertenecen al establecimiento pedido', () async {
    final productos = await repositorio.obtenerProductos(
      idCampus: 1,
      idEstablecimiento: '10',
    );

    expect(productos, isNotEmpty);
    expect(productos.every((p) => p.idEstablecimiento == '10'), isTrue);
  });

  test('El precio se convierte de centavos a pesos', () async {
    final productos = await repositorio.obtenerProductos(
      idCampus: 1,
      idEstablecimiento: '10',
    );
    final molletes = productos.first;

    expect(molletes.precioCentavos, 3500);
    expect(molletes.precioPesos, 35.0);
  });

  test('Un producto se crea desde el JSON de la API en modo demo', () {
    final producto = Producto.desdeJson({
      'id_producto': 1,
      'id_establecimiento': 10,
      'id_campus': 1,
      'nombre': 'Sandwich de prueba',
      'precio_centavos': 4500,
      'disponible': true,
      'ingredientes': [],
      'descripcion': '',
      'alergenos': '',
      'imagen_url': null,
    });

    expect(producto.idProducto, '1');
    expect(producto.idEstablecimiento, '10');
    expect(producto.precioPesos, 45.0);
    expect(producto.imagenUrl, isNull);
  });

  test('Los ids UUID de PostgreSQL se leen como texto', () {
    final cafeteria = Cafeteria.desdeJson({
      'id_cafeteria': '3f2a9c1e-8b7d-4e21-9c3a-1a2b3c4d5e6f',
      'id_campus': 1,
      'nombre': 'Cafetería de prueba',
    });

    expect(cafeteria.idCafeteria, '3f2a9c1e-8b7d-4e21-9c3a-1a2b3c4d5e6f');
  });
}
