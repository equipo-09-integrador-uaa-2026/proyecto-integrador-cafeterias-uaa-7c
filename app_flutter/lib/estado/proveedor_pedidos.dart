import 'package:flutter/widgets.dart';

import '../repositorios/pedidos_repositorio.dart';
import '../repositorios/pedidos_repositorio_prueba.dart';

// Pone el repositorio de pedidos al alcance de cualquier pantalla.
class ProveedorPedidos extends InheritedWidget {
  final PedidosRepositorio repositorio;

  const ProveedorPedidos({
    super.key,
    required this.repositorio,
    required super.child,
  });

  // Si no hay proveedor (por ejemplo, en algunas pruebas),
  // se usa la versión de prueba.
  static PedidosRepositorio de(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<ProveedorPedidos>()
            ?.repositorio ??
        const PedidosRepositorioPrueba();
  }

  @override
  bool updateShouldNotify(ProveedorPedidos anterior) =>
      repositorio != anterior.repositorio;
}
