import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../estado/carrito.dart';
import '../modelos/pedido.dart';
import 'error_datos.dart';
import 'pedidos_repositorio.dart';

class PedidosRepositorioApi implements PedidosRepositorio {
  static const Duration _tiempoMaximo = Duration(seconds: 10);

  final String urlBase;
  final http.Client _cliente;

  PedidosRepositorioApi({required this.urlBase, http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  String _mensajeDeError(int codigo) {
    switch (codigo) {
      case 401:
        return 'Tu sesión expiró. Vuelve a iniciar sesión.';
      case 404:
        return 'El establecimiento no está disponible en este momento.';
      case 409:
        return 'Uno o más productos ya no están disponibles. '
            'Revisa tu carrito.';
      case 422:
        return 'El pedido tiene datos no válidos. Revisa tu carrito.';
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

  // El comentario solo se envía si el usuario escribió algo.
  Map<String, dynamic> _lineaJson(ArticuloCarrito articulo) {
    final comentario = articulo.comentario.trim();
    return {
      'id_producto': articulo.producto.idProducto,
      'cantidad': articulo.cantidad,
      'comentario': ?(comentario.isEmpty ? null : comentario),
    };
  }

  @override
  Future<PedidoCreado> registrarPedido({
    required String token,
    required String idEstablecimiento,
    required List<ArticuloCarrito> articulos,
  }) async {
    final respuesta = await _enviar(
      () => _cliente.post(
        Uri.parse('$urlBase/api/v1/pedidos'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'id_establecimiento': idEstablecimiento,
          'productos': [for (final articulo in articulos) _lineaJson(articulo)],
          'metodo_pago': 'EFECTIVO',
        }),
      ),
    );
    return PedidoCreado.desdeJson(
      jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>,
    );
  }

  @override
  Future<List<ResumenPedido>> obtenerMisPedidos(String token) async {
    final respuesta = await _enviar(
      () => _cliente.get(
        Uri.parse('$urlBase/api/v1/pedidos/mios'),
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    final datos = jsonDecode(utf8.decode(respuesta.bodyBytes)) as List;
    return datos
        .map((json) => ResumenPedido.desdeJson(json as Map<String, dynamic>))
        .toList();
  }
}

