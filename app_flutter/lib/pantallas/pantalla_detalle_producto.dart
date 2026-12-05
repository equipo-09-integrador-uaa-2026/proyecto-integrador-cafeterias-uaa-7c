import 'package:flutter/material.dart';

import '../estado/carrito.dart';
import '../estado/proveedor_carrito.dart';
import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../modelos/producto.dart';
import '../tema/tema_app.dart';
import '../widgets/boton_carrito.dart';
import '../widgets/boton_cuenta.dart';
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
  // A partir de este ancho, la foto y la información van en dos columnas.
  static const double _anchoDosColumnas = 720;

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

  // Foto del producto; si no tiene o no carga, se muestra un ícono.
  Widget _foto(ColorScheme colores) {
    final foto = widget.producto.imagenUrlCompleta;
    final sinFoto = Container(
      color: TemaApp.cremaOscuro,
      alignment: Alignment.center,
      child: Icon(Icons.fastfood, size: 72, color: colores.onSurfaceVariant),
    );
    if (foto == null) return sinFoto;
    return Image.network(
      foto,
      fit: BoxFit.cover,
      errorBuilder: (context, error, pila) => sinFoto,
    );
  }

  // Ruta, nombre, precio, disponibilidad, descripción, alérgenos e ingredientes.
  List<Widget> _informacion(
    TextTheme textos,
    ColorScheme colores, {
    required double tamanoNombre,
  }) {
    final producto = widget.producto;
    return [
      Text(
        '${widget.campus.nombre} › ${widget.cafeteria.nombre} › '
        '${widget.establecimiento.nombre}',
        style: textos.bodyMedium?.copyWith(color: colores.onSurfaceVariant),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: Text(
              producto.nombre,
              style: textos.headlineMedium?.copyWith(fontSize: tamanoNombre),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: producto.disponible ? TemaApp.naranja : TemaApp.borde,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '\$${producto.precioPesos.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: TemaApp.textoSobreNaranja,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: EtiquetaDisponibilidad(disponible: producto.disponible),
      ),
      const SizedBox(height: 20),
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
        for (final ingrediente in producto.ingredientes) Text('• $ingrediente'),
    ];
  }

  // Cantidad y botón para agregar al carrito.
  Widget _acciones() {
    return Row(
      children: [
        SelectorCantidad(
          cantidad: _cantidad,
          maximo: Carrito.maximoPorProducto,
          alCambiar: (valor) => setState(() => _cantidad = valor),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: FilledButton.icon(
            onPressed: widget.producto.disponible ? _agregarAlCarrito : null,
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Agregar al carrito'),
          ),
        ),
      ],
    );
  }

  // Computadora y ventanas anchas: foto a la izquierda e información a la derecha.
  Widget _vistaAncha(TextTheme textos, ColorScheme colores) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.producto.nombre),
        actions: const [BotonCarrito(), BotonCuenta()],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: SingleChildScrollView(
            key: const ValueKey('detalle-dos-columnas'),
            padding: const EdgeInsets.all(32),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: _foto(colores),
                    ),
                  ),
                ),
                const SizedBox(width: 48),
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ..._informacion(textos, colores, tamanoNombre: 36),
                      const SizedBox(height: 24),
                      _acciones(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Celular y ventanas angostas: foto de portada y el contenido encima.
  Widget _vistaAngosta(TextTheme textos, ColorScheme colores) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: BackButton(
            style: IconButton.styleFrom(backgroundColor: Colors.white),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [BotonCarrito(), BotonCuenta()],
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SizedBox(height: 320, child: _foto(colores)),
          Transform.translate(
            offset: const Offset(0, -28),
            child: Container(
              decoration: BoxDecoration(
                color: colores.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _informacion(textos, colores, tamanoNombre: 30),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(padding: const EdgeInsets.all(16), child: _acciones()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;
    final ancho = MediaQuery.sizeOf(context).width;

    if (ancho >= _anchoDosColumnas) {
      return _vistaAncha(textos, colores);
    }
    return _vistaAngosta(textos, colores);
  }
}
