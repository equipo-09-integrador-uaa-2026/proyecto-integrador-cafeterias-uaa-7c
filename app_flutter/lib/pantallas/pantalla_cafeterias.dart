import 'package:flutter/material.dart';

import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';
import '../widgets/tarjeta_opcion.dart';
import 'pantalla_establecimientos.dart';

class PantallaCafeterias extends StatelessWidget {
  final CatalogoRepositorio repositorio;
  final Campus campus;

  const PantallaCafeterias({
    super.key,
    required this.repositorio,
    required this.campus,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(campus.nombre),
        actions: const [BotonCuenta()],
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<List<Cafeteria>>(
          cargar: () => repositorio.obtenerCafeterias(campus.idCampus),
          construir: (context, cafeterias) => cafeterias.isEmpty
              ? const Center(child: Text('No hay cafeterías registradas.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Elige una cafetería',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    for (final cafeteria in cafeterias)
                      TarjetaOpcion(
                        icono: Icons.local_cafe,
                        titulo: cafeteria.nombre,
                        alTocar: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PantallaEstablecimientos(
                              repositorio: repositorio,
                              campus: campus,
                              cafeteria: cafeteria,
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
