import 'package:flutter/widgets.dart';

import '../repositorios/foros_repositorio.dart';
import '../repositorios/foros_repositorio_prueba.dart';

// Pone el repositorio de foros al alcance de cualquier pantalla.
class ProveedorForos extends InheritedWidget {
  final ForosRepositorio repositorio;

  const ProveedorForos({
    super.key,
    required this.repositorio,
    required super.child,
  });

  // Si no hay proveedor (por ejemplo, en algunas pruebas),
  // se usa la versión de prueba.
  static ForosRepositorio de(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<ProveedorForos>()
            ?.repositorio ??
        const ForosRepositorioPrueba();
  }

  @override
  bool updateShouldNotify(ProveedorForos anterior) =>
      repositorio != anterior.repositorio;
}
