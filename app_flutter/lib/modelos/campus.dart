class Campus {
  final int idCampus;
  final String nombre;

  const Campus({required this.idCampus, required this.nombre});

  factory Campus.desdeJson(Map<String, dynamic> json) {
    return Campus(
      idCampus: json['id_campus'] as int,
      nombre: json['nombre'] as String,
    );
  }
}
