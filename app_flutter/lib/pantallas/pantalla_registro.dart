import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../repositorios/error_datos.dart';
import '../widgets/contenido_centrado.dart';

class PantallaRegistro extends StatefulWidget {
  const PantallaRegistro({super.key});

  @override
  State<PantallaRegistro> createState() => _PantallaRegistroState();
}

class _PantallaRegistroState extends State<PantallaRegistro> {
  static final RegExp _formatoCorreo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  final _confirmacion = TextEditingController();
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _contrasena.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    if (!_formulario.currentState!.validate()) return;

    final sesion = ProveedorSesion.de(context);
    final navegador = Navigator.of(context);
    final mensajero = ScaffoldMessenger.of(context);

    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      await sesion.registrar(
        nombre: _nombre.text.trim(),
        correo: _correo.text.trim().toLowerCase(),
        contrasena: _contrasena.text,
      );
      navegador.popUntil((ruta) => ruta.isFirst);
      mensajero.showSnackBar(
        SnackBar(
          content: Text(
            'Cuenta creada. Sesión iniciada como ${sesion.usuario}.',
          ),
        ),
      );
    } on ErrorDatos catch (error) {
      setState(() => _error = error.mensaje);
    } catch (_) {
      setState(
        () => _error = 'No se pudo crear la cuenta. Inténtalo de nuevo.',
      );
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  InputDecoration _decoracion(String etiqueta, {String? ayuda}) =>
      InputDecoration(
        labelText: etiqueta,
        helperText: ayuda,
        border: const OutlineInputBorder(),
      );

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: ContenidoCentrado(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Crea tu cuenta para hacer pedidos y participar en los '
                  'foros. Las cuentas nuevas son de usuario.',
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nombre,
                  decoration: _decoracion('Nombre'),
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  validator: (valor) {
                    final texto = valor?.trim() ?? '';
                    if (texto.isEmpty) return 'El nombre es obligatorio.';
                    if (texto.length > 150) {
                      return 'El nombre debe tener máximo 150 caracteres.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _correo,
                  decoration: _decoracion('Correo'),
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: (valor) {
                    final texto = valor?.trim() ?? '';
                    if (texto.isEmpty) return 'El correo es obligatorio.';
                    if (texto.length > 255 || !_formatoCorreo.hasMatch(texto)) {
                      return 'Escribe un correo válido.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _contrasena,
                  decoration: _decoracion(
                    'Contraseña',
                    ayuda: 'Mínimo 12 caracteres.',
                  ),
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (valor) {
                    final texto = valor ?? '';
                    if (texto.length < 12) {
                      return 'La contraseña debe tener al menos 12 caracteres.';
                    }
                    if (texto.length > 128) {
                      return 'La contraseña debe tener máximo 128 caracteres.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmacion,
                  decoration: _decoracion('Confirmar contraseña'),
                  obscureText: true,
                  validator: (valor) => valor != _contrasena.text
                      ? 'Las contraseñas no coinciden.'
                      : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(_error!, style: TextStyle(color: colores.error)),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _cargando ? null : _registrar,
                  child: _cargando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Crear cuenta'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
