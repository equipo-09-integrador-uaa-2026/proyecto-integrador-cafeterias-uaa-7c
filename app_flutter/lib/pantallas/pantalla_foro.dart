import 'package:flutter/material.dart';

import '../estado/proveedor_foros.dart';
import '../modelos/pregunta.dart';
import '../widgets/carga_asincrona.dart';

class PantallaForo extends StatefulWidget {
  final String titulo;
  final String descripcion;

  // Cuando es null, se muestra el foro general.
  final String? idEstablecimiento;

  const PantallaForo({
    super.key,
    required this.titulo,
    required this.descripcion,
    this.idEstablecimiento,
  });

  @override
  State<PantallaForo> createState() => _PantallaForoState();
}

class _PantallaForoState extends State<PantallaForo> {
  // Al cambiar este número, las preguntas se vuelven a pedir.
  int _version = 0;

  @override
  Widget build(BuildContext context) {
    final repositorio = ProveedorForos.de(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _version++),
          ),
        ],
      ),
      body: CargaAsincrona<List<Pregunta>>(
        key: ValueKey(_version),
        cargar: () => repositorio.obtenerPreguntas(
          idEstablecimiento: widget.idEstablecimiento,
        ),
        construir: (context, preguntas) {
          final textos = Theme.of(context).textTheme;
          final colores = Theme.of(context).colorScheme;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(widget.descripcion, style: textos.bodyMedium),
              const SizedBox(height: 12),
              if (preguntas.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Center(child: Text('Aún no hay preguntas.')),
                )
              else
                for (final pregunta in preguntas)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pregunta.texto, style: textos.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            'Pregunta de ${pregunta.autor}',
                            style: textos.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          if (pregunta.respuestas.isEmpty)
                            Text(
                              'Sin respuestas todavía.',
                              style: textos.bodyMedium?.copyWith(
                                fontStyle: FontStyle.italic,
                              ),
                            )
                          else
                            for (final respuesta in pregunta.respuestas)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colores.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      respuesta.autor,
                                      style: textos.labelLarge,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(respuesta.texto),
                                  ],
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
