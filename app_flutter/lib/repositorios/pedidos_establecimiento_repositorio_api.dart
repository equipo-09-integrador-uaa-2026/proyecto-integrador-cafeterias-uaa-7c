import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/pedido_recibido.dart';
import 'error_datos.dart';
import 'pedidos_establecimiento_repositorio.dart';

class PedidosEstablecimientoRepositorioApi
    implements PedidosEstablecimientoRepositorio {
  static const Duration _tiempoMaximo = Duration(seconds: 10);

  final String urlBase;
  final http.Client _cliente;

  PedidosEstablecimientoRepositorioApi({
    required this.urlBase,
    http.Client? cliente,
  }) : _cliente = cliente ?? http.Client();

  Map<String, String> _encabezados(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  String _mensajeDeError(int codigo) {
    switch (codigo) {
      case 401:
        return 'Tu sesión expiró. Vuelve a iniciar sesión.';
      case 403:
        return 'No tienes permiso para gestionar los pedidos de este '
            'establecimiento.';
      case 404:
        return 'El pedido ya no existe.';
      case 409:
        return 'El pedido ya cambió de estado o esa acción no está '
            'permitida. Actualiza la lista.';
      case 422:
        return 'Algún dato no es válido.';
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
  Future<List<PedidoRecibido>> obtenerPedidos({
    required String token,
    required String idEstablecimiento,
  }) async {
    final direccion = Uri.parse(
      '$urlBase/api/v1/admin/establecimientos/$idEstablecimiento/pedidos',
    ).replace(queryParameters: {'limite': '50'});

    final respuesta = await _enviar(
      () => _cliente.get(direccion, headers: _encabezados(token)),
    );
    final datos = jsonDecode(utf8.decode(respuesta.bodyBytes)) as List;
    return datos
        .map((e) => PedidoRecibido.desdeJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> cambiarEstado({
    required String token,
    required String idPedido,
    required String estado,
  }) async {
    await _enviar(
      () => _cliente.patch(
        Uri.parse('$urlBase/api/v1/admin/pedidos/$idPedido/estado'),
        headers: _encabezados(token),
        body: jsonEncode({'estado': estado}),
      ),
    );
  }
}
