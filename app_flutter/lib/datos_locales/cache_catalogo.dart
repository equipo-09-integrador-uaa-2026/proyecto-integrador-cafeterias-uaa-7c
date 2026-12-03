import 'package:flutter/foundation.dart';

// Datos de una consulta guardados en el dispositivo.
class CopiaGuardada {
  final List<dynamic> datos;
  final DateTime guardadoEn;

  const CopiaGuardada({required this.datos, required this.guardadoEn});
}

// Copia local de las consultas del catálogo. La API sigue siendo la fuente
// principal; la copia solo se usa cuando la API no responde.
abstract class CacheCatalogo {
  // null: los datos vienen de la API.
  // Una fecha: se está mostrando la copia guardada en esa fecha.
  final ValueNotifier<DateTime?> copiaLocalDesde = ValueNotifier(null);

  Future<void> guardar(String clave, List<dynamic> datos);

  Future<CopiaGuardada?> obtener(String clave);
}

// Versión en memoria para pruebas. Se pierde al cerrar la app.
class CacheCatalogoMemoria extends CacheCatalogo {
  final Map<String, CopiaGuardada> _copias = {};

  int get cantidad => _copias.length;

  @override
  Future<void> guardar(String clave, List<dynamic> datos) async {
    _copias[clave] = CopiaGuardada(datos: datos, guardadoEn: DateTime.now());
  }

  @override
  Future<CopiaGuardada?> obtener(String clave) async => _copias[clave];
}
