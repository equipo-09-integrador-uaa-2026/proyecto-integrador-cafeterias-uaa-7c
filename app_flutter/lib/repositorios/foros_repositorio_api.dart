import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/pregunta.dart';
import 'error_datos.dart';
import 'foros_repositorio.dart';

class ForosRepositorioApi implements ForosRepositorio {
  static const Duration _tiempoMaximo = Duration(seconds: 10);

  final String urlBase;
  final http.Client _cliente;

  ForosRepositorioApi({required this.urlBase, http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  String _mensajeDeError(int codigo) {
    switch (codigo) {
      case 401:
        return 'Tu sesión expiró. Vuelve a iniciar sesión.';
      case 403:
        return 'No tienes permiso para responder en este foro.';
      case 404:
        return 'El foro o la pregunta ya no existe.';
      case 422:
        return 'Revisa el texto: no puede estar vacío ni pasar de '
            '2000 caracteres.';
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

  List<dynamic> _leerLista(http.Response respuesta) =>
      jsonDecode(utf8.decode(respuesta.bodyBytes)) as List<dynamic>;

  Map<String, String> _encabezados(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  // Busca el foro general (idEstablecimiento null) o el de un establecimiento.
  Future<String> _buscarIdForo(String? idEstablecimiento) async {
    final respuesta = await _enviar(
      () => _cliente.get(Uri.parse('$urlBase/api/v1/foros')),
    );
    for (final elemento in _leerLista(respuesta)) {
      final foro = elemento as Map<String, dynamic>;
      if (foro['id_establecimiento']?.toString() == idEstablecimiento) {
        return foro['id_foro'].toString();
      }
    }
    throw const ErrorDatos('Este foro todavía no está disponible.');
  }

  Future<List<Respuesta>> _obtenerRespuestas(String idPregunta) async {
    final respuesta = await _enviar(
      () => _cliente.get(
        Uri.parse('$urlBase/api/v1/preguntas/$idPregunta/respuestas'),
      ),
    );
    return _leerLista(respuesta)
        .map((json) => Respuesta.desdeJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Pregunta>> obtenerPreguntas({String? idEstablecimiento}) async {
    final idForo = await _buscarIdForo(idEstablecimiento);
    final respuesta = await _enviar(
      () => _cliente.get(Uri.parse('$urlBase/api/v1/foros/$idForo/preguntas')),
    );

    // Pide las respuestas de todas las preguntas al mismo tiempo.
    return Future.wait(
      _leerLista(respuesta).map((elemento) async {
        final json = elemento as Map<String, dynamic>;
        final respuestas = await _obtenerRespuestas(
          json['id_pregunta'].toString(),
        );
        return Pregunta.desdeJson(json, respuestas);
      }),
    );
  }

  @override
  Future<void> publicarPregunta({
    required String token,
    String? idEstablecimiento,
    required String texto,
  }) async {
    final idForo = await _buscarIdForo(idEstablecimiento);
    await _enviar(
      () => _cliente.post(
        Uri.parse('$urlBase/api/v1/foros/$idForo/preguntas'),
        headers: _encabezados(token),
        body: jsonEncode({'contenido': texto}),
      ),
    );
  }

  @override
  Future<void> publicarRespuesta({
    required String token,
    required String idPregunta,
    required String texto,
  }) async {
    await _enviar(
      () => _cliente.post(
        Uri.parse('$urlBase/api/v1/preguntas/$idPregunta/respuestas'),
        headers: _encabezados(token),
        body: jsonEncode({'contenido': texto}),
      ),
    );
  }
}
