import 'package:flutter/material.dart';

import '../modelos/pregunta.dart';

class PantallaForo extends StatelessWidget {
  final String titulo;
  final String descripcion;
  final List<Pregunta> preguntas;

  const PantallaForo({
    super.key,
    required this.titulo,
    required this.descripcion,
    required this.preguntas,
  });

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(descripcion, style: textos.bodyMedium),
          const SizedBox(height: 8),
          Card(
            color: colores.secondaryContainer,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Para publicar preguntas necesitas iniciar sesión. '
                'Esta función estará disponible próximamente.',
              ),
            ),
          ),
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
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colores.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(respuesta.autor, style: textos.labelLarge),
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
      ),
    );
  }
}
