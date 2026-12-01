import '../estado/carrito.dart';
import '../modelos/pedido.dart';
import 'pedidos_repositorio.dart';

// Se usa cuando la app corre sin API. Acepta el pedido sin guardarlo.
class PedidosRepositorioPrueba implements PedidosRepositorio {
  const PedidosRepositorioPrueba();

  @override
  Future<PedidoCreado> registrarPedido({
    required String token,
    required String idEstablecimiento,
    required List<ArticuloCarrito> articulos,
  }) async {
    final total = articulos.fold(
      0,
      (suma, articulo) => suma + articulo.subtotalCentavos,
    );
    return PedidoCreado(
      idPedido: 'pedido-prueba',
      estado: 'PENDIENTE',
      totalCentavos: total,
    );
  }

  @override
  Future<List<ResumenPedido>> obtenerMisPedidos(String token) async => [];
}
