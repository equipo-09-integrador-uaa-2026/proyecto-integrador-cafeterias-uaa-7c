class Cafeteria {
  final String idCafeteria;
  final int idCampus;
  final String nombre;

  const Cafeteria({
    required this.idCafeteria,
    required this.idCampus,
    required this.nombre,
  });

  factory Cafeteria.desdeJson(Map<String, dynamic> json) {
    return Cafeteria(
      idCafeteria: json['id_cafeteria'].toString(),
      idCampus: json['id_campus'] as int,
      nombre: json['nombre'] as String,
    );
  }
}
