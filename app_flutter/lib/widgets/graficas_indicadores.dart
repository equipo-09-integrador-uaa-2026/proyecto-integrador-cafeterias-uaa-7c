import 'package:flutter/material.dart';

import '../modelos/indicadores.dart';

const List<String> _dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

// Gráfica de barras verticales: pedidos de cada día.
class GraficaPedidosPorDia extends StatelessWidget {
  static const double _alturaMaxima = 140;

  final List<PedidosDia> dias;

  const GraficaPedidosPorDia({super.key, required this.dias});

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final maximo = dias.fold(1, (m, d) => d.cantidad > m ? d.cantidad : m);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final dia in dias)
          Expanded(
            child: Column(
              children: [
                Text('${dia.cantidad}'),
                const SizedBox(height: 4),
                SizedBox(
                  height: _alturaMaxima,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: dia.cantidad / maximo,
                      widthFactor: 0.6,
                      child: Container(
                        decoration: BoxDecoration(
                          color: colores.primary,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_dias[dia.fecha.weekday - 1]}\n${dia.fecha.day}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// Gráfica de barras horizontales: unidades vendidas por producto.
class GraficaProductosVendidos extends StatelessWidget {
  final List<ProductoVendido> productos;

  const GraficaProductosVendidos({super.key, required this.productos});

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final maximo = productos.fold(1, (m, p) => p.unidades > m ? p.unidades : m);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final producto in productos) ...[
          Text(producto.nombre),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: producto.unidades / maximo,
                    child: Container(
                      height: 20,
                      decoration: BoxDecoration(
                        color: colores.tertiary,
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text('${producto.unidades}'),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
