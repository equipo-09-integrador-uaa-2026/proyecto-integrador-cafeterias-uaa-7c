import 'package:material_ui/material_ui.dart';

import '../estado/carrito.dart';
import '../estado/proveedor_carrito.dart';
import '../widgets/selector_cantidad.dart';

class PantallaCarrito extends StatelessWidget {
  const PantallaCarrito({super.key});

  String _formatear(int centavos) => '\$${(centavos / 100).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final carrito = ProveedorCarrito.de(context);
    final textos = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Carrito')),
      body: carrito.estaVacio
          ? const Center(child: Text('Tu carrito está vacío.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final articulo in carrito.articulos)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  articulo.producto.nombre,
                                  style: textos.titleMedium,
                                ),
                              ),
                              Text(
                                _formatear(articulo.subtotalCentavos),
                                style: textos.titleMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              SelectorCantidad(
                                cantidad: articulo.cantidad,
                                maximo: Carrito.maximoPorProducto,
                                alCambiar: (valor) => carrito.cambiarCantidad(
                                  articulo.producto,
                                  valor,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Quitar del carrito',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    carrito.quitar(articulo.producto),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: ValueKey(
                              'comentario-${articulo.producto.idEstablecimiento}'
                              '-${articulo.producto.idProducto}',
                            ),
                            initialValue: articulo.comentario,
                            decoration: const InputDecoration(
                              labelText: 'Comentario (opcional)',
                              hintText: 'Ej. sin cebolla',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (texto) => carrito.cambiarComentario(
                              articulo.producto,
                              texto,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  'Total: ${_formatear(carrito.totalCentavos)}',
                  style: textos.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'El pago se realiza en el mostrador del establecimiento. '
                  'La aplicación no cobra en línea.',
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: carrito.vaciar,
                  icon: const Icon(Icons.remove_shopping_cart),
                  label: const Text('Vaciar carrito'),
                ),
              ],
            ),
    );
  }
}
