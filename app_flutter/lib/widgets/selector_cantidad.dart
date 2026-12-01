import 'package:material_ui/material_ui.dart';

class SelectorCantidad extends StatelessWidget {
  final int cantidad;
  final ValueChanged<int> alCambiar;
  final int minimo;
  final int maximo;

  const SelectorCantidad({
    super.key,
    required this.cantidad,
    required this.alCambiar,
    this.minimo = 1,
    this.maximo = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          onPressed: cantidad > minimo ? () => alCambiar(cantidad - 1) : null,
          icon: const Icon(Icons.remove),
          tooltip: 'Quitar uno',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            '$cantidad',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton.filledTonal(
          onPressed: cantidad < maximo ? () => alCambiar(cantidad + 1) : null,
          icon: const Icon(Icons.add),
          tooltip: 'Agregar uno',
        ),
      ],
    );
  }
}
