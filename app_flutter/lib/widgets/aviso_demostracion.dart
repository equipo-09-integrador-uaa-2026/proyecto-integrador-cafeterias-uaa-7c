import 'package:flutter/material.dart';

// Franja inferior que indica que la app usa datos de ejemplo (sin API).
class AvisoDemostracion extends StatelessWidget {
  static const String texto =
      'Versión de demostración: datos de ejemplo. Los cambios no se guardan.';

  final Widget child;

  const AvisoDemostracion({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Column(
      children: [
        Expanded(child: child),
        Material(
          color: colores.secondaryContainer,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: colores.onSecondaryContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      texto,
                      style: TextStyle(color: colores.onSecondaryContainer),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}