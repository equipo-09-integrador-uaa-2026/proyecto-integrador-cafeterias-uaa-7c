import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/indicadores.dart';
import 'error_datos.dart';
import 'indicadores_repositorio.dart';

class IndicadoresRepositorioApi implements IndicadoresRepositorio {
  static const Duration _tiempoMaximo = Duration(seconds: 10);

  final String urlBase;
  final http.Client _cliente;

  IndicadoresRepositorioApi({required this.urlBase, http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  String _mensajeDeError(int codigo) {
    switch (codigo) {
      case 401:
        return 'Tu sesión expiró. Vuelve a iniciar sesión.';
      case 403:
        return 'No tienes permiso para ver los indicadores de este '
            'establecimiento.';
      case 422:
        return 'El establecimiento no es válido.';
      case 503:
        return 'El servidor está ocupado. Inténtalo de nuevo.';
      default:
        return 'El servidor respondió con un error ($codigo). '
            'Inténtalo más tarde.';
    }
  }

  // Envía la petición y convierte los problemas en mensajes para el usuario.
  Future<http.Response> _enviar(
    Future<http.Response> Function() peticion,
  ) async {
    final http.Response respuesta;
    try {
      respuesta = await peticion().timeout(_tiempoMaximo);
    } on TimeoutException {
      throw const ErrorDatos(
        'El servidor tardó demasiado en responder. Inténtalo de nuevo.',
      );
    } catch (_) {
      throw const ErrorDatos(
        'No hay conexión con el servidor. Revisa tu conexión e inténtalo '
        'de nuevo.',
      );
    }

    if (respuesta.statusCode >= 200 && respuesta.statusCode < 300) {
      return respuesta;
    }
    throw ErrorDatos(_mensajeDeError(respuesta.statusCode));
  }

  @override
  Future<Indicadores> obtenerIndicadores({
    required String token,
    required String idEstablecimiento,
  }) async {
    final respuesta = await _enviar(
      () => _cliente.get(
        Uri.parse(
          '$urlBase/api/v1/admin/establecimientos/$idEstablecimiento'
          '/indicadores',
        ),
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    final datos =
        jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>;
    return Indicadores.desdeJson(datos);
  }
}
