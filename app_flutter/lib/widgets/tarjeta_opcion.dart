import 'package:flutter/material.dart';

class TarjetaOpcion extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String? subtitulo;
  final VoidCallback? alTocar;

  const TarjetaOpcion({
    super.key,
    required this.icono,
    required this.titulo,
    this.subtitulo,
    this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: colores.primaryContainer,
          child: Icon(icono, color: colores.onPrimaryContainer),
        ),
        title: Text(
          titulo,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        subtitle: subtitulo != null
            ? Text(
                subtitulo!,
                style: TextStyle(color: colores.onSurfaceVariant),
              )
            : null,
        trailing: alTocar != null
            ? Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colores.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: colores.onPrimaryContainer,
                ),
              )
            : null,
        onTap: alTocar,
      ),
    );
  }
}
