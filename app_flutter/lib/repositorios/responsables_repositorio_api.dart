import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/usuario_administrable.dart';
import 'error_datos.dart';
import 'responsables_repositorio.dart';

class ResponsablesRepositorioApi implements ResponsablesRepositorio {
  static const Duration _tiempoMaximo = Duration(seconds: 10);

  final String urlBase;
  final http.Client _cliente;

  ResponsablesRepositorioApi({required this.urlBase, http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  Map<String, String> _encabezados(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  String _rutaAdministradores(String idEstablecimiento) =>
      '$urlBase/api/v1/admin/establecimientos/$idEstablecimiento'
      '/administradores';

  String _mensajeDeError(int codigo, String mensaje404) {
    switch (codigo) {
      case 401:
        return 'Tu sesión expiró. Vuelve a iniciar sesión.';
      case 403:
        return 'Solo el administrador general puede hacer esto.';
      case 404:
        return mensaje404;
      case 409:
        return 'Ese usuario ya es responsable de este establecimiento, '
            'o el establecimiento ya tiene 3 responsables.';
      case 422:
        return 'El correo o los datos no son válidos.';
      case 503:
        return 'El servidor está ocupado. Inténtalo de nuevo.';
      default:
        return 'El servidor respondió con un error ($codigo). '
            'Inténtalo más tarde.';
    }
  }

  // Envía la petición y convierte los problemas en mensajes para el usuario.
  Future<http.Response> _enviar(
    Future<http.Response> Function() peticion, {
    String mensaje404 = 'No se encontró el establecimiento.',
  }) async {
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
    throw ErrorDatos(_mensajeDeError(respuesta.statusCode, mensaje404));
  }

  @override
  Future<UsuarioAdministrable> buscarUsuario({
    required String token,
    required String correo,
  }) async {
    final direccion = Uri.parse('$urlBase/api/v1/admin/usuarios')
        .replace(queryParameters: {'correo': correo.trim()});

    final respuesta = await _enviar(
      () => _cliente.get(direccion, headers: _encabezados(token)),
      mensaje404: 'No hay ningún usuario registrado con ese correo.',
    );
    final datos =
        jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>;
    return UsuarioAdministrable.desdeJson(datos);
  }

  @override
  Future<List<UsuarioAdministrable>> listarResponsables({
    required String token,
    required String idEstablecimiento,
  }) async {
    final respuesta = await _enviar(
      () => _cliente.get(
        Uri.parse(_rutaAdministradores(idEstablecimiento)),
        headers: _encabezados(token),
      ),
    );
    final datos = jsonDecode(utf8.decode(respuesta.bodyBytes)) as List;
    return datos
        .map(
          (json) =>
              UsuarioAdministrable.desdeJson(json as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<void> asignarResponsable({
    required String token,
    required String idEstablecimiento,
    required String idUsuario,
  }) async {
    await _enviar(
      () => _cliente.post(
        Uri.parse(_rutaAdministradores(idEstablecimiento)),
        headers: _encabezados(token),
        body: jsonEncode({'id_usuario': idUsuario}),
      ),
    );
  }

  @override
  Future<void> revocarResponsable({
    required String token,
    required String idEstablecimiento,
    required String idUsuario,
  }) async {
    await _enviar(
      () => _cliente.delete(
        Uri.parse('${_rutaAdministradores(idEstablecimiento)}/$idUsuario'),
        headers: _encabezados(token),
      ),
      mensaje404: 'Ese usuario ya no es responsable de este establecimiento.',
    );
  }
}
