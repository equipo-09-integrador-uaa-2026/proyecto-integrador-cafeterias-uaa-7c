import '../modelos/categoria.dart';
import 'administracion_repositorio.dart';
import 'dart:typed_data';

// Se usa cuando la app corre sin API. Acepta las operaciones sin guardar nada.
class AdministracionRepositorioPrueba implements AdministracionRepositorio {
  const AdministracionRepositorioPrueba();

  static const List<Categoria> categorias = [
    Categoria(idCategoria: 'cat-1', nombre: 'Comida'),
    Categoria(idCategoria: 'cat-2', nombre: 'Bebidas'),
    Categoria(idCategoria: 'cat-3', nombre: 'Postres'),
  ];

  @override
  Future<List<Categoria>> obtenerCategorias() async => categorias;

  @override
  Future<String> crearProducto({
    required String token,
    required String idEstablecimiento,
    required String idCategoria,
    required String nombre,
    required String descripcion,
    required int precioCentavos,
    required bool disponible,
  }) async => 'producto-prueba-nuevo';

  @override
  Future<void> editarProducto({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    required String idCategoria,
    required String nombre,
    required String descripcion,
    required List<String> ingredientes,
    required String alergenos,
    required String? imagenUrl,
  }) async {}

  @override
  Future<void> cambiarMenu({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    int? precioCentavos,
    bool? disponible,
  }) async {}

  @override
  Future<String> subirImagen({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    required Uint8List bytes,
    required String nombreArchivo,
  }) async => '/media/productos/prueba.webp';
}
