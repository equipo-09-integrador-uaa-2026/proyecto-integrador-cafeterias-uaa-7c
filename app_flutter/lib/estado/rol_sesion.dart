import 'package:flutter/material.dart';

// Rol principal de la sesión, para mostrarlo en la interfaz.
enum RolSesion {
  usuario('Usuario', Icons.person_outline),
  responsable('Responsable', Icons.storefront_outlined),
  administrador('Administrador general', Icons.shield_outlined);

  const RolSesion(this.nombre, this.icono);

  final String nombre;
  final IconData icono;
}
