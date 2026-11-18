import 'package:flutter/widgets.dart';

import 'carrito.dart';

class ProveedorCarrito extends InheritedNotifier<Carrito> {
  const ProveedorCarrito({
    super.key,
    required Carrito carrito,
    required super.child,
  }) : super(notifier: carrito);

  static Carrito de(BuildContext context) {
    final proveedor = context
        .dependOnInheritedWidgetOfExactType<ProveedorCarrito>();
    assert(proveedor != null, 'No se encontró ProveedorCarrito.');
    return proveedor!.notifier!;
  }
}
