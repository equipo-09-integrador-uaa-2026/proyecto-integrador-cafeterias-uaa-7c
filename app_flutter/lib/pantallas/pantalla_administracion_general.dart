import 'package:flutter/material.dart';

import '../modelos/establecimiento.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../repositorios/responsables_repositorio.dart';
import '../repositorios/responsables_repositorio_prueba.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';
import '../widgets/tarjeta_opcion.dart';
import 'pantalla_responsables_establecimiento.dart';

class PantallaAdministracionGeneral extends StatelessWidget {
  final CatalogoRepositorio repositorio;
  final ResponsablesRepositorio responsables;

  const PantallaAdministracionGeneral({
    super.key,
    required this.repositorio,
    this.responsables = const ResponsablesRepositorioPrueba(),
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administración general'),
        actions: const [BotonCuenta()],
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<List<Establecimiento>>(
          cargar: repositorio.obtenerTodosLosEstablecimientos,
          construir: (context, establecimientos) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Elige un establecimiento para ver sus responsables',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (establecimientos.isEmpty)
                const Text('No hay establecimientos registrados.')
              else
                for (final establecimiento in establecimientos)
                  TarjetaOpcion(
                    icono: Icons.storefront,
                    titulo: establecimiento.nombre,
                    alTocar: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PantallaResponsablesEstablecimiento(
                          responsables: responsables,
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
