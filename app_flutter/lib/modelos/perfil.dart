class Perfil {
  final String idUsuario;
  final String nombre;
  final List<String> roles;
  final List<String> establecimientos;

  const Perfil({
    required this.idUsuario,
    required this.nombre,
    this.roles = const [],
    this.establecimientos = const [],
  });

  bool get puedeAdministrar => establecimientos.isNotEmpty;

  factory Perfil.desdeJson(Map<String, dynamic> json) {
    final roles = json['roles'] as List<dynamic>? ?? [];
    final establecimientos = json['establecimientos'] as List<dynamic>? ?? [];

    return Perfil(
      idUsuario: json['id_usuario'].toString(),
      nombre: json['nombre'] as String? ?? '',
      roles: roles.map((rol) => rol.toString()).toList(),
      establecimientos: establecimientos.map((id) => id.toString()).toList(),
    );
  }
}
