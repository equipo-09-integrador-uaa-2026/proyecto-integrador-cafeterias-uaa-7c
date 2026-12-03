import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../datos_locales/cache_catalogo.dart';
import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../modelos/producto.dart';
import 'catalogo_repositorio.dart';
import 'error_datos.dart';

class CatalogoRepositorioApi implements CatalogoRepositorio {
  static const Duration _tiempoMaximo = Duration(seconds: 10);

    final String urlBase;
  final http.Client _cliente;
  final CacheCatalogo? cache;

  CatalogoRepositorioApi({
    required this.urlBase,
    http.Client? cliente,
    this.cache,
  }) : _cliente = cliente ?? http.Client();

  // Pide la lista a la API. Si funciona, actualiza la copia local.
  // Si falla y hay copia guardada, devuelve la copia.
  Future<List<dynamic>> _obtenerLista(
    String ruta, [
    Map<String, String>? parametros,
  ]) async {
    final cache = this.cache;
    if (cache == null) return _pedirLista(ruta, parametros);

    final clave = Uri(path: ruta, queryParameters: parametros).toString();
    try {
      final lista = await _pedirLista(ruta, parametros);
      try {
        await cache.guardar(clave, lista);
      } catch (_) {
        // Si no se pudo guardar la copia, la app sigue con los datos de la API.
      }
      cache.copiaLocalDesde.value = null;
      return lista;
    } on ErrorDatos {
      final copia = await cache.obtener(clave);
      if (copia == null) rethrow;
      cache.copiaLocalDesde.value = copia.guardadoEn;
      return copia.datos;
    }
  }

  Future<List<dynamic>> _pedirLista(
    String ruta, [
    Map<String, String>? parametros,
  ]) async {
    final direccion = Uri.parse('$urlBase$ruta')
        .replace(queryParameters: parametros);

    final http.Response respuesta;
    try {
      respuesta = await _cliente.get(direccion).timeout(_tiempoMaximo);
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

    if (respuesta.statusCode != 200) {
      throw ErrorDatos(
        'El servidor respondió con un error (${respuesta.statusCode}). '
        'Inténtalo más tarde.',
      );
    }

    try {
      final datos = jsonDecode(utf8.decode(respuesta.bodyBytes));
      if (datos is List) return datos;
    } on FormatException {
      // Se maneja abajo.
    }
    throw const ErrorDatos(
      'La respuesta del servidor no tiene el formato esperado.',
    );
  }

  @override
  Future<List<Campus>> obtenerCampus() async {
    final lista = await _obtenerLista('/api/v1/campus');
    return lista
        .map((elemento) => Campus.desdeJson(elemento as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Cafeteria>> obtenerCafeterias(int idCampus) async {
    final lista = await _obtenerLista('/api/v1/cafeterias', {
      'id_campus': '$idCampus',
    });
    return lista
        .map(
          (elemento) => Cafeteria.desdeJson(elemento as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<List<Establecimiento>> obtenerEstablecimientos(
    String idCafeteria,
  ) async {
    final lista = await _obtenerLista('/api/v1/establecimientos', {
      'id_cafeteria': idCafeteria,
    });
    return lista
        .map(
          (elemento) =>
              Establecimiento.desdeJson(elemento as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<List<Establecimiento>> obtenerTodosLosEstablecimientos() async {
    final lista = await _obtenerLista('/api/v1/establecimientos');
    return lista
        .map(
          (elemento) =>
              Establecimiento.desdeJson(elemento as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<Establecimiento> obtenerEstablecimiento(
    String idEstablecimiento,
  ) async {
    final lista = await _obtenerLista('/api/v1/establecimientos');
    for (final elemento in lista) {
      final establecimiento = Establecimiento.desdeJson(
        elemento as Map<String, dynamic>,
      );
      if (establecimiento.idEstablecimiento == idEstablecimiento) {
        return establecimiento;
      }
    }
    throw const ErrorDatos('No se encontró el establecimiento.');
  }

  @override
  Future<List<Producto>> obtenerProductos({
    required int idCampus,
    required String idEstablecimiento,
  }) async {
    final lista = await _obtenerLista('/api/v1/productos', {
      'id_campus': '$idCampus',
      'id_establecimiento': idEstablecimiento,
    });
    return lista
        .map(
          (elemento) => Producto.desdeJson(
            elemento as Map<String, dynamic>,
            urlBase: urlBase,
          ),
        )
        .toList();
  }
}
