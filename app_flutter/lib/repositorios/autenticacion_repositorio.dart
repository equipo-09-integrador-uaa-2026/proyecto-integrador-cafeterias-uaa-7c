import '../modelos/perfil.dart';

abstract class AutenticacionRepositorio {
  /// Devuelve el token de acceso si las credenciales son correctas.
  Future<String> iniciarSesion(String correo, String contrasena);

  /// Devuelve el perfil del usuario, o null si no está disponible.
  Future<Perfil?> obtenerPerfil(String token);

  /// Crea una cuenta de usuario general. No inicia sesión.
  Future<void> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
  });
}
