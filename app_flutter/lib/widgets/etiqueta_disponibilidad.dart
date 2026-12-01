import 'package:material_ui/material_ui.dart';

class EtiquetaDisponibilidad extends StatelessWidget {
  final bool disponible;

  const EtiquetaDisponibilidad({super.key, required this.disponible});

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Chip(
      avatar: Icon(disponible ? Icons.check_circle : Icons.block, size: 18),
      label: Text(disponible ? 'Disponible' : 'No disponible'),
      backgroundColor: disponible
          ? colores.primaryContainer
          : colores.errorContainer,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
