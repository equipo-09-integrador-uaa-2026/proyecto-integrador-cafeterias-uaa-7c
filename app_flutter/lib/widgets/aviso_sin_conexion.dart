import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Franja inferior que avisa cuando se muestran datos guardados en el
// dispositivo porque la API no respondió.
class AvisoSinConexion extends StatelessWidget {
  final ValueListenable<DateTime?> copiaLocalDesde;
  final Widget child;

  const AvisoSinConexion({
    super.key,
    required this.copiaLocalDesde,
    required this.child,
  });

  static String _formato(DateTime fecha) {
    final local = fecha.toLocal();
    String dos(int numero) => numero.toString().padLeft(2, '0');
    return '${dos(local.day)}/${dos(local.month)}/${local.year} '
        '${dos(local.hour)}:${dos(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: child),
        ValueListenableBuilder<DateTime?>(
          valueListenable: copiaLocalDesde,
          builder: (context, fecha, _) {
            if (fecha == null) return const SizedBox.shrink();
            final colores = Theme.of(context).colorScheme;
            return Material(
              color: colores.tertiaryContainer,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off, color: colores.onTertiaryContainer),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Sin conexión: mostrando datos guardados el '
                          '${_formato(fecha)}.',
                          style: TextStyle(color: colores.onTertiaryContainer),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
