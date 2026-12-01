import '../estado/carrito.dart';
import '../modelos/pedido.dart';

// Operaciones de pedidos del usuario con sesión iniciada.
// El precio y el total los calcula la API, no la app.
abstract class PedidosRepositorio {
  Future<PedidoCreado> registrarPedido({
    required String token,
    required String idEstablecimiento,
    required List<ArticuloCarrito> articulos,
  });

  Future<List<ResumenPedido>> obtenerMisPedidos(String token);
}
