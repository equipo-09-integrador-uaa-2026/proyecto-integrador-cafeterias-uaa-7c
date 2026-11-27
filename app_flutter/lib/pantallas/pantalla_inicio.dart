import 'package:flutter/material.dart';

import '../modelos/campus.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/tarjeta_opcion.dart';
import 'pantalla_cafeterias.dart';
import 'pantalla_foro.dart';
import 'pantalla_panel_responsable.dart';

class PantallaInicio extends StatelessWidget {
  final CatalogoRepositorio repositorio;

  const PantallaInicio({super.key, required this.repositorio});

  Future<void> _abrirPanel(BuildContext context) async {
    try {
      // Prototipo: establecimiento de demostración hasta tener
      // inicio de sesión y roles (FL-30).
      final establecimientos = await repositorio.obtenerEstablecimientos('100');
      if (!context.mounted || establecimientos.isEmpty) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PantallaPanelResponsable(
            repositorio: repositorio,
            establecimiento: establecimientos.first,
          ),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo abrir el panel. Inténtalo de nuevo.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  cargarPreguntas: repositorio.obtenerPreguntasGlobales,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Panel del responsable',
            icon: const Icon(Icons.admin_panel_settings_outlined),
            onPressed: () => _abrirPanel(context),
          ),
        ],
      ),
      body: CargaAsincrona<List<Campus>>(
        cargar: repositorio.obtenerCampus,
        construir: (context, listaCampus) => ListView(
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
      ),
    );
  }
}
