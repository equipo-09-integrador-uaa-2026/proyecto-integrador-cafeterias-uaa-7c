import 'package:flutter/material.dart';

import '../modelos/establecimiento.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../repositorios/analisis_catalogo_repositorio.dart';
import '../repositorios/analisis_catalogo_repositorio_prueba.dart';
import '../repositorios/indicadores_repositorio.dart';
import '../repositorios/indicadores_repositorio_prueba.dart';
import '../repositorios/responsables_repositorio.dart';
import '../repositorios/responsables_repositorio_prueba.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';
import 'pantalla_indicadores.dart';
import 'pantalla_analisis_catalogo.dart';
import 'pantalla_responsables_establecimiento.dart';

class PantallaAdministracionGeneral extends StatelessWidget {
  final CatalogoRepositorio repositorio;
  final ResponsablesRepositorio responsables;
  final IndicadoresRepositorio indicadores;
  final AnalisisCatalogoRepositorio analisisCatalogo;

  const PantallaAdministracionGeneral({
    super.key,
    required this.repositorio,
    this.responsables = const ResponsablesRepositorioPrueba(),
    this.indicadores = const IndicadoresRepositorioPrueba(),
    this.analisisCatalogo = const AnalisisCatalogoRepositorioPrueba(),
  });

  void _abrir(BuildContext context, Widget pantalla) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => pantalla));
  }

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
              Card(
                child: ListTile(
                  leading: const Icon(Icons.analytics_outlined),
                  title: const Text('Análisis del catálogo'),
                  subtitle: const Text(
                    'Establecimientos, disponibilidad y precios por campus',
                  ),
                  onTap: () => _abrir(
                    context,
                    PantallaAnalisisCatalogo(repositorio: analisisCatalogo),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Establecimientos',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              const Text(
                'Toca un establecimiento para ver y asignar sus responsables, '
                'o el ícono de gráfica para consultar sus indicadores.',
              ),
              const SizedBox(height: 12),
              if (establecimientos.isEmpty)
                const Text('No hay establecimientos registrados.')
              else
                for (final establecimiento in establecimientos)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.storefront),
                      title: Text(establecimiento.nombre),
                      onTap: () => _abrir(
                        context,
                        PantallaResponsablesEstablecimiento(
                          responsables: responsables,
                          establecimiento: establecimiento,
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: 'Indicadores de ${establecimiento.nombre}',
                        icon: const Icon(Icons.bar_chart),
                        onPressed: () => _abrir(
                          context,
                          PantallaIndicadores(
                            indicadores: indicadores,
                            establecimiento: establecimiento,
                          ),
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
