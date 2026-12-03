import '../modelos/usuario_administrable.dart';
import 'error_datos.dart';
import 'responsables_repositorio.dart';

// Datos ficticios para pruebas y demostración sin API.
class ResponsablesRepositorioPrueba implements ResponsablesRepositorio {
  static const int maximoResponsables = 3;

  static const List<UsuarioAdministrable> _usuarios = [
    UsuarioAdministrable(
      idUsuario: 'usuario-gestor',
      nombre: 'Gestor de prueba',
      correo: 'gestor@example.invalid',
    ),
    UsuarioAdministrable(
      idUsuario: 'usuario-cliente',
      nombre: 'Cliente de prueba',
      correo: 'cliente@example.invalid',
    ),
    UsuarioAdministrable(
      idUsuario: 'usuario-admin',
      nombre: 'Administrador de prueba',
      correo: 'admin@example.invalid',
    ),
  ];

  // Establecimiento -> ids de sus responsables. Vive en memoria.
  static final Map<String, List<String>> _asignaciones = {
    '10': ['usuario-gestor'],
  };

  const ResponsablesRepositorioPrueba();

  @override
  Future<UsuarioAdministrable> buscarUsuario({
    required String token,
    required String correo,
  }) async {
    final buscado = correo.trim().toLowerCase();
    for (final usuario in _usuarios) {
      if (usuario.correo == buscado) return usuario;
    }
    throw const ErrorDatos('No hay ningún usuario registrado con ese correo.');
  }

  @override
  Future<List<UsuarioAdministrable>> listarResponsables({
    required String token,
    required String idEstablecimiento,
  }) async {
    final ids = _asignaciones[idEstablecimiento] ?? [];
    return _usuarios.where((u) => ids.contains(u.idUsuario)).toList();
  }

  @override
  Future<void> asignarResponsable({
    required String token,
    required String idEstablecimiento,
    required String idUsuario,
  }) async {
    final ids = _asignaciones.putIfAbsent(idEstablecimiento, () => []);
    if (ids.contains(idUsuario) || ids.length >= maximoResponsables) {
      throw const ErrorDatos(
        'Ese usuario ya es responsable de este establecimiento, '
        'o el establecimiento ya tiene 3 responsables.',
      );
    }
    ids.add(idUsuario);
  }

  @override
  Future<void> revocarResponsable({
    required String token,
    required String idEstablecimiento,
    required String idUsuario,
  }) async {
    final ids = _asignaciones[idEstablecimiento] ?? [];
    if (!ids.remove(idUsuario)) {
      throw const ErrorDatos(
        'Ese usuario ya no es responsable de este establecimiento.',
      );
    }
  }
}