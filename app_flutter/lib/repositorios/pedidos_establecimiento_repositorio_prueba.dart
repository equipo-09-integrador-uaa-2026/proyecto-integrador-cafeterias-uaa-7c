import '../modelos/pedido_recibido.dart';
import 'error_datos.dart';
import 'pedidos_establecimiento_repositorio.dart';

// Pedidos ficticios para pruebas y demostración sin API. Viven en memoria.
class PedidosEstablecimientoRepositorioPrueba
    implements PedidosEstablecimientoRepositorio {
  static final Map<String, List<PedidoRecibido>> _pedidos = {'10': _ejemplos()};

  const PedidosEstablecimientoRepositorioPrueba();

  static List<PedidoRecibido> _ejemplos() {
    final ahora = DateTime.now();
    PedidoRecibido ejemplo(
      String id,
      String cliente,
      int minutosAtras,
      String estado,
      int total,
      List<ProductoPedido> productos,
    ) {
      return PedidoRecibido(
        idPedido: id,
        nombreCliente: cliente,
        fechaHora: ahora.subtract(Duration(minutes: minutosAtras)),
        estado: estado,
        totalCentavos: total,
        productos: productos,
        transiciones: PedidoRecibido.transicionesPorEstado[estado] ?? const [],
      );
    }

    return [
      ejemplo('pedido-1', 'Ana Martínez', 5, 'PENDIENTE', 7000, const [
        ProductoPedido(
          nombre: 'Molletes',
          cantidad: 2,
          comentario: 'Con la salsa aparte',
        ),
      ]),
      ejemplo('pedido-2', 'Luis Romero', 20, 'EN_PREPARACION', 5500, const [
        ProductoPedido(nombre: 'Enchiladas verdes', cantidad: 1),
      ]),
      ejemplo('pedido-3', 'Carla Núñez', 90, 'ENTREGADO', 5000, const [
        ProductoPedido(nombre: 'Quesadilla', cantidad: 2),
      ]),
    ];
  }

  // Regresa los datos de ejemplo a su estado inicial (para las pruebas).
  static void reiniciar() {
    _pedidos
      ..clear()
      ..['10'] = _ejemplos();
  }

  @override
  Future<List<PedidoRecibido>> obtenerPedidos({
    required String token,
    required String idEstablecimiento,
  }) async => List.of(_pedidos[idEstablecimiento] ?? const []);

  @override
  Future<void> cambiarEstado({
    required String token,
    required String idPedido,
    required String estado,
  }) async {
    for (final lista in _pedidos.values) {
      final indice = lista.indexWhere((p) => p.idPedido == idPedido);
      if (indice == -1) continue;

      final pedido = lista[indice];
      if (!pedido.transiciones.contains(estado)) {
        throw const ErrorDatos(
          'El pedido ya cambió de estado o esa acción no está permitida. '
          'Actualiza la lista.',
        );
      }
      lista[indice] = pedido.conEstado(estado);
      return;
    }
    throw const ErrorDatos('El pedido ya no existe.');
  }
}
