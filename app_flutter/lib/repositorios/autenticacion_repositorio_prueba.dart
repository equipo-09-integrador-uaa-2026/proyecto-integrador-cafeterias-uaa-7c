import '../modelos/perfil.dart';
import 'autenticacion_repositorio.dart';
import 'error_datos.dart';

// Usuarios ficticios para pruebas y demostración sin API.
// No son cuentas reales.
class AutenticacionRepositorioPrueba implements AutenticacionRepositorio {
  static const String contrasenaPrueba = 'contrasena-de-prueba';

  static const Map<String, Perfil> _usuarios = {
    'gestor@example.invalid': Perfil(
      idUsuario: 'usuario-gestor',
      nombre: 'Gestor de prueba',
      roles: ['USUARIO_GENERAL', 'ADMIN_ESTABLECIMIENTO'],
      establecimientos: ['10'],
    ),
    'gestor2@example.invalid': Perfil(
      idUsuario: 'usuario-gestor2',
      nombre: 'Gestor de dos establecimientos',
      roles: ['USUARIO_GENERAL', 'ADMIN_ESTABLECIMIENTO'],
      establecimientos: ['10', '11'],
    ),
    'cliente@example.invalid': Perfil(
      idUsuario: 'usuario-cliente',
      nombre: 'Cliente de prueba',
      roles: ['USUARIO_GENERAL'],
    ),
    'admin@example.invalid': Perfil(
      idUsuario: 'usuario-admin',
      nombre: 'Administrador de prueba',
      roles: ['USUARIO_GENERAL', 'ADMIN_GENERAL'],
    ),
  };

  // Cuentas creadas con "Crear cuenta". Viven en memoria.
  static final Map<String, Perfil> _registrados = {};
  static final Map<String, String> _contrasenas = {};

  Perfil? _buscar(String correo) => _usuarios[correo] ?? _registrados[correo];

  @override
  Future<String> iniciarSesion(String correo, String contrasena) async {
    final correoNormalizado = correo.trim().toLowerCase();
    final esperada = _usuarios.containsKey(correoNormalizado)
        ? contrasenaPrueba
        : _contrasenas[correoNormalizado];

    if (esperada == null || contrasena != esperada) {
      throw const ErrorDatos('Correo o contraseña incorrectos.');
    }
    return 'token-prueba-$correoNormalizado';
  }

  @override
  Future<Perfil?> obtenerPerfil(String token) async {
    return _buscar(token.replaceFirst('token-prueba-', ''));
  }

  @override
  Future<void> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    final correoNormalizado = correo.trim().toLowerCase();
    if (_buscar(correoNormalizado) != null) {
      throw const ErrorDatos(
        'Ese correo ya está registrado. Inicia sesión o usa otro correo.',
      );
    }
    _registrados[correoNormalizado] = Perfil(
      idUsuario: 'usuario-$correoNormalizado',
      nombre: nombre.trim(),
      roles: const ['USUARIO_GENERAL'],
    );
    _contrasenas[correoNormalizado] = contrasena;
  }
}
