import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../estado/rol_sesion.dart';
import '../estado/sesion.dart';
import '../pantallas/pantalla_inicio_sesion.dart';

// Botón de la barra superior con la cuenta y el cierre de sesión.
class BotonCuenta extends StatelessWidget {
  static const double _anchoParaNombre = 600;

  const BotonCuenta({super.key});

  static void _cerrarSesion(BuildContext context, Sesion sesion) {
    final navegador = Navigator.of(context);
    final mensajero = ScaffoldMessenger.of(context);
    sesion.cerrar();
    navegador.popUntil((ruta) => ruta.isFirst);
    mensajero.showSnackBar(const SnackBar(content: Text('Sesión cerrada.')));
  }

  @override
  Widget build(BuildContext context) {
    final sesion = ProveedorSesion.deOpcional(context);
    if (sesion == null) return const SizedBox.shrink();

    if (!sesion.iniciada) {
      return IconButton(
        tooltip: 'Iniciar sesión',
        icon: const Icon(Icons.login),
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const PantallaInicioSesion())),
      );
    }

    final rol = sesion.rol ?? RolSesion.usuario;
    final mostrarNombre = MediaQuery.sizeOf(context).width >= _anchoParaNombre;

    return PopupMenuButton<String>(
      tooltip: 'Cuenta',
      onSelected: (opcion) {
        if (opcion == 'cerrar') _cerrarSesion(context, sesion);
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: ListTile(
            leading: Icon(rol.icono),
            title: Text(sesion.correo ?? ''),
            subtitle: Text(rol.nombre),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'cerrar',
          child: ListTile(
            leading: Icon(Icons.logout),
            title: Text('Cerrar sesión'),
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(rol.icono),
            if (mostrarNombre) ...[
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  sesion.usuario ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
