import '../modelos/usuario_administrable.dart';

abstract class ResponsablesRepositorio {
  Future<UsuarioAdministrable> buscarUsuario({
    required String token,
    required String correo,
  });

  Future<List<UsuarioAdministrable>> listarResponsables({
    required String token,
    required String idEstablecimiento,
  });

  Future<void> asignarResponsable({
    required String token,
    required String idEstablecimiento,
    required String idUsuario,
  });

  Future<void> revocarResponsable({
    required String token,
    required String idEstablecimiento,
    required String idUsuario,
  });
}
