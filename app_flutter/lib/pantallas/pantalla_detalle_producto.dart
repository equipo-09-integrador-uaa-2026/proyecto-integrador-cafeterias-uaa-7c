import 'package:flutter/material.dart';

import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../modelos/producto.dart';
import '../widgets/etiqueta_disponibilidad.dart';

class PantallaDetalleProducto extends StatelessWidget {
  final Producto producto;
  final Campus campus;
  final Cafeteria cafeteria;
  final Establecimiento establecimiento;

  const PantallaDetalleProducto({
    super.key,
    required this.producto,
    required this.campus,
    required this.cafeteria,
    required this.establecimiento,
  });

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(producto.nombre)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Campus ${campus.nombre} › ${cafeteria.nombre} › '
            '${establecimiento.nombre}',
            style: textos.bodyMedium,
          ),
          const SizedBox(height: 12),
          // Espacio reservado para la imagen del producto.
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: colores.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.fastfood,
              size: 72,
              color: colores.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(producto.nombre, style: textos.headlineSmall),
              ),
              Text(
                '\$${producto.precioPesos.toStringAsFixed(2)}',
                style: textos.headlineSmall?.copyWith(color: colores.tertiary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: EtiquetaDisponibilidad(disponible: producto.disponible),
          ),
          const SizedBox(height: 16),
          if (producto.descripcion.isNotEmpty) ...[
            Text('Descripción', style: textos.titleMedium),
            const SizedBox(height: 4),
            Text(producto.descripcion),
            const SizedBox(height: 16),
          ],
          Text('Ingredientes', style: textos.titleMedium),
          const SizedBox(height: 4),
          if (producto.ingredientes.isEmpty)
            const Text('Sin ingredientes registrados.')
          else
            for (final ingrediente in producto.ingredientes)
              Text('• $ingrediente'),
        ],
      ),
    );
  }
}
