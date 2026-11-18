import 'package:flutter/material.dart';

import '../repositorios/catalogo_repositorio.dart';
import '../widgets/tarjeta_opcion.dart';
import 'pantalla_cafeterias.dart';

import 'pantalla_foro.dart';

class PantallaInicio extends StatelessWidget {
  final CatalogoRepositorio repositorio;

  const PantallaInicio({super.key, required this.repositorio});

  @override
  Widget build(BuildContext context) {
    final listaCampus = repositorio.obtenerCampus();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cafeterías UAA'),
        actions: [
          IconButton(
            tooltip: 'Foro general',
            icon: const Icon(Icons.forum_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PantallaForo(
                  titulo: 'Foro general',
                  descripcion: 'Preguntas sobre todas las cafeterías.',
                  preguntas: repositorio.obtenerPreguntasGlobales(),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Elige un campus',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          for (final campus in listaCampus)
            TarjetaOpcion(
              icono: Icons.location_city,
              titulo: 'Campus ${campus.nombre}',
              alTocar: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PantallaCafeterias(
                    repositorio: repositorio,
                    campus: campus,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
