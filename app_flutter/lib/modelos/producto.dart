class Producto {
  final int idProducto;
  final int idEstablecimiento;
  final int idCampus;
  final String nombre;
  final String descripcion;
  final int precioCentavos;
  final bool disponible;
  final List<String> ingredientes;

  const Producto({
    required this.idProducto,
    required this.idEstablecimiento,
    required this.idCampus,
    required this.nombre,
    this.descripcion = '',
    required this.precioCentavos,
    required this.disponible,
    this.ingredientes = const [],
  });

  double get precioPesos => precioCentavos / 100;
}
