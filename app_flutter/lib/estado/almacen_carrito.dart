import 'package:shared_preferences/shared_preferences.dart';

// Dónde se guarda el carrito como texto. Separarlo permite usar
// el almacenamiento real en la app y uno en memoria en las pruebas.
abstract class AlmacenCarrito {
  Future<String?> leer();

  Future<void> escribir(String datos);
}

// Guarda en el almacenamiento del dispositivo
// (en Chrome, el almacenamiento local del navegador).
class AlmacenCarritoPreferencias implements AlmacenCarrito {
  static const String _clave = 'carrito';

  @override
  Future<String?> leer() async {
    final preferencias = await SharedPreferences.getInstance();
    return preferencias.getString(_clave);
  }

  @override
  Future<void> escribir(String datos) async {
    final preferencias = await SharedPreferences.getInstance();
    await preferencias.setString(_clave, datos);
  }
}

// Guarda solo mientras la app está abierta. Se usa en las pruebas.
class AlmacenCarritoMemoria implements AlmacenCarrito {
  String? datos;

  @override
  Future<String?> leer() async => datos;

  @override
  Future<void> escribir(String datos) async => this.datos = datos;
}
