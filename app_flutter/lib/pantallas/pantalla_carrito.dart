import 'package:flutter/material.dart';

import '../estado/carrito.dart';
import '../estado/proveedor_carrito.dart';
import '../estado/proveedor_pedidos.dart';
import '../estado/proveedor_sesion.dart';
import '../repositorios/error_datos.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/contenido_centrado.dart';
import '../widgets/selector_cantidad.dart';
import 'pantalla_inicio_sesion.dart';

class PantallaCarrito extends StatefulWidget {
  const PantallaCarrito({super.key});

  @override
  State<PantallaCarrito> createState() => _PantallaCarritoState();
}

class _PantallaCarritoState extends State<PantallaCarrito> {
  bool _enviando = false;

  String _formatear(int centavos) => '\$${(centavos / 100).toStringAsFixed(2)}';

  Future<void> _pedirInicioSesion() async {
    final iniciar = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Inicia sesión'),
        content: const Text(
          'Para hacer un pedido necesitas iniciar sesión con tu cuenta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Iniciar sesión'),
          ),
        ],
      ),
    );

    if (iniciar == true && mounted) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const PantallaInicioSesion()));
    }
  }

  Future<void> _hacerPedido(Carrito carrito) async {
    final token = ProveedorSesion.deOpcional(context)?.token;
    if (token == null) {
      await _pedirInicioSesion();
      return;
    }

    final repositorio = ProveedorPedidos.de(context);
    final mensajero = ScaffoldMessenger.of(context);

    setState(() => _enviando = true);

    try {
      final pedido = await repositorio.registrarPedido(
        token: token,
        idEstablecimiento: carrito.articulos.first.producto.idEstablecimiento,
        articulos: carrito.articulos,
      );
      carrito.vaciar();
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (contexto) => AlertDialog(
          title: const Text('Pedido registrado'),
          content: Text(
            'Estado: ${pedido.estadoLegible}\n'
            'Total: ${_formatear(pedido.totalCentavos)}\n\n'
            'Paga en el mostrador al recoger tu pedido.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(contexto).pop(),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );
    } on ErrorDatos catch (error) {
      mensajero.showSnackBar(SnackBar(content: Text(error.mensaje)));
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(
          content: Text('No se pudo registrar el pedido. Inténtalo de nuevo.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final carrito = ProveedorCarrito.de(context);
    final textos = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Carrito'),
        actions: const [BotonCuenta()],
      ),
      body: ContenidoCentrado(
        child: carrito.estaVacio
            ? const Center(child: Text('Tu carrito está vacío.'))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final articulo in carrito.articulos)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    articulo.producto.nombre,
                                    style: textos.titleMedium,
                                  ),
                                ),
                                Text(
                                  _formatear(articulo.subtotalCentavos),
                                  style: textos.titleMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                SelectorCantidad(
                                  cantidad: articulo.cantidad,
                                  maximo: Carrito.maximoPorProducto,
                                  alCambiar: (valor) => carrito.cambiarCantidad(
                                    articulo.producto,
                                    valor,
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'Quitar del carrito',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () =>
                                      carrito.quitar(articulo.producto),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              key: ValueKey(
                                'comentario-${articulo.producto.idEstablecimiento}'
                                '-${articulo.producto.idProducto}',
                              ),
                              initialValue: articulo.comentario,
                              decoration: const InputDecoration(
                                labelText: 'Comentario (opcional)',
                                hintText: 'Ej. sin cebolla',
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (texto) => carrito.cambiarComentario(
                                articulo.producto,
                                texto,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    'Total: ${_formatear(carrito.totalCentavos)}',
                    style: textos.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'El pago se realiza en el mostrador del establecimiento. '
                    'La aplicación no cobra en línea.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _enviando ? null : () => _hacerPedido(carrito),
                    icon: const Icon(Icons.send),
                    label: Text(_enviando ? 'Enviando...' : 'Hacer pedido'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _enviando ? null : carrito.vaciar,
                    icon: const Icon(Icons.remove_shopping_cart),
                    label: const Text('Vaciar carrito'),
                  ),
                ],
              ),
      ),
    );
  }
}
