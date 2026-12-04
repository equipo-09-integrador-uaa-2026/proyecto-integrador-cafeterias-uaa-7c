import 'package:flutter/material.dart';

import '../dispositivo/selector_imagen.dart';
import '../estado/proveedor_sesion.dart';
import '../modelos/categoria.dart';
import '../modelos/producto.dart';
import '../repositorios/administracion_repositorio.dart';
import '../repositorios/administracion_repositorio_prueba.dart';
import '../repositorios/error_datos.dart';
import '../validaciones/validaciones_producto.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/contenido_centrado.dart';

class PantallaFormularioProducto extends StatefulWidget {
  final String idEstablecimiento;
  final String nombreEstablecimiento;
  final AdministracionRepositorio administracion;

  // Si se recibe un producto, el formulario funciona en modo edición.
  final Producto? producto;

  // Acceso a la galería y la cámara. En las pruebas se reemplaza.
  final SelectorImagen selectorImagen;

  const PantallaFormularioProducto({
    super.key,
    required this.idEstablecimiento,
    required this.nombreEstablecimiento,
    this.administracion = const AdministracionRepositorioPrueba(),
    this.producto,
    this.selectorImagen = const SelectorImagenDispositivo(),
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
  ImagenElegida? _imagen;
  String? _errorImagen;

  bool get _editando => widget.producto != null;

  @override
  void initState() {
    super.initState();
    _categorias = widget.administracion.obtenerCategorias();

    final producto = widget.producto;
    if (producto != null) {
      _nombre.text = producto.nombre;
      _descripcion.text = producto.descripcion;
      _precio.text = (producto.precioCentavos / 100).toStringAsFixed(2);
      _disponible = producto.disponible;
    }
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

  Future<String> _crear(String token, String idCategoria, int precio) {
    return widget.administracion.crearProducto(
      token: token,
      idEstablecimiento: widget.idEstablecimiento,
      idCategoria: idCategoria,
      nombre: _nombre.text.trim(),
      descripcion: _descripcion.text.trim(),
      precioCentavos: precio,
      disponible: _disponible,
    );
  }

  Future<void> _editar(
    Producto producto,
    String token,
    String idCategoria,
    int precio,
  ) async {
    // Los ingredientes, alérgenos e imagen se conservan como estaban,
    // porque la API reemplaza todos los datos generales.
    await widget.administracion.editarProducto(
      token: token,
      idEstablecimiento: widget.idEstablecimiento,
      idProducto: producto.idProducto,
      idCategoria: idCategoria,
      nombre: _nombre.text.trim(),
      descripcion: _descripcion.text.trim(),
      ingredientes: producto.ingredientes,
      alergenos: producto.alergenos,
      imagenUrl: producto.imagenUrl,
    );

    // El precio y la disponibilidad solo se envían si cambiaron.
    final cambioPrecio = precio != producto.precioCentavos;
    final cambioDisponible = _disponible != producto.disponible;
    if (cambioPrecio || cambioDisponible) {
      await widget.administracion.cambiarMenu(
        token: token,
        idEstablecimiento: widget.idEstablecimiento,
        idProducto: producto.idProducto,
        precioCentavos: cambioPrecio ? precio : null,
        disponible: cambioDisponible ? _disponible : null,
      );
    }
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
    final precio = convertirPrecioACentavos(_precio.text);
    final producto = widget.producto;

    setState(() {
      _guardando = true;
      _error = null;
    });

    try {
      final String idProducto;
      if (producto == null) {
        idProducto = await _crear(token, idCategoria, precio);
      } else {
        await _editar(producto, token, idCategoria, precio);
        idProducto = producto.idProducto;
      }

      var mensaje = producto == null
          ? 'Producto guardado.'
          : 'Producto actualizado.';

      // La imagen se sube después de guardar los datos, como pide la API.
      // Si falla, el producto ya quedó guardado: se avisa y se cierra el
      // formulario para no crear el mismo producto dos veces.
      final imagen = _imagen;
      if (imagen != null) {
        try {
          await widget.administracion.subirImagen(
            token: token,
            idEstablecimiento: widget.idEstablecimiento,
            idProducto: idProducto,
            bytes: imagen.bytes,
            nombreArchivo: imagen.nombre,
          );
        } on ErrorDatos catch (error) {
          mensaje = '$mensaje No se pudo subir la imagen: ${error.mensaje}';
        } catch (_) {
          mensaje = '$mensaje No se pudo subir la imagen.';
        }
      }

      mensajero.showSnackBar(SnackBar(content: Text(mensaje)));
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

  Future<void> _elegirImagen(OrigenImagen origen) async {
    setState(() => _errorImagen = null);
    try {
      final imagen = await widget.selectorImagen.elegir(origen);
      // Si el usuario canceló, no se cambia nada.
      if (imagen == null || !mounted) return;

      final error = validarImagen(imagen.nombre, imagen.bytes.length);
      setState(() {
        if (error != null) {
          _errorImagen = error;
        } else {
          _imagen = imagen;
        }
      });
    } on ErrorDatos catch (error) {
      if (mounted) setState(() => _errorImagen = error.mensaje);
    }
  }

  Widget _seccionImagen() {
    final textos = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;
    final imagen = _imagen;
    final camaraDisponible = widget.selectorImagen.camaraDisponible;
    final urlActual = widget.producto?.imagenUrlCompleta;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Imagen del producto', style: textos.titleSmall),
        const SizedBox(height: 8),
        if (imagen == null && urlActual != null) ...[
          Text('Imagen actual', style: textos.bodySmall),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              urlActual,
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, pila) =>
                  const Text('No se pudo cargar la imagen actual.'),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (imagen != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              imagen.bytes,
              key: const Key('vista_previa_imagen'),
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, pila) =>
                  const Text('No se pudo mostrar la imagen.'),
            ),
          ),
          TextButton.icon(
            onPressed: () => setState(() => _imagen = null),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Quitar imagen'),
          ),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _elegirImagen(OrigenImagen.galeria),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Elegir de la galería'),
            ),
            if (camaraDisponible)
              OutlinedButton.icon(
                onPressed: () => _elegirImagen(OrigenImagen.camara),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Tomar foto'),
              ),
          ],
        ),
        if (!camaraDisponible) ...[
          const SizedBox(height: 4),
          Text(
            'La cámara solo está disponible en la app para celular. '
            'Aquí puedes elegir un archivo de imagen.',
            style: textos.bodySmall,
          ),
        ],
        if (_errorImagen != null) ...[
          const SizedBox(height: 4),
          Text(_errorImagen!, style: TextStyle(color: colores.error)),
        ],
        const SizedBox(height: 4),
        Text(
          'La imagen se sube al servidor al guardar el producto.',
          style: textos.bodySmall,
        ),
      ],
    );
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
    final textos = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar producto' : 'Nuevo producto'),
        actions: const [BotonCuenta()],
      ),
      body: ContenidoCentrado(
        child: Form(
          key: _formulario,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Establecimiento: ${widget.nombreEstablecimiento}',
                  style: textos.bodyMedium,
                ),
                if (_editando) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Vuelve a elegir la categoría del producto antes de guardar.',
                    style: textos.bodySmall,
                  ),
                ],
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
                _seccionImagen(),
                const SizedBox(height: 8),
                Text('* Campos obligatorios', style: textos.bodySmall),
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
        ),
      ),
    );
  }
}
