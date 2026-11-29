class Categoria {
  final String idCategoria;
  final String nombre;

  const Categoria({required this.idCategoria, required this.nombre});

  factory Categoria.desdeJson(Map<String, dynamic> json) {
    return Categoria(
      idCategoria: json['id_categoria'].toString(),
      nombre: json['nombre'] as String,
    );
  }
}
