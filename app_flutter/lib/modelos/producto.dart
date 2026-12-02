class Producto {
  final String idProducto;
  final String idEstablecimiento;
  final int idCampus;
  final String nombre;
  final String descripcion;
  final String alergenos;

  // Ruta tal como la manda la API (por ejemplo, /media/productos/abc.webp).
  // Es la que se debe enviar de vuelta al editar el producto.
  final String? imagenUrl;

  // Dirección completa para mostrar la imagen (API + ruta).
  final String? imagenUrlCompleta;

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
    this.imagenUrlCompleta,
    required this.precioCentavos,
    required this.disponible,
    this.ingredientes = const [],
  });

  factory Producto.desdeJson(Map<String, dynamic> json, {String urlBase = ''}) {
    final ingredientes = json['ingredientes'] as List<dynamic>? ?? [];
    final imagenUrl = json['imagen_url'] as String?;

    return Producto(
      idProducto: json['id_producto'].toString(),
      idEstablecimiento: json['id_establecimiento'].toString(),
      idCampus: json['id_campus'] as int,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String? ?? '',
      alergenos: json['alergenos'] as String? ?? '',
      imagenUrl: imagenUrl,
      imagenUrlCompleta: direccionCompleta(imagenUrl, urlBase),
      precioCentavos: json['precio_centavos'] as int,
      disponible: json['disponible'] as bool,
      ingredientes: ingredientes.map((i) => i.toString()).toList(),
    );
  }

  // Une la ruta corta con la dirección de la API. Si no hay imagen,
  // o no se conoce la dirección de la API, no hay nada que mostrar.
  static String? direccionCompleta(String? ruta, String urlBase) {
    if (ruta == null || ruta.isEmpty) return null;
    if (ruta.startsWith('http://') || ruta.startsWith('https://')) {
      return ruta;
    }
    if (urlBase.isEmpty) return null;
    return '$urlBase$ruta';
  }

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

  double get precioPesos => precioCentavos / 100;
}
