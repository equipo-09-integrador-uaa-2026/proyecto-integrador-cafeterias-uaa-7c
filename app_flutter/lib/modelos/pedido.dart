// Respuesta de la API al registrar un pedido.
class PedidoCreado {
  final String idPedido;
  final String estado;
  final int totalCentavos;

  const PedidoCreado({
    required this.idPedido,
    required this.estado,
    required this.totalCentavos,
  });

  factory PedidoCreado.desdeJson(Map<String, dynamic> json) {
    return PedidoCreado(
      idPedido: json['id_pedido'].toString(),
      estado: json['estado'] as String,
      totalCentavos: json['total_centavos'] as int,
    );
  }

  String get estadoLegible => convertirEstado(estado);
}

// Un pedido en la lista de "Mis pedidos".
class ResumenPedido {
  final String idPedido;
  final String idEstablecimiento;
  final DateTime fechaHora;
  final String estado;
  final int totalCentavos;
  final String metodoPago;

  const ResumenPedido({
    required this.idPedido,
    required this.idEstablecimiento,
    required this.fechaHora,
    required this.estado,
    required this.totalCentavos,
    required this.metodoPago,
  });

  factory ResumenPedido.desdeJson(Map<String, dynamic> json) {
    return ResumenPedido(
      idPedido: json['id_pedido'].toString(),
      idEstablecimiento: json['id_establecimiento'].toString(),
      fechaHora: DateTime.parse(json['fecha_hora'] as String).toLocal(),
      estado: json['estado'] as String,
      totalCentavos: json['total_centavos'] as int,
      metodoPago: json['metodo_pago'] as String,
    );
  }

  String get estadoLegible => convertirEstado(estado);
}

// Convierte, por ejemplo, LISTO_PARA_RECOGER en "Listo para recoger".
String convertirEstado(String estado) {
  const especiales = {'EN_PREPARACION': 'En preparación'};
  final especial = especiales[estado];
  if (especial != null) return especial;

  final texto = estado.replaceAll('_', ' ').toLowerCase();
  if (texto.isEmpty) return texto;
  return texto[0].toUpperCase() + texto.substring(1);
}
