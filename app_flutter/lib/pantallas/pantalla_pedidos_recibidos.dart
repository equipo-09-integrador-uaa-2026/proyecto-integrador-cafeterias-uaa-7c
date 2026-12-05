import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../modelos/establecimiento.dart';
import '../modelos/pedido.dart';
import '../modelos/pedido_recibido.dart';
import '../repositorios/error_datos.dart';
import '../repositorios/pedidos_establecimiento_repositorio.dart';
import '../repositorios/pedidos_establecimiento_repositorio_prueba.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';

class PantallaPedidosRecibidos extends StatefulWidget {
  final PedidosEstablecimientoRepositorio pedidos;
  final Establecimiento establecimiento;

  const PantallaPedidosRecibidos({
    super.key,
    required this.establecimiento,
    this.pedidos = const PedidosEstablecimientoRepositorioPrueba(),
  });

  @override
  State<PantallaPedidosRecibidos> createState() =>
      _PantallaPedidosRecibidosState();
}

class _PantallaPedidosRecibidosState extends State<PantallaPedidosRecibidos> {
  // Texto del botón para pasar a cada estado.
  static const Map<String, String> _acciones = {
    'ACEPTADO': 'Aceptar',
    'EN_PREPARACION': 'Empezar a preparar',
    'LISTO_PARA_RECOGER': 'Listo para recoger',
    'ENTREGADO': 'Marcar entregado',
    'CANCELADO': 'Cancelar',
    'NO_RECOGIDO': 'No recogido',
  };

  // Estados que terminan el pedido sin entregarlo: piden confirmación.
  static const Set<String> _requierenConfirmacion = {
    'CANCELADO',
    'NO_RECOGIDO',
  };

  // Al cambiar este número, la lista se vuelve a pedir.
  int _version = 0;

  // Pedidos cuyo cambio de estado se está enviando.
  final Set<String> _cambiando = {};

  void _recargar() => setState(() => _version++);

  static String _fecha(DateTime fecha) {
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${dos(fecha.day)}/${dos(fecha.month)} '
        '${dos(fecha.hour)}:${dos(fecha.minute)}';
  }

  static String _total(int centavos) =>
      '\$${(centavos / 100).toStringAsFixed(2)}';

  Future<List<PedidoRecibido>> _cargar(String? token) async {
    if (token == null) {
      throw const ErrorDatos('Tu sesión expiró. Vuelve a iniciar sesión.');
    }
    return widget.pedidos.obtenerPedidos(
      token: token,
      idEstablecimiento: widget.establecimiento.idEstablecimiento,
    );
  }

  Future<bool> _confirmar(String estado) async {
    final respuesta = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: Text('${_acciones[estado]} pedido'),
        content: Text(
          'El pedido quedará como "${convertirEstado(estado)}" y ya no se '
          'podrá cambiar. ¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    return respuesta == true;
  }

  Future<void> _cambiar(PedidoRecibido pedido, String estado) async {
    if (_requierenConfirmacion.contains(estado) && !await _confirmar(estado)) {
      return;
    }
    if (!mounted) return;

    final mensajero = ScaffoldMessenger.of(context);
    final token = ProveedorSesion.deOpcional(context)?.token;
    if (token == null) {
      mensajero.showSnackBar(
        const SnackBar(
          content: Text('Tu sesión expiró. Vuelve a iniciar sesión.'),
        ),
      );
      return;
    }

    setState(() => _cambiando.add(pedido.idPedido));
    try {
      await widget.pedidos.cambiarEstado(
        token: token,
        idPedido: pedido.idPedido,
        estado: estado,
      );
      mensajero.showSnackBar(
        SnackBar(
          content: Text('Pedido actualizado: ${convertirEstado(estado)}.'),
        ),
      );
      if (mounted) _recargar();
    } on ErrorDatos catch (error) {
      mensajero.showSnackBar(SnackBar(content: Text(error.mensaje)));
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(content: Text('No se pudo actualizar el pedido.')),
      );
    } finally {
      if (mounted) setState(() => _cambiando.remove(pedido.idPedido));
    }
  }

  Widget _tarjeta(PedidoRecibido pedido) {
    final textos = Theme.of(context).textTheme;
    final ocupado = _cambiando.contains(pedido.idPedido);
    final colores = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pedido del ${_fecha(pedido.fechaHora)}',
                    style: textos.titleMedium,
                  ),
                ),
                Chip(label: Text(pedido.estadoLegible)),
              ],
            ),
            if (pedido.nombreCliente.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 18,
                    color: colores.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      pedido.nombreCliente,
                      style: textos.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            for (final producto in pedido.productos) ...[
              Text('${producto.cantidad} × ${producto.nombre}'),
              if (producto.comentario != null)
                Padding(
                  padding: const EdgeInsets.only(left: 16, bottom: 4),
                  child: Text(
                    'Nota: ${producto.comentario}',
                    style: textos.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: colores.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 4),
            Text('Total: ${_total(pedido.totalCentavos)}'),
            if (pedido.transiciones.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final estado in pedido.transiciones)
                    _requierenConfirmacion.contains(estado)
                        ? OutlinedButton(
                            onPressed: ocupado
                                ? null
                                : () => _cambiar(pedido, estado),
                            child: Text(_acciones[estado] ?? estado),
                          )
                        : FilledButton(
                            onPressed: ocupado
                                ? null
                                : () => _cambiar(pedido, estado),
                            child: Text(_acciones[estado] ?? estado),
                          ),
                ],
              ),
            ],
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
        title: const Text('Pedidos recibidos'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _recargar,
          ),
          const BotonCuenta(),
        ],
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<List<PedidoRecibido>>(
          key: ValueKey(_version),
          cargar: () => _cargar(token),
          construir: (context, pedidos) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                widget.establecimiento.nombre,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (pedidos.isEmpty)
                const Text('Aún no hay pedidos para este establecimiento.')
              else
                for (final pedido in pedidos) _tarjeta(pedido),
            ],
          ),
        ),
      ),
    );
  }
}
