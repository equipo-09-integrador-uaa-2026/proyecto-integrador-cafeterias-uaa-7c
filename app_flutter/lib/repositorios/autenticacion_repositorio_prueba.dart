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

  @override
  Future<String> iniciarSesion(String correo, String contrasena) async {
    final correoNormalizado = correo.trim().toLowerCase();
    if (!_usuarios.containsKey(correoNormalizado) ||
        contrasena != contrasenaPrueba) {
      throw const ErrorDatos('Correo o contraseña incorrectos.');
    }
    return 'token-prueba-$correoNormalizado';
  }

  @override
  Future<Perfil?> obtenerPerfil(String token) async {
    return _usuarios[token.replaceFirst('token-prueba-', '')];
  }
}
