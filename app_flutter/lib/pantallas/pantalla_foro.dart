import 'package:flutter/material.dart';

import '../estado/proveedor_foros.dart';
import '../estado/proveedor_sesion.dart';
import '../modelos/pregunta.dart';
import '../repositorios/error_datos.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';
import 'pantalla_inicio_sesion.dart';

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

  void _recargar() => setState(() => _version++);

  // Control visual: la API valida de nuevo el permiso al responder.
  bool _puedeResponder() {
    final perfil = ProveedorSesion.deOpcional(context)?.perfil;
    if (perfil == null) return false;

    final idEstablecimiento = widget.idEstablecimiento;
    if (idEstablecimiento == null) {
      return perfil.roles.contains('ADMIN_GENERAL');
    }
    return perfil.establecimientos.contains(idEstablecimiento);
  }

  Future<void> _pedirInicioSesion() async {
    final iniciar = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Inicia sesión'),
        content: const Text(
          'Para publicar en el foro necesitas iniciar sesión con tu cuenta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Iniciar sesión'),
          ),
        ],
      ),
    );

    if (iniciar == true && mounted) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const PantallaInicioSesion()));
    }
  }

  // Pide el texto, lo envía con la función recibida y recarga el foro.
  Future<void> _publicar({
    required String titulo,
    required String etiqueta,
    required String mensajeExito,
    required Future<void> Function(String token, String texto) enviar,
  }) async {
    final token = ProveedorSesion.deOpcional(context)?.token;
    if (token == null) {
      await _pedirInicioSesion();
      return;
    }

    final texto = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoTexto(titulo: titulo, etiqueta: etiqueta),
    );
    if (texto == null || !mounted) return;

    final mensajero = ScaffoldMessenger.of(context);
    try {
      await enviar(token, texto);
      mensajero.showSnackBar(SnackBar(content: Text(mensajeExito)));
      if (mounted) _recargar();
    } on ErrorDatos catch (error) {
      mensajero.showSnackBar(SnackBar(content: Text(error.mensaje)));
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(
          content: Text('No se pudo publicar. Inténtalo de nuevo.'),
        ),
      );
    }
  }

  void _preguntar() {
    final repositorio = ProveedorForos.de(context);
    _publicar(
      titulo: 'Nueva pregunta',
      etiqueta: 'Tu pregunta',
      mensajeExito: 'Pregunta publicada.',
      enviar: (token, texto) => repositorio.publicarPregunta(
        token: token,
        idEstablecimiento: widget.idEstablecimiento,
        texto: texto,
      ),
    );
  }

  void _responder(Pregunta pregunta) {
    final repositorio = ProveedorForos.de(context);
    _publicar(
      titulo: 'Responder',
      etiqueta: 'Tu respuesta',
      mensajeExito: 'Respuesta publicada.',
      enviar: (token, texto) => repositorio.publicarRespuesta(
        token: token,
        idPregunta: pregunta.idPregunta,
        texto: texto,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repositorio = ProveedorForos.de(context);
    final puedeResponder = _puedeResponder();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _recargar,
          ),
          const BotonCuenta(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _preguntar,
        icon: const Icon(Icons.add_comment_outlined),
        label: const Text('Preguntar'),
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<List<Pregunta>>(
          key: ValueKey(_version),
          cargar: () => repositorio.obtenerPreguntas(
            idEstablecimiento: widget.idEstablecimiento,
          ),
          construir: (context, preguntas) {
            final textos = Theme.of(context).textTheme;
            final colores = Theme.of(context).colorScheme;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                            if (puedeResponder)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => _responder(pregunta),
                                  icon: const Icon(Icons.reply),
                                  label: const Text('Responder'),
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
      ),
    );
  }
}

// Cuadro para escribir una pregunta o una respuesta.
// Tiene su propio estado para manejar el controlador del texto.
class _DialogoTexto extends StatefulWidget {
  final String titulo;
  final String etiqueta;

  const _DialogoTexto({required this.titulo, required this.etiqueta});

  @override
  State<_DialogoTexto> createState() => _DialogoTextoState();
}

class _DialogoTextoState extends State<_DialogoTexto> {
  final _texto = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _aceptar() {
    final texto = _texto.text.trim();
    if (texto.isEmpty) {
      setState(() => _error = 'Escribe algo antes de publicar.');
      return;
    }
    Navigator.of(context).pop(texto);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: TextField(
        controller: _texto,
        autofocus: true,
        minLines: 2,
        maxLines: 4,
        maxLength: 2000,
        decoration: InputDecoration(
          labelText: widget.etiqueta,
          errorText: _error,
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _aceptar, child: const Text('Publicar')),
      ],
    );
  }
}
