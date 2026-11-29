import 'package:flutter/material.dart';

import '../modelos/establecimiento.dart';
import '../modelos/producto.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/tarjeta_producto.dart';
import 'pantalla_formulario_producto.dart';

class PantallaProductosResponsable extends StatelessWidget {
  final CatalogoRepositorio repositorio;
  final Establecimiento establecimiento;

  const PantallaProductosResponsable({
    super.key,
    required this.repositorio,
    required this.establecimiento,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Productos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PantallaFormularioProducto(
              idEstablecimiento: establecimiento.idEstablecimiento,
              nombreEstablecimiento: establecimiento.nombre,
            ),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Agregar producto'),
      ),
      body: CargaAsincrona<List<Producto>>(
        cargar: () => repositorio.obtenerProductos(
          idCampus: establecimiento.idCampus,
          idEstablecimiento: establecimiento.idEstablecimiento,
        ),
        construir: (context, productos) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            Text(
              'La edición y el cambio de disponibilidad estarán disponibles '
              'en la 3ª entrega.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (productos.isEmpty)
              const Center(child: Text('Aún no hay productos registrados.'))
            else
              for (final producto in productos)
                TarjetaProducto(
                  nombre: producto.nombre,
                  descripcion: producto.descripcion,
                  precio: producto.precioPesos,
                  disponible: producto.disponible,
                  ingredientes: producto.ingredientes,
                ),
          ],
        ),
      ),
    );
  }
}
