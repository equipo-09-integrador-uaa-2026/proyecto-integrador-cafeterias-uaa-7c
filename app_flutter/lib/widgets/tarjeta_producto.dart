import 'package:flutter/material.dart';

import 'etiqueta_disponibilidad.dart';

class TarjetaProducto extends StatelessWidget {
  final String nombre;
  final String descripcion;
  final double precio;
  final bool disponible;
  final List<String> ingredientes;
  final String? imagenUrl;
  final VoidCallback? alTocar;

  const TarjetaProducto({
    super.key,
    required this.nombre,
    required this.descripcion,
    required this.precio,
    required this.disponible,
    this.ingredientes = const [],
    this.imagenUrl,
    this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (imagenUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    imagenUrl!,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, pila) => const SizedBox(
                      width: 72,
                      height: 72,
                      child: Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nombre, style: textos.titleMedium),
                    const SizedBox(height: 4),
                    Text(descripcion, style: textos.bodyMedium),
                    if (ingredientes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Ingredientes: ${ingredientes.join(', ')}',
                        style: textos.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    EtiquetaDisponibilidad(disponible: disponible),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '\$${precio.toStringAsFixed(2)}',
                style: textos.titleMedium?.copyWith(color: colores.tertiary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
