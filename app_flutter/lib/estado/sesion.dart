import 'dart:async';

import 'package:flutter/foundation.dart';

import 'rol_sesion.dart';

import '../modelos/perfil.dart';
import '../repositorios/autenticacion_repositorio.dart';

class Sesion extends ChangeNotifier {
  // La API emite tokens con duración de 30 minutos.
  static const Duration duracionToken = Duration(minutes: 30);

  final AutenticacionRepositorio _repositorio;

  // Hora actual; las pruebas la cambian para simular el paso del tiempo.
  final DateTime Function() _ahora;

  String? _token;
  Perfil? _perfil;
  String? _correo;
  DateTime? _expira;
  bool _cierrePendiente = false;

  Sesion(this._repositorio, {DateTime Function()? ahora})
    : _ahora = ahora ?? DateTime.now;

  bool get iniciada {
    final expira = _expira;
    if (_token == null || expira == null) return false;
    if (_ahora().isBefore(expira)) return true;

    // La sesión expiró: se cierra al terminar de dibujar la pantalla actual,
    // para que todas las pantallas se actualicen y muestren lo mismo.
    if (!_cierrePendiente) {
      _cierrePendiente = true;
      scheduleMicrotask(_cerrarPorExpiracion);
    }
    return false;
  }

  void _cerrarPorExpiracion() {
    _cierrePendiente = false;
    final expira = _expira;
    if (_token != null && expira != null && !_ahora().isBefore(expira)) {
      cerrar();
    }
  }

  String? get token => iniciada ? _token : null;

  Perfil? get perfil => iniciada ? _perfil : null;

  bool get puedeAdministrar => perfil?.puedeAdministrar ?? false;

  bool get esAdminGeneral => perfil?.roles.contains('ADMIN_GENERAL') ?? false;

  String? get correo => iniciada ? _correo : null;

  // Lo que va antes de la @, para mostrarlo en la barra.
  String? get usuario => correo?.split('@').first;

  // Si tiene varios roles, se muestra el de más permisos.
  RolSesion? get rol {
    final datos = perfil;
    if (datos == null) return null;
    if (datos.roles.contains('ADMIN_GENERAL')) return RolSesion.administrador;
    if (datos.puedeAdministrar) return RolSesion.responsable;
    return RolSesion.usuario;
  }

  Future<void> iniciar(String correo, String contrasena) async {
    final token = await _repositorio.iniciarSesion(correo, contrasena);
    final perfil = await _repositorio.obtenerPerfil(token);

    _token = token;
    _perfil = perfil;
    _correo = correo.trim().toLowerCase();
    _expira = _ahora().add(duracionToken);
    notifyListeners();
  }

  // Crea la cuenta y, si todo sale bien, inicia sesión con ella.
  Future<void> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    await _repositorio.registrar(
      nombre: nombre,
      correo: correo,
      contrasena: contrasena,
    );
    await iniciar(correo, contrasena);
  }

  void cerrar() {
    _token = null;
    _perfil = null;
    _correo = null;
    _expira = null;
    notifyListeners();
  }
}
