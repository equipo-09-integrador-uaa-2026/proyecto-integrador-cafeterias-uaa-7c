import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/analisis_catalogo.dart';
import 'analisis_catalogo_repositorio.dart';
import 'error_datos.dart';

class AnalisisCatalogoRepositorioApi implements AnalisisCatalogoRepositorio {
  final String urlBase;
  final http.Client _cliente;

  AnalisisCatalogoRepositorioApi({required this.urlBase, http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  @override
  Future<AnalisisCatalogo> obtenerAnalisis({required String token}) async {
    late final http.Response respuesta;
    try {
      respuesta = await _cliente
          .get(
            Uri.parse('$urlBase/api/v1/admin/analisis-catalogo'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const ErrorDatos(
        'El análisis tardó demasiado. Inténtalo otra vez.',
      );
    } catch (_) {
      throw const ErrorDatos('No hay conexión con el servidor.');
    }

    switch (respuesta.statusCode) {
      case 200:
        try {
          return AnalisisCatalogo.desdeJson(
            jsonDecode(utf8.decode(respuesta.bodyBytes))
                as Map<String, dynamic>,
          );
        } on FormatException {
          throw const ErrorDatos('El servidor devolvió imágenes no válidas.');
        } on TypeError {
          throw const ErrorDatos(
            'Los datos recibidos no tienen el formato esperado.',
          );
        }
      case 401:
        throw const ErrorDatos('Tu sesión expiró. Vuelve a iniciar sesión.');
      case 403:
        throw const ErrorDatos(
          'Solo el administrador general puede ver este análisis.',
        );
      case 503:
        throw const ErrorDatos(
          'El análisis no está disponible. Inténtalo después.',
        );
      default:
        throw ErrorDatos(
          'El servidor respondió con error ${respuesta.statusCode}.',
        );
    }
  }
}
