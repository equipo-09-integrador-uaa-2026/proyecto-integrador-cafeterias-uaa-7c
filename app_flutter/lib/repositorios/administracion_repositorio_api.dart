import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../modelos/categoria.dart';
import 'administracion_repositorio.dart';
import 'error_datos.dart';

class AdministracionRepositorioApi implements AdministracionRepositorio {
  static const Duration _tiempoMaximo = Duration(seconds: 10);

  final String urlBase;
  final http.Client _cliente;

  AdministracionRepositorioApi({required this.urlBase, http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  Map<String, String> _encabezados(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  String _mensajeDeError(int codigo) {
    switch (codigo) {
      case 401:
        return 'Tu sesión expiró. Vuelve a iniciar sesión.';
      case 403:
        return 'No tienes permiso para administrar este establecimiento.';
      case 404:
        return 'El producto no existe o ya no se puede editar.';
      case 409:
        return 'Ya existe un producto con esos datos.';
      case 413:
        return 'La imagen pesa más de 2 MB.';
      case 415:
        return 'La imagen debe ser JPG, PNG o WebP.';
      case 422:
        return 'Algún dato no es válido. Revisa el formulario.';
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
  Future<List<Categoria>> obtenerCategorias() async {
    final respuesta = await _enviar(
      () => _cliente.get(Uri.parse('$urlBase/api/v1/categorias')),
    );
    final datos = jsonDecode(utf8.decode(respuesta.bodyBytes)) as List;
    return datos
        .map((json) => Categoria.desdeJson(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<String> crearProducto({
    required String token,
    required String idEstablecimiento,
    required String idCategoria,
    required String nombre,
    required String descripcion,
    required int precioCentavos,
    required bool disponible,
  }) async {
    final respuesta = await _enviar(
      () => _cliente.post(
        Uri.parse('$urlBase/api/v1/admin/productos'),
        headers: _encabezados(token),
        body: jsonEncode({
          'id_establecimiento': idEstablecimiento,
          'id_categoria': idCategoria,
          'nombre': nombre,
          'descripcion': descripcion,
          'precio_centavos': precioCentavos,
          'disponible': disponible,
        }),
      ),
    );
    final datos =
        jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>;
    return datos['id_producto'].toString();
  }

  @override
  Future<void> editarProducto({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    required String idCategoria,
    required String nombre,
    required String descripcion,
    required List<String> ingredientes,
    required String alergenos,
    required String? imagenUrl,
  }) async {
    await _enviar(
      () => _cliente.put(
        Uri.parse(
          '$urlBase/api/v1/admin/establecimientos/$idEstablecimiento'
          '/productos/$idProducto',
        ),
        headers: _encabezados(token),
        body: jsonEncode({
          'id_categoria': idCategoria,
          'nombre': nombre,
          'descripcion': descripcion,
          'ingredientes': ingredientes,
          'alergenos': alergenos,
          'imagen_url': imagenUrl,
        }),
      ),
    );
  }

  @override
  Future<void> cambiarMenu({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    int? precioCentavos,
    bool? disponible,
  }) async {
    await _enviar(
      () => _cliente.patch(
        Uri.parse(
          '$urlBase/api/v1/admin/establecimientos/$idEstablecimiento'
          '/productos/$idProducto/menu',
        ),
        headers: _encabezados(token),
        body: jsonEncode({
          'precio_centavos': ?precioCentavos,
          'disponible': ?disponible,        }),
      ),
    );
  }


  MediaType _tipoDeImagen(String nombreArchivo) {
    switch (nombreArchivo.toLowerCase().split('.').last) {
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      default:
        return MediaType('image', 'jpeg');
    }
  }

  @override
  Future<String> subirImagen({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    required Uint8List bytes,
    required String nombreArchivo,
  }) async {
    // multipart/form-data: así se envían archivos en una petición HTTP.
    final peticion =
        http.MultipartRequest(
            'POST',
            Uri.parse(
              '$urlBase/api/v1/admin/establecimientos/$idEstablecimiento'
              '/productos/$idProducto/imagen',
            ),
          )
          ..headers['Authorization'] = 'Bearer $token'
          ..files.add(
            http.MultipartFile.fromBytes(
              'imagen',
              bytes,
              filename: nombreArchivo,
              contentType: _tipoDeImagen(nombreArchivo),
            ),
          );

    final respuesta = await _enviar(
      () async => http.Response.fromStream(await _cliente.send(peticion)),
    );
    final datos =
        jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>;
    return datos['imagen_url'] as String;
  }
}
