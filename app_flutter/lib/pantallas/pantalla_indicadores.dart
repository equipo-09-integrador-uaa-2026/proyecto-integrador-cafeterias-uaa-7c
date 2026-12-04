import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../modelos/establecimiento.dart';
import '../modelos/indicadores.dart';
import '../repositorios/error_datos.dart';
import '../repositorios/indicadores_repositorio.dart';
import '../repositorios/indicadores_repositorio_prueba.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';
import '../widgets/graficas_indicadores.dart';

class PantallaIndicadores extends StatefulWidget {
  final IndicadoresRepositorio indicadores;
  final Establecimiento establecimiento;

  const PantallaIndicadores({
    super.key,
    required this.establecimiento,
    this.indicadores = const IndicadoresRepositorioPrueba(),
  });

  @override
  State<PantallaIndicadores> createState() => _PantallaIndicadoresState();
}

class _PantallaIndicadoresState extends State<PantallaIndicadores> {
  // Al cambiar este número, los indicadores se vuelven a consultar.
  int _version = 0;

  static String _fecha(DateTime fecha) =>
      '${fecha.day.toString().padLeft(2, '0')}/'
      '${fecha.month.toString().padLeft(2, '0')}';

  Future<Indicadores> _cargar(String? token) async {
    if (token == null) {
      throw const ErrorDatos('Tu sesión expiró. Vuelve a iniciar sesión.');
    }
    return widget.indicadores.obtenerIndicadores(
      token: token,
      idEstablecimiento: widget.establecimiento.idEstablecimiento,
    );
  }

  Widget _seccion(BuildContext context, String titulo, Widget contenido) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            contenido,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final token = ProveedorSesion.deOpcional(context)?.token;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Indicadores'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _version++),
          ),
          const BotonCuenta(),
        ],
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<Indicadores>(
          key: ValueKey(_version),
          cargar: () => _cargar(token),
          construir: (context, datos) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                widget.establecimiento.nombre,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Del ${_fecha(datos.desde)} al ${_fecha(datos.hasta)} · '
                '${datos.totalPedidos} pedidos en total',
              ),
              const SizedBox(height: 12),
              _seccion(
                context,
                'Pedidos por día',
                datos.totalPedidos == 0
                    ? const Text('No hubo pedidos en los últimos 7 días.')
                    : GraficaPedidosPorDia(dias: datos.pedidosPorDia),
              ),
              const SizedBox(height: 12),
              _seccion(
                context,
                'Productos más vendidos',
                datos.productosMasVendidos.isEmpty
                    ? const Text(
                        'Aún no hay pedidos entregados en este periodo.',
                      )
                    : GraficaProductosVendidos(
                        productos: datos.productosMasVendidos,
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                'Los productos más vendidos cuentan solo pedidos entregados.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
