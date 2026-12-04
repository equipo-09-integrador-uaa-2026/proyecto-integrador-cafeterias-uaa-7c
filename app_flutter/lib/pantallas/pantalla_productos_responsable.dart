import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../modelos/establecimiento.dart';
import '../modelos/producto.dart';
import '../repositorios/administracion_repositorio.dart';
import '../repositorios/administracion_repositorio_prueba.dart';
import '../repositorios/catalogo_repositorio.dart';
import '../repositorios/error_datos.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';
import '../widgets/tarjeta_producto.dart';
import 'pantalla_formulario_producto.dart';

class PantallaProductosResponsable extends StatefulWidget {
  final CatalogoRepositorio repositorio;
  final AdministracionRepositorio administracion;
  final Establecimiento establecimiento;

  const PantallaProductosResponsable({
    super.key,
    required this.repositorio,
    required this.establecimiento,
    this.administracion = const AdministracionRepositorioPrueba(),
  });

  @override
  State<PantallaProductosResponsable> createState() =>
      _PantallaProductosResponsableState();
}

class _PantallaProductosResponsableState
    extends State<PantallaProductosResponsable> {
  // Al cambiar este número, la lista se vuelve a cargar desde la API.
  int _version = 0;

  // Productos cuyo cambio de disponibilidad se está enviando.
  final Set<String> _cambiando = {};

  void _recargar() => setState(() => _version++);

  Future<void> _abrirFormulario([Producto? producto]) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PantallaFormularioProducto(
          idEstablecimiento: widget.establecimiento.idEstablecimiento,
          nombreEstablecimiento: widget.establecimiento.nombre,
          administracion: widget.administracion,
          producto: producto,
        ),
      ),
    );
    if (guardado == true) _recargar();
  }

  Future<void> _cambiarDisponible(Producto producto, bool disponible) async {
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

    setState(() => _cambiando.add(producto.idProducto));

    try {
      await widget.administracion.cambiarMenu(
        token: token,
        idEstablecimiento: widget.establecimiento.idEstablecimiento,
        idProducto: producto.idProducto,
        disponible: disponible,
      );
      mensajero.showSnackBar(
        SnackBar(
          content: Text(
            disponible
                ? '${producto.nombre} ahora está disponible.'
                : '${producto.nombre} ya no está disponible.',
          ),
        ),
      );
      if (mounted) _recargar();
    } on ErrorDatos catch (error) {
      mensajero.showSnackBar(SnackBar(content: Text(error.mensaje)));
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(content: Text('No se pudo cambiar la disponibilidad.')),
      );
    } finally {
      if (mounted) setState(() => _cambiando.remove(producto.idProducto));
    }
  }

  @override
  Widget build(BuildContext context) {
    final establecimiento = widget.establecimiento;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos'),
        actions: const [BotonCuenta()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirFormulario,
        icon: const Icon(Icons.add),
        label: const Text('Agregar producto'),
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<List<Producto>>(
          key: ValueKey(_version),
          cargar: () => widget.repositorio.obtenerProductos(
            idCampus: establecimiento.idCampus,
            idEstablecimiento: establecimiento.idEstablecimiento,
          ),
          construir: (context, productos) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              if (productos.isEmpty)
                const Center(child: Text('Aún no hay productos registrados.'))
              else
                for (final producto in productos) ...[
                  TarjetaProducto(
                    nombre: producto.nombre,
                    descripcion: producto.descripcion,
                    precio: producto.precioPesos,
                    disponible: producto.disponible,
                    ingredientes: producto.ingredientes,
                    imagenUrl: producto.imagenUrlCompleta,
                  ),
                  SwitchListTile(
                    secondary: IconButton(
                      tooltip: 'Editar ${producto.nombre}',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _abrirFormulario(producto),
                    ),
                    title: const Text('Disponible'),
                    value: producto.disponible,
                    onChanged: _cambiando.contains(producto.idProducto)
                        ? null
                        : (valor) => _cambiarDisponible(producto, valor),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        ),
      ),
    );
  }
}
