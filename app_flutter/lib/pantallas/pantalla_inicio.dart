import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../estado/sesion.dart';
import '../modelos/campus.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';
import '../widgets/tarjeta_opcion.dart';
import 'pantalla_cafeterias.dart';
import 'pantalla_foro.dart';
import 'pantalla_inicio_sesion.dart';
import 'pantalla_panel_responsable.dart';
import '../repositorios/administracion_repositorio.dart';
import '../repositorios/administracion_repositorio_prueba.dart';
import 'pantalla_mis_pedidos.dart';
import '../repositorios/responsables_repositorio.dart';
import '../repositorios/responsables_repositorio_prueba.dart';
import 'pantalla_administracion_general.dart';
import '../repositorios/indicadores_repositorio.dart';
import '../repositorios/indicadores_repositorio_prueba.dart';

class PantallaInicio extends StatelessWidget {
  final CatalogoRepositorio repositorio;
  final AdministracionRepositorio administracion;
  final ResponsablesRepositorio responsables;
  final IndicadoresRepositorio indicadores;

  const PantallaInicio({
    super.key,
    required this.repositorio,
    this.administracion = const AdministracionRepositorioPrueba(),
    this.responsables = const ResponsablesRepositorioPrueba(),
    this.indicadores = const IndicadoresRepositorioPrueba(),
  });

  Future<void> _abrirPanel(BuildContext context, Sesion sesion) async {
    final perfil = sesion.perfil;
    if (perfil == null || perfil.establecimientos.isEmpty) return;

    try {
      final establecimiento = await repositorio.obtenerEstablecimiento(
        perfil.establecimientos.first,
      );
      if (!context.mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PantallaPanelResponsable(
            repositorio: repositorio,
            administracion: administracion,
            indicadores: indicadores,
            establecimiento: establecimiento,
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
    final sesion = ProveedorSesion.deOpcional(context);
    final perfil = sesion?.perfil;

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
                ),
              ),
            ),
          ),
          if (sesion != null && sesion.esAdminGeneral)
            IconButton(
              tooltip: 'Administración general',
              icon: const Icon(Icons.manage_accounts_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PantallaAdministracionGeneral(
                    repositorio: repositorio,
                    responsables: responsables,
                  ),
                ),
              ),
            ),
          if (sesion != null && sesion.puedeAdministrar)
            IconButton(
              tooltip: 'Panel del responsable',
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: () => _abrirPanel(context, sesion),
            ),
          if (sesion != null && sesion.iniciada)
            IconButton(
              tooltip: 'Mis pedidos',
              icon: const Icon(Icons.receipt_long),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PantallaMisPedidos()),
              ),
            ),
          if (sesion != null)
            sesion.iniciada
                ? IconButton(
                    tooltip: 'Cerrar sesión',
                    icon: const Icon(Icons.logout),
                    onPressed: sesion.cerrar,
                  )
                : IconButton(
                    tooltip: 'Iniciar sesión',
                    icon: const Icon(Icons.login),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PantallaInicioSesion(),
                      ),
                    ),
                  ),
        ],
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<List<Campus>>(
          cargar: repositorio.obtenerCampus,
          construir: (context, listaCampus) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (sesion != null && sesion.iniciada) ...[
                Text(
                  perfil != null
                      ? 'Sesión iniciada como ${perfil.nombre}'
                      : 'Sesión iniciada',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
              ],
              Text(
                'Elige un campus',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final campus in listaCampus)
                TarjetaOpcion(
                  icono: Icons.location_city,
                  titulo: campus.nombre,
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
      ),
    );
  }
}
