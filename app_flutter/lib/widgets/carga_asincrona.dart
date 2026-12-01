import 'package:material_ui/material_ui.dart';

import '../repositorios/error_datos.dart';

class CargaAsincrona<T> extends StatefulWidget {
  final Future<T> Function() cargar;
  final Widget Function(BuildContext context, T datos) construir;

  const CargaAsincrona({
    super.key,
    required this.cargar,
    required this.construir,
  });

  @override
  State<CargaAsincrona<T>> createState() => _CargaAsincronaState<T>();
}

class _CargaAsincronaState<T> extends State<CargaAsincrona<T>> {
  late Future<T> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = widget.cargar();
  }

  void _reintentar() {
    setState(() {
      _futuro = widget.cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _futuro,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (estado.hasError) {
          final error = estado.error;
          final mensaje = error is ErrorDatos
              ? error.mensaje
              : 'No se pudo cargar la información. Inténtalo de nuevo.';

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 48),
                  const SizedBox(height: 12),
                  Text(mensaje, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _reintentar,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }

        return widget.construir(context, estado.data as T);
      },
    );
  }
}
