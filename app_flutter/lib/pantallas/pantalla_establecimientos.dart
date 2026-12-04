import 'package:flutter/material.dart';

import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';
import '../widgets/tarjeta_opcion.dart';
import 'pantalla_menu.dart';

class PantallaEstablecimientos extends StatelessWidget {
  final CatalogoRepositorio repositorio;
  final Campus campus;
  final Cafeteria cafeteria;

  const PantallaEstablecimientos({
    super.key,
    required this.repositorio,
    required this.campus,
    required this.cafeteria,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(cafeteria.nombre),
        actions: const [BotonCuenta()],
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<List<Establecimiento>>(
          cargar: () =>
              repositorio.obtenerEstablecimientos(cafeteria.idCafeteria),
          construir: (context, establecimientos) => establecimientos.isEmpty
              ? const Center(
                  child: Text('No hay establecimientos registrados.'),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      '${campus.nombre} › ${cafeteria.nombre}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Elige un establecimiento',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    for (final establecimiento in establecimientos)
                      TarjetaOpcion(
                        icono: Icons.storefront,
                        titulo: establecimiento.nombre,
                        alTocar: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PantallaMenu(
                              repositorio: repositorio,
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
