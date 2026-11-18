import 'package:flutter/foundation.dart';

import '../modelos/producto.dart';

class ArticuloCarrito {
  final Producto producto;
  int cantidad;
  String comentario;

  ArticuloCarrito({
    required this.producto,
    required this.cantidad,
    this.comentario = '',
  });

  int get subtotalCentavos => producto.precioCentavos * cantidad;
}

class Carrito extends ChangeNotifier {
  static const int maximoPorProducto = 20;

  final List<ArticuloCarrito> _articulos = [];

  List<ArticuloCarrito> get articulos => List.unmodifiable(_articulos);

  bool get estaVacio => _articulos.isEmpty;

  int get cantidadTotal =>
      _articulos.fold(0, (suma, articulo) => suma + articulo.cantidad);

  int get totalCentavos =>
      _articulos.fold(0, (suma, articulo) => suma + articulo.subtotalCentavos);

  bool esDelMismoEstablecimiento(Producto producto) {
    if (estaVacio) return true;
    final primero = _articulos.first.producto;
    return primero.idCampus == producto.idCampus &&
        primero.idEstablecimiento == producto.idEstablecimiento;
  }

  void agregar(Producto producto, int cantidad) {
    if (!producto.disponible) {
      throw StateError('El producto no está disponible.');
    }
    if (!esDelMismoEstablecimiento(producto)) {
      throw StateError(
        'El carrito solo admite productos de un establecimiento.',
      );
    }

    final existente = _buscar(producto);
    if (existente != null) {
      var nuevaCantidad = existente.cantidad + cantidad;
      if (nuevaCantidad > maximoPorProducto) {
        nuevaCantidad = maximoPorProducto;
      }
      existente.cantidad = nuevaCantidad;
    } else {
      _articulos.add(ArticuloCarrito(producto: producto, cantidad: cantidad));
    }
    notifyListeners();
  }

  void cambiarCantidad(Producto producto, int cantidad) {
    final articulo = _buscar(producto);
    if (articulo == null) return;
    articulo.cantidad = cantidad;
    notifyListeners();
  }

  // No avisa a las pantallas para no redibujar mientras se escribe.
  void cambiarComentario(Producto producto, String comentario) {
    _buscar(producto)?.comentario = comentario;
  }

  void quitar(Producto producto) {
    _articulos.removeWhere((articulo) => _esMismo(articulo.producto, producto));
    notifyListeners();
  }

  void vaciar() {
    _articulos.clear();
    notifyListeners();
  }

  ArticuloCarrito? _buscar(Producto producto) {
    for (final articulo in _articulos) {
      if (_esMismo(articulo.producto, producto)) return articulo;
    }
    return null;
  }

  bool _esMismo(Producto a, Producto b) {
    return a.idCampus == b.idCampus &&
        a.idEstablecimiento == b.idEstablecimiento &&
        a.idProducto == b.idProducto;
  }
}
