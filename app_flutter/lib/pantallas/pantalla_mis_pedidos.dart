import 'package:flutter/material.dart';

import '../estado/proveedor_pedidos.dart';
import '../estado/proveedor_sesion.dart';
import '../modelos/pedido.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';

class PantallaMisPedidos extends StatefulWidget {
  const PantallaMisPedidos({super.key});

  @override
  State<PantallaMisPedidos> createState() => _PantallaMisPedidosState();
}

class _PantallaMisPedidosState extends State<PantallaMisPedidos> {
  // Al cambiar este número, la lista se vuelve a pedir a la API.
  int _version = 0;

  String _formatearTotal(int centavos) =>
      '\$${(centavos / 100).toStringAsFixed(2)}';

  String _formatearFecha(DateTime fecha) {
    String dosDigitos(int numero) => numero.toString().padLeft(2, '0');
    return '${dosDigitos(fecha.day)}/${dosDigitos(fecha.month)}/${fecha.year} '
        '${dosDigitos(fecha.hour)}:${dosDigitos(fecha.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final token = ProveedorSesion.deOpcional(context)?.token;
    final repositorio = ProveedorPedidos.de(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis pedidos'),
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
        child: token == null
            ? const Center(child: Text('Inicia sesión para ver tus pedidos.'))
            : CargaAsincrona<List<ResumenPedido>>(
                key: ValueKey(_version),
                cargar: () => repositorio.obtenerMisPedidos(token),
                construir: (context, pedidos) => pedidos.isEmpty
                    ? const Center(child: Text('Aún no has hecho pedidos.'))
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          for (final pedido in pedidos)
                            Card(
                              child: ListTile(
                                leading: const Icon(Icons.receipt_long),
                                title: Text(
                                  'Pedido del ${_formatearFecha(pedido.fechaHora)}',
                                ),
                                subtitle: Text(
                                  'Estado: ${pedido.estadoLegible}',
                                ),
                                trailing: Text(
                                  _formatearTotal(pedido.totalCentavos),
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
