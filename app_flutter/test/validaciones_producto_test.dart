import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/validaciones/validaciones_producto.dart';

void main() {
  test('El nombre es obligatorio', () {
    expect(validarNombre(''), 'El nombre es obligatorio.');
    expect(validarNombre('   '), 'El nombre es obligatorio.');
    expect(validarNombre('Molletes'), isNull);
  });

  test('El precio debe tener un formato válido', () {
    expect(validarPrecio(''), 'El precio es obligatorio.');
    expect(validarPrecio('abc'), isNotNull);
    expect(validarPrecio('35.555'), isNotNull);
    expect(validarPrecio('-5'), isNotNull);
    expect(validarPrecio('35'), isNull);
    expect(validarPrecio('35.50'), isNull);
  });

  test('El precio debe ser mayor que 0 y no exceder el máximo', () {
    expect(validarPrecio('0'), 'El precio debe ser mayor que 0.');
    expect(validarPrecio('1500'), isNotNull);
  });

  test('El precio se convierte a centavos', () {
    expect(convertirPrecioACentavos('35.50'), 3550);
    expect(convertirPrecioACentavos('20'), 2000);
  });
}
