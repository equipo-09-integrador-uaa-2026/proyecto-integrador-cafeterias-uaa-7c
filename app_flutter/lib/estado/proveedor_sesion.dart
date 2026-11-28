import 'package:flutter/widgets.dart';

import 'sesion.dart';

class ProveedorSesion extends InheritedNotifier<Sesion> {
  const ProveedorSesion({
    super.key,
    required Sesion sesion,
    required super.child,
  }) : super(notifier: sesion);

  static Sesion de(BuildContext context) {
    final sesion = deOpcional(context);
    assert(sesion != null, 'No se encontró ProveedorSesion.');
    return sesion!;
  }

  static Sesion? deOpcional(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ProveedorSesion>()
        ?.notifier;
  }
}
