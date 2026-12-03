// Usuario tal como lo muestra la administración de responsables.
class UsuarioAdministrable {
  final String idUsuario;
  final String nombre;
  final String correo;

  const UsuarioAdministrable({
    required this.idUsuario,
    required this.nombre,
    required this.correo,
  });

  factory UsuarioAdministrable.desdeJson(Map<String, dynamic> json) {
    return UsuarioAdministrable(
      idUsuario: json['id_usuario'].toString(),
      nombre: json['nombre'] as String,
      correo: json['correo'] as String,
    );
  }
}
