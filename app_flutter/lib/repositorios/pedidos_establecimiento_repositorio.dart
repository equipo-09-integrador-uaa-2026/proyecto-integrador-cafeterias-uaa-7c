import '../modelos/pedido_recibido.dart';

// Pedidos que recibe un establecimiento, para su responsable.
abstract class PedidosEstablecimientoRepositorio {
  Future<List<PedidoRecibido>> obtenerPedidos({
    required String token,
    required String idEstablecimiento,
  });

  Future<void> cambiarEstado({
    required String token,
    required String idPedido,
    required String estado,
  });
}
