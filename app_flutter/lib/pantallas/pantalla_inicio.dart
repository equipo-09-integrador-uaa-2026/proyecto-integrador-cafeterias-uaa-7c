import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../estado/rol_sesion.dart';
import '../estado/sesion.dart';
import '../modelos/campus.dart';
import '../repositorios/administracion_repositorio.dart';
import '../repositorios/administracion_repositorio_prueba.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../repositorios/indicadores_repositorio.dart';
import '../repositorios/indicadores_repositorio_prueba.dart';
import '../repositorios/pedidos_establecimiento_repositorio.dart';
import '../repositorios/pedidos_establecimiento_repositorio_prueba.dart';
import '../repositorios/responsables_repositorio.dart';
import '../repositorios/responsables_repositorio_prueba.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';
import '../widgets/tarjeta_opcion.dart';
import 'pantalla_administracion_general.dart';
import 'pantalla_cafeterias.dart';
import 'pantalla_foro.dart';
import 'pantalla_mis_pedidos.dart';
import 'pantalla_panel_responsable.dart';

class PantallaInicio extends StatelessWidget {
  final CatalogoRepositorio repositorio;
  final AdministracionRepositorio administracion;
  final ResponsablesRepositorio responsables;
  final IndicadoresRepositorio indicadores;
  final PedidosEstablecimientoRepositorio pedidosRecibidos;

  const PantallaInicio({
    super.key,
    required this.repositorio,
    this.administracion = const AdministracionRepositorioPrueba(),
    this.responsables = const ResponsablesRepositorioPrueba(),
    this.indicadores = const IndicadoresRepositorioPrueba(),
    this.pedidosRecibidos = const PedidosEstablecimientoRepositorioPrueba(),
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
            pedidosRecibidos: pedidosRecibidos,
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

  // Saludo y accesos según el rol de la sesión.
  List<Widget> _seccionSesion(BuildContext context, Sesion sesion) {
    final rol = sesion.rol ?? RolSesion.usuario;
    final colores = Theme.of(context).colorScheme;

    return [
      Card(
        color: colores.secondaryContainer,
        child: ListTile(
          leading: Icon(rol.icono, color: colores.onSecondaryContainer),
          title: Text(
            'Sesión iniciada como ${sesion.usuario} · ${rol.nombre}',
            style: TextStyle(color: colores.onSecondaryContainer),
          ),
        ),
      ),
      const SizedBox(height: 8),
      if (sesion.esAdminGeneral)
        TarjetaOpcion(
          icono: RolSesion.administrador.icono,
          titulo: 'Administración general',
          subtitulo: 'Asignar y quitar responsables de establecimientos',
          alTocar: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PantallaAdministracionGeneral(
                repositorio: repositorio,
                responsables: responsables,
                indicadores: indicadores,
              ),
            ),
          ),
        ),
      if (sesion.puedeAdministrar)
        TarjetaOpcion(
          icono: RolSesion.responsable.icono,
          titulo: 'Panel del responsable',
          subtitulo: 'Productos, preguntas e indicadores de tu establecimiento',
          alTocar: () => _abrirPanel(context, sesion),
        ),
      const SizedBox(height: 16),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sesion = ProveedorSesion.deOpcional(context);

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
          if (sesion != null && sesion.iniciada)
            IconButton(
              tooltip: 'Mis pedidos',
              icon: const Icon(Icons.receipt_long),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PantallaMisPedidos()),
              ),
            ),
          const BotonCuenta(),
        ],
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<List<Campus>>(
          cargar: repositorio.obtenerCampus,
          construir: (context, listaCampus) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (sesion != null && sesion.iniciada)
                ..._seccionSesion(context, sesion),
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
