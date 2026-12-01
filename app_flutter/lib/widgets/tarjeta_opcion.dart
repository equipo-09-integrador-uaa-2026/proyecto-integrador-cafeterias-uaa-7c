import 'package:material_ui/material_ui.dart';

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
        leading: CircleAvatar(
          backgroundColor: colores.primaryContainer,
          child: Icon(icono, color: colores.onPrimaryContainer),
        ),
        title: Text(titulo),
        subtitle: subtitulo != null ? Text(subtitulo!) : null,
        trailing: alTocar != null ? const Icon(Icons.chevron_right) : null,
        onTap: alTocar,
      ),
    );
  }
}
