import 'package:flutter/material.dart';

import '../modelos/establecimiento.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/tarjeta_opcion.dart';
import '../widgets/contenido_centrado.dart';
import 'pantalla_foro.dart';
import 'pantalla_indicadores.dart';
import 'pantalla_pedidos_recibidos.dart';
import 'pantalla_productos_responsable.dart';
import '../repositorios/administracion_repositorio.dart';
import '../repositorios/administracion_repositorio_prueba.dart';
import '../repositorios/indicadores_repositorio.dart';
import '../repositorios/indicadores_repositorio_prueba.dart';
import '../repositorios/pedidos_establecimiento_repositorio.dart';
import '../repositorios/pedidos_establecimiento_repositorio_prueba.dart';

class PantallaPanelResponsable extends StatelessWidget {
  final CatalogoRepositorio repositorio;
  final AdministracionRepositorio administracion;
  final IndicadoresRepositorio indicadores;
  final PedidosEstablecimientoRepositorio pedidosRecibidos;
  final Establecimiento establecimiento;

  const PantallaPanelResponsable({
    super.key,
    required this.repositorio,
    required this.establecimiento,
    this.administracion = const AdministracionRepositorioPrueba(),
    this.indicadores = const IndicadoresRepositorioPrueba(),
    this.pedidosRecibidos = const PedidosEstablecimientoRepositorioPrueba(),
  });

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel del responsable'),
        actions: const [BotonCuenta()],
      ),
      body: ContenidoCentrado(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(establecimiento.nombre, style: textos.headlineSmall),
            const SizedBox(height: 12),
            TarjetaOpcion(
              icono: Icons.restaurant_menu,
              titulo: 'Productos',
              subtitulo: 'Menú, disponibilidad y alta de productos',
              alTocar: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PantallaProductosResponsable(
                    repositorio: repositorio,
                    administracion: administracion,
                    establecimiento: establecimiento,
                  ),
                ),
              ),
            ),
            TarjetaOpcion(
              icono: Icons.receipt_long,
              titulo: 'Pedidos recibidos',
              subtitulo: 'Consultar pedidos y actualizar su estado',
              alTocar: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PantallaPedidosRecibidos(
                    pedidos: pedidosRecibidos,
                    establecimiento: establecimiento,
                  ),
                ),
              ),
            ),
            TarjetaOpcion(
              icono: Icons.forum_outlined,
              titulo: 'Preguntas del establecimiento',
              subtitulo: 'Consultar las preguntas de los clientes',
              alTocar: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PantallaForo(
                    titulo: 'Preguntas: ${establecimiento.nombre}',
                    descripcion:
                        'Preguntas de los clientes de este '
                        'establecimiento.',
                    idEstablecimiento: establecimiento.idEstablecimiento,
                  ),
                ),
              ),
            ),
            TarjetaOpcion(
              icono: Icons.bar_chart,
              titulo: 'Indicadores',
              subtitulo: 'Pedidos por día y productos más vendidos',
              alTocar: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PantallaIndicadores(
                    indicadores: indicadores,
                    establecimiento: establecimiento,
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
