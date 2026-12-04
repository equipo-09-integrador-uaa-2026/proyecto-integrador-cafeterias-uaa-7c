import 'package:flutter/material.dart';

import '../modelos/establecimiento.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/tarjeta_opcion.dart';
import '../widgets/contenido_centrado.dart';
import 'pantalla_foro.dart';
import 'pantalla_indicadores.dart';
import 'pantalla_productos_responsable.dart';
import '../repositorios/administracion_repositorio.dart';
import '../repositorios/administracion_repositorio_prueba.dart';
import '../repositorios/indicadores_repositorio.dart';
import '../repositorios/indicadores_repositorio_prueba.dart';

class PantallaPanelResponsable extends StatelessWidget {
  final CatalogoRepositorio repositorio;
  final AdministracionRepositorio administracion;
  final IndicadoresRepositorio indicadores;
  final Establecimiento establecimiento;

  const PantallaPanelResponsable({
    super.key,
    required this.repositorio,
    required this.establecimiento,
    this.administracion = const AdministracionRepositorioPrueba(),
    this.indicadores = const IndicadoresRepositorioPrueba(),
  });

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;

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
            const SizedBox(height: 8),
            Card(
              color: colores.secondaryContainer,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Prototipo con un establecimiento de demostración. En la 3ª '
                  'entrega el panel se mostrará según el rol del usuario que '
                  'inicie sesión.',
                ),
              ),
            ),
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
            const TarjetaOpcion(
              icono: Icons.receipt_long,
              titulo: 'Pedidos recibidos',
              subtitulo: 'Disponible al conectar la API (3ª entrega)',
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
