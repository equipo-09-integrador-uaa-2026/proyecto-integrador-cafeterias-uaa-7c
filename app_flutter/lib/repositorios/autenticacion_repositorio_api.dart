import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/perfil.dart';
import 'autenticacion_repositorio.dart';
import 'error_datos.dart';

class AutenticacionRepositorioApi implements AutenticacionRepositorio {
  static const Duration _tiempoMaximo = Duration(seconds: 10);

  final String urlBase;
  final http.Client _cliente;

  AutenticacionRepositorioApi({required this.urlBase, http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  @override
  Future<String> iniciarSesion(String correo, String contrasena) async {
    final http.Response respuesta;
    try {
      respuesta = await _cliente
          .post(
            Uri.parse('$urlBase/api/v1/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'correo': correo, 'contrasena': contrasena}),
          )
          .timeout(_tiempoMaximo);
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

    if (respuesta.statusCode == 401) {
      throw const ErrorDatos('Correo o contraseña incorrectos.');
    }
    if (respuesta.statusCode == 422) {
      throw const ErrorDatos('Revisa que el correo tenga un formato válido.');
    }
    if (respuesta.statusCode != 200) {
      throw ErrorDatos(
        'El servidor respondió con un error (${respuesta.statusCode}). '
        'Inténtalo más tarde.',
      );
    }

    final datos =
        jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>;
    return datos['access_token'] as String;
  }

  @override
  Future<Perfil?> obtenerPerfil(String token) async {
    try {
      final respuesta = await _cliente
          .get(
            Uri.parse('$urlBase/api/v1/auth/me'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(_tiempoMaximo);

      if (respuesta.statusCode != 200) return null;

      return Perfil.desdeJson(
        jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    final http.Response respuesta;
    try {
      respuesta = await _cliente
          .post(
            Uri.parse('$urlBase/api/v1/auth/registro'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'nombre': nombre,
              'correo': correo,
              'contrasena': contrasena,
            }),
          )
          .timeout(_tiempoMaximo);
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

    if (respuesta.statusCode == 409) {
      throw const ErrorDatos(
        'Ese correo ya está registrado. Inicia sesión o usa otro correo.',
      );
    }
    if (respuesta.statusCode == 422) {
      throw const ErrorDatos(
        'Algún dato no es válido. Revisa el nombre, el correo y que la '
        'contraseña tenga al menos 12 caracteres.',
      );
    }
    if (respuesta.statusCode != 201) {
      throw ErrorDatos(
        'El servidor respondió con un error (${respuesta.statusCode}). '
        'Inténtalo más tarde.',
      );
    }
  }
}
