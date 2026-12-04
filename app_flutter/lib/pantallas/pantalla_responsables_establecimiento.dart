import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../modelos/establecimiento.dart';
import '../modelos/usuario_administrable.dart';
import '../repositorios/error_datos.dart';
import '../repositorios/responsables_repositorio.dart';
import '../repositorios/responsables_repositorio_prueba.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';

class PantallaResponsablesEstablecimiento extends StatefulWidget {
  final ResponsablesRepositorio responsables;
  final Establecimiento establecimiento;

  const PantallaResponsablesEstablecimiento({
    super.key,
    required this.establecimiento,
    this.responsables = const ResponsablesRepositorioPrueba(),
  });

  @override
  State<PantallaResponsablesEstablecimiento> createState() =>
      _PantallaResponsablesEstablecimientoState();
}

class _PantallaResponsablesEstablecimientoState
    extends State<PantallaResponsablesEstablecimiento> {
  // Límite que también valida la API (HTTP 409).
  static const int _maximo = 3;

  // Al cambiar este número, la lista se vuelve a cargar.
  int _version = 0;

  // Evita enviar dos acciones al mismo tiempo.
  bool _ocupado = false;

  void _recargar() => setState(() => _version++);

  Future<List<UsuarioAdministrable>> _cargar(String? token) async {
    if (token == null) {
      throw const ErrorDatos('Tu sesión expiró. Vuelve a iniciar sesión.');
    }
    return widget.responsables.listarResponsables(
      token: token,
      idEstablecimiento: widget.establecimiento.idEstablecimiento,
    );
  }

  // Ejecuta una acción con el token y muestra el resultado.
  Future<void> _ejecutar(
    Future<void> Function(String token) accion,
    String mensajeExito,
  ) async {
    final mensajero = ScaffoldMessenger.of(context);
    final token = ProveedorSesion.deOpcional(context)?.token;

    if (token == null) {
      mensajero.showSnackBar(
        const SnackBar(
          content: Text('Tu sesión expiró. Vuelve a iniciar sesión.'),
        ),
      );
      return;
    }

    setState(() => _ocupado = true);
    try {
      await accion(token);
      mensajero.showSnackBar(SnackBar(content: Text(mensajeExito)));
      if (mounted) _recargar();
    } on ErrorDatos catch (error) {
      mensajero.showSnackBar(SnackBar(content: Text(error.mensaje)));
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(
          content: Text('No se pudo completar la acción. Inténtalo de nuevo.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _asignar() async {
    final correo = await showDialog<String>(
      context: context,
      builder: (_) => const _DialogoCorreo(),
    );
    if (correo == null || !mounted) return;

    await _ejecutar((token) async {
      final usuario = await widget.responsables.buscarUsuario(
        token: token,
        correo: correo,
      );
      await widget.responsables.asignarResponsable(
        token: token,
        idEstablecimiento: widget.establecimiento.idEstablecimiento,
        idUsuario: usuario.idUsuario,
      );
    }, 'Se asignó a $correo como responsable.');
  }

  Future<void> _quitar(UsuarioAdministrable usuario) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contextoDialogo) => AlertDialog(
        title: const Text('Quitar responsable'),
        content: Text(
          '¿Quitar a ${usuario.nombre} como responsable de '
          '${widget.establecimiento.nombre}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contextoDialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contextoDialogo).pop(true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;

    await _ejecutar(
      (token) => widget.responsables.revocarResponsable(
        token: token,
        idEstablecimiento: widget.establecimiento.idEstablecimiento,
        idUsuario: usuario.idUsuario,
      ),
      'Se quitó a ${usuario.nombre} como responsable.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final token = ProveedorSesion.deOpcional(context)?.token;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Responsables'),
        actions: const [BotonCuenta()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ocupado ? null : _asignar,
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Asignar responsable'),
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<List<UsuarioAdministrable>>(
          key: ValueKey(_version),
          cargar: () => _cargar(token),
          construir: (context, lista) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              Text(
                widget.establecimiento.nombre,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text('${lista.length} de $_maximo responsables'),
              const SizedBox(height: 12),
              if (lista.isEmpty)
                const Text('Este establecimiento aún no tiene responsables.')
              else
                for (final usuario in lista)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(usuario.nombre),
                      subtitle: Text(usuario.correo),
                      trailing: IconButton(
                        tooltip: 'Quitar a ${usuario.nombre}',
                        icon: const Icon(Icons.person_remove_outlined),
                        onPressed: _ocupado ? null : () => _quitar(usuario),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

// Diálogo para escribir el correo del usuario que se va a asignar.
class _DialogoCorreo extends StatefulWidget {
  const _DialogoCorreo();

  @override
  State<_DialogoCorreo> createState() => _DialogoCorreoState();
}

class _DialogoCorreoState extends State<_DialogoCorreo> {
  final _formulario = GlobalKey<FormState>();
  final _correo = TextEditingController();

  @override
  void dispose() {
    _correo.dispose();
    super.dispose();
  }

  void _aceptar() {
    if (_formulario.currentState!.validate()) {
      Navigator.of(context).pop(_correo.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Asignar responsable'),
      content: Form(
        key: _formulario,
        child: TextFormField(
          controller: _correo,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Correo del usuario',
            helperText: 'El usuario debe estar registrado.',
          ),
          validator: (valor) {
            final texto = valor?.trim() ?? '';
            if (texto.isEmpty) return 'Escribe un correo.';
            if (!texto.contains('@')) return 'Escribe un correo válido.';
            return null;
          },
          onFieldSubmitted: (_) => _aceptar(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _aceptar, child: const Text('Asignar')),
      ],
    );
  }
}
