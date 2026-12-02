import 'package:flutter/material.dart';

// Limita el ancho del contenido y lo centra en pantallas amplias
// (web y escritorio). En el celular, que es más angosto, no cambia nada.
class ContenidoCentrado extends StatelessWidget {
  static const double anchoMaximo = 840;

  final Widget child;

  const ContenidoCentrado({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: anchoMaximo),
        child: child,
      ),
    );
  }
}
