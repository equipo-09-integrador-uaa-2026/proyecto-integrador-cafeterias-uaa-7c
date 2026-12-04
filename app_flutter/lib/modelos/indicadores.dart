class PedidosDia {
  final DateTime fecha;
  final int cantidad;

  const PedidosDia({required this.fecha, required this.cantidad});

  factory PedidosDia.desdeJson(Map<String, dynamic> json) {
    return PedidosDia(
      fecha: DateTime.parse(json['fecha'] as String),
      cantidad: json['cantidad'] as int,
    );
  }
}

class ProductoVendido {
  final String nombre;
  final int unidades;

  const ProductoVendido({required this.nombre, required this.unidades});

  factory ProductoVendido.desdeJson(Map<String, dynamic> json) {
    return ProductoVendido(
      nombre: json['nombre'] as String,
      unidades: json['unidades_vendidas'] as int,
    );
  }
}

// Indicadores de un establecimiento en los últimos siete días.
class Indicadores {
  final DateTime desde;
  final DateTime hasta;
  final List<PedidosDia> pedidosPorDia;
  final List<ProductoVendido> productosMasVendidos;

  const Indicadores({
    required this.desde,
    required this.hasta,
    required this.pedidosPorDia,
    required this.productosMasVendidos,
  });

  int get totalPedidos =>
      pedidosPorDia.fold(0, (suma, dia) => suma + dia.cantidad);

  factory Indicadores.desdeJson(Map<String, dynamic> json) {
    final periodo = json['periodo'] as Map<String, dynamic>;
    return Indicadores(
      desde: DateTime.parse(periodo['desde'] as String),
      hasta: DateTime.parse(periodo['hasta'] as String),
      pedidosPorDia: (json['pedidos_por_dia'] as List)
          .map((e) => PedidosDia.desdeJson(e as Map<String, dynamic>))
          .toList(),
      productosMasVendidos: (json['productos_mas_vendidos'] as List)
          .map((e) => ProductoVendido.desdeJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
