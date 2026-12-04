import 'package:flutter/material.dart';

import 'pantalla_registro.dart';
import '../estado/proveedor_sesion.dart';
import '../repositorios/error_datos.dart';
import '../widgets/contenido_centrado.dart';

class PantallaInicioSesion extends StatefulWidget {
  const PantallaInicioSesion({super.key});

  @override
  State<PantallaInicioSesion> createState() => _PantallaInicioSesionState();
}

class _PantallaInicioSesionState extends State<PantallaInicioSesion> {
  final _formulario = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _iniciarSesion() async {
    if (!_formulario.currentState!.validate()) return;

    final sesion = ProveedorSesion.de(context);
    final navegador = Navigator.of(context);
    final mensajero = ScaffoldMessenger.of(context);

    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      await sesion.iniciar(_correo.text.trim(), _contrasena.text);
      navegador.pop();
      mensajero.showSnackBar(
        SnackBar(content: Text('Sesión iniciada como ${sesion.usuario}.')),
      );
    } on ErrorDatos catch (error) {
      setState(() => _error = error.mensaje);
    } catch (_) {
      setState(() => _error = 'No se pudo iniciar sesión. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Inicio de sesión')),
      body: ContenidoCentrado(
        child: Form(
          key: _formulario,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'Inicia sesión para hacer pedidos y, si administras un '
                'establecimiento, acceder a su panel.',
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _correo,
                decoration: const InputDecoration(
                  labelText: 'Correo',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: (valor) {
                  final texto = valor?.trim() ?? '';
                  if (texto.isEmpty) return 'El correo es obligatorio.';
                  if (!texto.contains('@')) return 'Escribe un correo válido.';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contrasena,
                decoration: const InputDecoration(
                  labelText: 'Contraseña',
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                validator: (valor) => (valor ?? '').isEmpty
                    ? 'La contraseña es obligatoria.'
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, style: TextStyle(color: colores.error)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _cargando ? null : _iniciarSesion,
                child: _cargando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Iniciar sesión'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _cargando
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const PantallaRegistro(),
                        ),
                      ),
                child: const Text('¿No tienes cuenta? Crear cuenta'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
