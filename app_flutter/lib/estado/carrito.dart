import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../modelos/producto.dart';
import 'almacen_carrito.dart';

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

  // Dónde se guarda el carrito. Si es null, solo vive en memoria.
  final AlmacenCarrito? almacen;

  Carrito({this.almacen});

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
    _guardar();
  }

  void cambiarCantidad(Producto producto, int cantidad) {
    final articulo = _buscar(producto);
    if (articulo == null) return;
    articulo.cantidad = cantidad;
    notifyListeners();
    _guardar();
  }

  // No avisa a las pantallas para no redibujar mientras se escribe,
  // pero sí guarda el comentario.
  void cambiarComentario(Producto producto, String comentario) {
    _buscar(producto)?.comentario = comentario;
    _guardar();
  }

  void quitar(Producto producto) {
    _articulos.removeWhere((articulo) => _esMismo(articulo.producto, producto));
    notifyListeners();
    _guardar();
  }

  void vaciar() {
    _articulos.clear();
    notifyListeners();
    _guardar();
  }

  // Recupera el carrito guardado. Si los datos están dañados,
  // el carrito queda vacío en lugar de romper la app.
  Future<void> restaurar() async {
    final almacen = this.almacen;
    if (almacen == null) return;

    try {
      final datos = await almacen.leer();
      if (datos == null) return;

      _articulos.clear();
      for (final elemento in jsonDecode(datos) as List<dynamic>) {
        final json = elemento as Map<String, dynamic>;
        final cantidad = json['cantidad'] as int;
        final producto = Producto.desdeJson(
          json['producto'] as Map<String, dynamic>,
        );

        // Se aplican las mismas reglas que al agregar.
        if (cantidad < 1 || cantidad > maximoPorProducto) continue;
        if (!esDelMismoEstablecimiento(producto)) continue;

        _articulos.add(
          ArticuloCarrito(
            producto: producto,
            cantidad: cantidad,
            comentario: json['comentario'] as String? ?? '',
          ),
        );
      }
    } catch (_) {
      _articulos.clear();
    }
    notifyListeners();
  }

  // Guardar es una ayuda: si falla, el carrito sigue funcionando en memoria.
  Future<void> _guardar() async {
    final almacen = this.almacen;
    if (almacen == null) return;

    final datos = jsonEncode([
      for (final articulo in _articulos)
        {
          'producto': articulo.producto.aJson(),
          'cantidad': articulo.cantidad,
          'comentario': articulo.comentario,
        },
    ]);

    try {
      await almacen.escribir(datos);
    } catch (_) {
      // Si no se pudo guardar, se intenta de nuevo en el siguiente cambio.
    }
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
