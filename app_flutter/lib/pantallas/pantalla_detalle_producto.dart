import 'package:flutter/material.dart';

import '../estado/carrito.dart';
import '../estado/proveedor_carrito.dart';
import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../modelos/producto.dart';
import '../widgets/boton_carrito.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/contenido_centrado.dart';
import '../widgets/etiqueta_disponibilidad.dart';
import '../widgets/selector_cantidad.dart';

class PantallaDetalleProducto extends StatefulWidget {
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
  State<PantallaDetalleProducto> createState() =>
      _PantallaDetalleProductoState();
}

class _PantallaDetalleProductoState extends State<PantallaDetalleProducto> {
  int _cantidad = 1;

  Future<void> _agregarAlCarrito() async {
    final carrito = ProveedorCarrito.de(context);
    final mensajero = ScaffoldMessenger.of(context);
    final producto = widget.producto;

    if (!carrito.esDelMismoEstablecimiento(producto)) {
      final vaciar = await showDialog<bool>(
        context: context,
        builder: (contextoDialogo) => AlertDialog(
          title: const Text('Carrito de otro establecimiento'),
          content: const Text(
            'Cada pedido solo puede incluir productos de un establecimiento. '
            '¿Quieres vaciar tu carrito y agregar este producto?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(contextoDialogo).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(contextoDialogo).pop(true),
              child: const Text('Vaciar y agregar'),
            ),
          ],
        ),
      );
      if (vaciar != true) return;
      carrito.vaciar();
    }

    carrito.agregar(producto, _cantidad);
    mensajero.showSnackBar(
      SnackBar(
        content: Text('Agregaste $_cantidad × ${producto.nombre} al carrito.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final producto = widget.producto;
    final textos = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(producto.nombre),
        actions: const [BotonCarrito(), BotonCuenta()],
      ),
      body: ContenidoCentrado(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${widget.campus.nombre} › ${widget.cafeteria.nombre} › '
              '${widget.establecimiento.nombre}',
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
                  style: textos.headlineSmall?.copyWith(
                    color: colores.tertiary,
                  ),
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
            if (producto.alergenos.isNotEmpty) ...[
              Text('Alérgenos', style: textos.titleMedium),
              const SizedBox(height: 4),
              Text(producto.alergenos),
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
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SelectorCantidad(
                cantidad: _cantidad,
                maximo: Carrito.maximoPorProducto,
                alCambiar: (valor) => setState(() => _cantidad = valor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton.icon(
                  onPressed: producto.disponible ? _agregarAlCarrito : null,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Agregar al carrito'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
