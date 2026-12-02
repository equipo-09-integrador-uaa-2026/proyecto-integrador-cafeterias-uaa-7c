import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:app_flutter/modelos/producto.dart';
import 'package:app_flutter/repositorios/administracion_repositorio_api.dart';
import 'package:app_flutter/repositorios/error_datos.dart';

final bytesImagen = utf8.encode('imagen de prueba');

void main() {
  test('Sube la imagen como multipart en el campo imagen', () async {
    http.BaseRequest? recibida;
    String? cuerpo;

    final cliente = MockClient((peticion) async {
      recibida = peticion;
      cuerpo = utf8.decode(peticion.bodyBytes, allowMalformed: true);
      return http.Response(
        jsonEncode({'imagen_url': '/media/productos/abc.webp'}),
        200,
      );
    });
    final repositorio = AdministracionRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: cliente,
    );

    final ruta = await repositorio.subirImagen(
      token: 'token-prueba',
      idEstablecimiento: 'e1',
      idProducto: 'p1',
      bytes: bytesImagen,
      nombreArchivo: 'molletes.png',
    );

    expect(ruta, '/media/productos/abc.webp');
    expect(
      recibida!.url.toString(),
      'http://api.prueba/api/v1/admin/establecimientos/e1/productos/p1/imagen',
    );
    expect(recibida!.headers['Authorization'], 'Bearer token-prueba');
    expect(
      recibida!.headers['content-type'],
      startsWith('multipart/form-data'),
    );
    expect(cuerpo, contains('name="imagen"'));
    expect(cuerpo, contains('content-type: image/png'));
  });

  test('Muestra un mensaje claro si la imagen no es válida (415)', () async {
    final repositorio = AdministracionRepositorioApi(
      urlBase: 'http://api.prueba',
      cliente: MockClient((_) async => http.Response('', 415)),
    );

    expect(
      () => repositorio.subirImagen(
        token: 'token-prueba',
        idEstablecimiento: 'e1',
        idProducto: 'p1',
        bytes: bytesImagen,
        nombreArchivo: 'molletes.png',
      ),
      throwsA(
        isA<ErrorDatos>().having(
          (error) => error.mensaje,
          'mensaje',
          'La imagen debe ser JPG, PNG o WebP.',
        ),
      ),
    );
  });

  test('Une la ruta de la imagen con la dirección de la API', () {
    final producto = Producto.desdeJson({
      'id_producto': 'p1',
      'id_establecimiento': 'e1',
      'id_campus': 1,
      'nombre': 'Molletes',
      'precio_centavos': 3550,
      'disponible': true,
      'imagen_url': '/media/productos/abc.webp',
    }, urlBase: 'http://127.0.0.1:8000');

    expect(producto.imagenUrl, '/media/productos/abc.webp');
    expect(
      producto.imagenUrlCompleta,
      'http://127.0.0.1:8000/media/productos/abc.webp',
    );
  });
}
