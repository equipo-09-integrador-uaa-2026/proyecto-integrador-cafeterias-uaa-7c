import 'package:flutter/material.dart';

import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../modelos/producto.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../widgets/boton_carrito.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';
import '../widgets/tarjeta_producto.dart';
import 'pantalla_detalle_producto.dart';
import 'pantalla_foro.dart';

class PantallaMenu extends StatelessWidget {
  final CatalogoRepositorio repositorio;
  final Campus campus;
  final Cafeteria cafeteria;
  final Establecimiento establecimiento;

  const PantallaMenu({
    super.key,
    required this.repositorio,
    required this.campus,
    required this.cafeteria,
    required this.establecimiento,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(establecimiento.nombre),
        actions: [
          IconButton(
            tooltip: 'Preguntas del establecimiento',
            icon: const Icon(Icons.forum_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PantallaForo(
                  titulo: 'Preguntas: ${establecimiento.nombre}',
                  descripcion:
                      '${campus.nombre} › '
                      '${cafeteria.nombre} › ${establecimiento.nombre}',
                  idEstablecimiento: establecimiento.idEstablecimiento,
                ),
              ),
            ),
          ),
          const BotonCarrito(),
          const BotonCuenta(),
        ],
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<List<Producto>>(
          cargar: () => repositorio.obtenerProductos(
            idCampus: establecimiento.idCampus,
            idEstablecimiento: establecimiento.idEstablecimiento,
          ),
          construir: (context, productos) => productos.isEmpty
              ? const Center(
                  child: Text('Este establecimiento aún no tiene productos.'),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      '${campus.nombre} › ${cafeteria.nombre} › '
                      '${establecimiento.nombre}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text('Menú', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    for (final producto in productos)
                      TarjetaProducto(
                        nombre: producto.nombre,
                        descripcion: producto.descripcion,
                        precio: producto.precioPesos,
                        disponible: producto.disponible,
                        ingredientes: producto.ingredientes,
                        imagenUrl: producto.imagenUrlCompleta,
                        alTocar: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PantallaDetalleProducto(
                              producto: producto,
                              campus: campus,
                              cafeteria: cafeteria,
                              establecimiento: establecimiento,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}
