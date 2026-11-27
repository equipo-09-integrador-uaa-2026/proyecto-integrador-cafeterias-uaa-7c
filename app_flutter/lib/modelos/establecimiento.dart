class Establecimiento {
  final String idEstablecimiento;
  final String idCafeteria;
  final int idCampus;
  final String nombre;

  const Establecimiento({
    required this.idEstablecimiento,
    required this.idCafeteria,
    required this.idCampus,
    required this.nombre,
  });

  factory Establecimiento.desdeJson(Map<String, dynamic> json) {
    return Establecimiento(
      idEstablecimiento: json['id_establecimiento'].toString(),
      idCafeteria: json['id_cafeteria'].toString(),
      idCampus: json['id_campus'] as int,
      nombre: json['nombre'] as String,
    );
  }
}
