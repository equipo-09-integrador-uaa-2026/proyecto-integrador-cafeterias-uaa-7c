import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../estado/rol_sesion.dart';
import '../estado/sesion.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../repositorios/administracion_repositorio.dart';
import '../repositorios/administracion_repositorio_prueba.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../repositorios/analisis_catalogo_repositorio.dart';
import '../repositorios/analisis_catalogo_repositorio_prueba.dart';
import '../repositorios/indicadores_repositorio.dart';
import '../repositorios/indicadores_repositorio_prueba.dart';
import '../repositorios/pedidos_establecimiento_repositorio.dart';
import '../repositorios/pedidos_establecimiento_repositorio_prueba.dart';
import '../repositorios/responsables_repositorio.dart';
import '../repositorios/responsables_repositorio_prueba.dart';
import '../tema/tema_app.dart';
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
  final AnalisisCatalogoRepositorio analisisCatalogo;
  final PedidosEstablecimientoRepositorio pedidosRecibidos;

  const PantallaInicio({
    super.key,
    required this.repositorio,
    this.administracion = const AdministracionRepositorioPrueba(),
    this.responsables = const ResponsablesRepositorioPrueba(),
    this.indicadores = const IndicadoresRepositorioPrueba(),
    this.analisisCatalogo = const AnalisisCatalogoRepositorioPrueba(),
    this.pedidosRecibidos = const PedidosEstablecimientoRepositorioPrueba(),
  });

  Future<void> _abrirPanel(BuildContext context, Sesion sesion) async {
    final perfil = sesion.perfil;
    if (perfil == null || perfil.establecimientos.isEmpty) return;

    try {
      final establecimientos = await Future.wait([
        for (final id in perfil.establecimientos)
          repositorio.obtenerEstablecimiento(id),
      ]);
      if (!context.mounted) return;

      // Con un solo establecimiento se abre directo; con varios, se elige.
      final establecimiento = establecimientos.length == 1
          ? establecimientos.first
          : await _elegirEstablecimiento(context, establecimientos);
      if (establecimiento == null || !context.mounted) return;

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

  // Lista para elegir cuál establecimiento administrar.
  Future<Establecimiento?> _elegirEstablecimiento(
    BuildContext context,
    List<Establecimiento> establecimientos,
  ) {
    return showDialog<Establecimiento>(
      context: context,
      builder: (contexto) => SimpleDialog(
        title: const Text('Elige un establecimiento'),
        children: [
          for (final establecimiento in establecimientos)
            SimpleDialogOption(
              onPressed: () => Navigator.of(contexto).pop(establecimiento),
              child: ListTile(
                leading: const Icon(Icons.storefront_outlined),
                title: Text(establecimiento.nombre),
              ),
            ),
        ],
      ),
    );
  }

  // Saludo y accesos según el rol de la sesión.
  List<Widget> _seccionSesion(BuildContext context, Sesion sesion) {
    final rol = sesion.rol ?? RolSesion.usuario;
    final textos = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;

    return [
      Text('Hola, ${sesion.usuario}', style: textos.headlineMedium),
      const SizedBox(height: 6),
      Row(
        children: [
          Icon(rol.icono, size: 18, color: colores.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Sesión iniciada como ${sesion.usuario} · ${rol.nombre}',
              style: textos.bodyMedium?.copyWith(
                color: colores.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      if (sesion.esAdminGeneral)
        _TarjetaDestacada(
          titulo: 'Administración general',
          etiquetas: const ['Responsables', 'Indicadores'],
          alTocar: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PantallaAdministracionGeneral(
                repositorio: repositorio,
                responsables: responsables,
                indicadores: indicadores,
                analisisCatalogo: analisisCatalogo,
              ),
            ),
          ),
        ),
      if (sesion.puedeAdministrar)
        _TarjetaDestacada(
          titulo: 'Panel del responsable',
          etiquetas: const ['Productos', 'Pedidos', 'Indicadores'],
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
                style: Theme.of(context).textTheme.headlineSmall,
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

// Tarjeta naranja para los accesos principales de cada rol.
class _TarjetaDestacada extends StatelessWidget {
  final String titulo;
  final List<String> etiquetas;
  final VoidCallback alTocar;

  const _TarjetaDestacada({
    required this.titulo,
    required this.etiquetas,
    required this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: TemaApp.naranja,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        titulo,
                        style: textos.titleLarge?.copyWith(
                          color: TemaApp.textoSobreNaranja,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward,
                      color: TemaApp.textoSobreNaranja,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final etiqueta in etiquetas)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: TemaApp.crema,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          etiqueta,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: TemaApp.textoSobreNaranja,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
