import 'package:flutter/material.dart';

import '../tema/tema_app.dart';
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
      color: disponible ? null : const Color(0xFFF7F1EA),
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
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    imagenUrl!,
                    width: 76,
                    height: 76,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, pila) => Container(
                      width: 76,
                      height: 76,
                      color: TemaApp.cremaOscuro,
                      child: const Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            nombre,
                            style: textos.titleMedium?.copyWith(fontSize: 19),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: disponible ? TemaApp.naranja : TemaApp.borde,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '\$${precio.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: TemaApp.textoSobreNaranja,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      descripcion,
                      style: textos.bodyMedium?.copyWith(
                        color: colores.onSurfaceVariant,
                      ),
                    ),
                    if (ingredientes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Ingredientes: ${ingredientes.join(', ')}',
                        style: textos.bodySmall?.copyWith(
                          color: colores.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    EtiquetaDisponibilidad(disponible: disponible),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
