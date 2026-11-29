import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../modelos/categoria.dart';
import '../repositorios/administracion_repositorio.dart';
import '../repositorios/administracion_repositorio_prueba.dart';
import '../repositorios/error_datos.dart';
import '../validaciones/validaciones_producto.dart';

class PantallaFormularioProducto extends StatefulWidget {
  final String idEstablecimiento;
  final String nombreEstablecimiento;
  final AdministracionRepositorio administracion;

  const PantallaFormularioProducto({
    super.key,
    required this.idEstablecimiento,
    required this.nombreEstablecimiento,
    this.administracion = const AdministracionRepositorioPrueba(),
  });

  @override
  State<PantallaFormularioProducto> createState() =>
      _PantallaFormularioProductoState();
}

class _PantallaFormularioProductoState
    extends State<PantallaFormularioProducto> {
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _descripcion = TextEditingController();
  final _precio = TextEditingController();
  bool _disponible = true;
  String? _idCategoria;
  late Future<List<Categoria>> _categorias;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _categorias = widget.administracion.obtenerCategorias();
  }

  @override
  void dispose() {
    _nombre.dispose();
    _descripcion.dispose();
    _precio.dispose();
    super.dispose();
  }

  void _recargarCategorias() {
    setState(() {
      _categorias = widget.administracion.obtenerCategorias();
    });
  }

  Future<void> _guardar() async {
    if (!_formulario.currentState!.validate()) return;

    final idCategoria = _idCategoria;
    if (idCategoria == null) {
      setState(() => _error = 'Elige una categoría.');
      return;
    }

    final token = ProveedorSesion.deOpcional(context)?.token;
    if (token == null) {
      setState(() => _error = 'Tu sesión expiró. Vuelve a iniciar sesión.');
      return;
    }

    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);

    setState(() {
      _guardando = true;
      _error = null;
    });

    try {
      await widget.administracion.crearProducto(
        token: token,
        idEstablecimiento: widget.idEstablecimiento,
        idCategoria: idCategoria,
        nombre: _nombre.text.trim(),
        descripcion: _descripcion.text.trim(),
        precioCentavos: convertirPrecioACentavos(_precio.text),
        disponible: _disponible,
      );
      mensajero.showSnackBar(
        const SnackBar(content: Text('Producto guardado.')),
      );
      navegador.pop(true);
    } on ErrorDatos catch (error) {
      if (mounted) setState(() => _error = error.mensaje);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No se pudo guardar el producto. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Widget _campoCategoria() {
    return FutureBuilder<List<Categoria>>(
      future: _categorias,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: LinearProgressIndicator(),
          );
        }

        if (estado.hasError) {
          return Row(
            children: [
              const Expanded(
                child: Text('No se pudieron cargar las categorías.'),
              ),
              TextButton(
                onPressed: _recargarCategorias,
                child: const Text('Reintentar'),
              ),
            ],
          );
        }

        final categorias = estado.data!;
        return DropdownButtonFormField<String>(
          initialValue: _idCategoria,
          decoration: const InputDecoration(
            labelText: 'Categoría *',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final categoria in categorias)
              DropdownMenuItem(
                value: categoria.idCategoria,
                child: Text(categoria.nombre),
              ),
          ],
          onChanged: (valor) => setState(() => _idCategoria = valor),
          validator: (valor) => valor == null ? 'Elige una categoría.' : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo producto')),
      body: Form(
        key: _formulario,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Establecimiento: ${widget.nombreEstablecimiento}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nombre,
              decoration: const InputDecoration(
                labelText: 'Nombre *',
                border: OutlineInputBorder(),
              ),
              maxLength: largoMaximoNombre,
              validator: validarNombre,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descripcion,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
              ),
              maxLength: largoMaximoDescripcion,
              maxLines: 3,
              validator: validarDescripcion,
            ),
            const SizedBox(height: 8),
            _campoCategoria(),
            const SizedBox(height: 16),
            TextFormField(
              controller: _precio,
              decoration: const InputDecoration(
                labelText: 'Precio *',
                prefixText: '\$ ',
                hintText: '35.50',
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: validarPrecio,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Disponible'),
              value: _disponible,
              onChanged: (valor) => setState(() => _disponible = valor),
            ),
            const SizedBox(height: 8),
            Text(
              '* Campos obligatorios',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: TextStyle(color: colores.error)),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _guardando ? null : _guardar,
              icon: const Icon(Icons.save),
              label: Text(_guardando ? 'Guardando...' : 'Guardar producto'),
            ),
          ],
        ),
      ),
    );
  }
}
