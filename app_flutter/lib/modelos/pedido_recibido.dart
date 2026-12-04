import 'pedido.dart';

class ProductoPedido {
  final String nombre;
  final int cantidad;

  const ProductoPedido({required this.nombre, required this.cantidad});

  factory ProductoPedido.desdeJson(Map<String, dynamic> json) {
    return ProductoPedido(
      nombre: json['nombre'] as String,
      cantidad: json['cantidad'] as int,
    );
  }
}

// Pedido que recibe un establecimiento, visto por su responsable.
class PedidoRecibido {
  // Las mismas transiciones que valida la API.
  static const Map<String, List<String>> transicionesPorEstado = {
    'PENDIENTE': ['ACEPTADO', 'CANCELADO'],
    'ACEPTADO': ['EN_PREPARACION', 'CANCELADO'],
    'EN_PREPARACION': ['LISTO_PARA_RECOGER', 'CANCELADO'],
    'LISTO_PARA_RECOGER': ['ENTREGADO', 'NO_RECOGIDO'],
  };

  final String idPedido;
  final DateTime fechaHora;
  final String estado;
  final int totalCentavos;
  final List<ProductoPedido> productos;
  final List<String> transiciones;

  const PedidoRecibido({
    required this.idPedido,
    required this.fechaHora,
    required this.estado,
    required this.totalCentavos,
    required this.productos,
    required this.transiciones,
  });

  factory PedidoRecibido.desdeJson(Map<String, dynamic> json) {
    return PedidoRecibido(
      idPedido: json['id_pedido'].toString(),
      fechaHora: DateTime.parse(json['fecha_hora'] as String).toLocal(),
      estado: json['estado'] as String,
      totalCentavos: json['total_centavos'] as int,
      productos: (json['productos'] as List)
          .map((e) => ProductoPedido.desdeJson(e as Map<String, dynamic>))
          .toList(),
      transiciones: (json['transiciones_permitidas'] as List)
          .map((e) => e.toString())
          .toList(),
    );
  }

  String get estadoLegible => convertirEstado(estado);

  // Copia del pedido con otro estado y sus nuevas transiciones.
  PedidoRecibido conEstado(String nuevoEstado) {
    return PedidoRecibido(
      idPedido: idPedido,
      fechaHora: fechaHora,
      estado: nuevoEstado,
      totalCentavos: totalCentavos,
      productos: productos,
      transiciones: transicionesPorEstado[nuevoEstado] ?? const [],
    );
  }
}
