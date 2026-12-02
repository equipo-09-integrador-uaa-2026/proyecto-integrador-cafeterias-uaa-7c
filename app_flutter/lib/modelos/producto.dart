class Producto {
  final String idProducto;
  final String idEstablecimiento;
  final int idCampus;
  final String nombre;
  final String descripcion;
  final String alergenos;
  final String? imagenUrl;
  final int precioCentavos;
  final bool disponible;
  final List<String> ingredientes;

  const Producto({
    required this.idProducto,
    required this.idEstablecimiento,
    required this.idCampus,
    required this.nombre,
    this.descripcion = '',
    this.alergenos = '',
    this.imagenUrl,
    required this.precioCentavos,
    required this.disponible,
    this.ingredientes = const [],
  });

  factory Producto.desdeJson(Map<String, dynamic> json) {
    final ingredientes = json['ingredientes'] as List<dynamic>? ?? [];

    return Producto(
      idProducto: json['id_producto'].toString(),
      idEstablecimiento: json['id_establecimiento'].toString(),
      idCampus: json['id_campus'] as int,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String? ?? '',
      alergenos: json['alergenos'] as String? ?? '',
      imagenUrl: json['imagen_url'] as String?,
      precioCentavos: json['precio_centavos'] as int,
      disponible: json['disponible'] as bool,
      ingredientes: ingredientes.map((i) => i.toString()).toList(),
    );
  }

  double get precioPesos => precioCentavos / 100;

  // Convierte el producto al mismo formato que usa la API,
  // para poder guardarlo y leerlo después con desdeJson.
  Map<String, dynamic> aJson() => {
    'id_producto': idProducto,
    'id_establecimiento': idEstablecimiento,
    'id_campus': idCampus,
    'nombre': nombre,
    'descripcion': descripcion,
    'alergenos': alergenos,
    'imagen_url': imagenUrl,
    'precio_centavos': precioCentavos,
    'disponible': disponible,
    'ingredientes': ingredientes,
  };
}
