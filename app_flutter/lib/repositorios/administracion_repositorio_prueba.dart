import '../modelos/categoria.dart';
import 'administracion_repositorio.dart';
import 'catalogo_repositorio_prueba.dart';
import 'dart:typed_data';

// Se usa cuando la app corre sin API. Aplica los cambios en la copia en
// memoria del catálogo de prueba, que se pierde al cerrar la app.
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
  }) async => CatalogoRepositorioPrueba.agregarEnMemoria(
    idEstablecimiento: idEstablecimiento,
    nombre: nombre,
    descripcion: descripcion,
    precioCentavos: precioCentavos,
    disponible: disponible,
  );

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
  }) async {
    CatalogoRepositorioPrueba.editarEnMemoria(
      idEstablecimiento: idEstablecimiento,
      idProducto: idProducto,
      nombre: nombre,
      descripcion: descripcion,
      ingredientes: ingredientes,
      alergenos: alergenos,
    );
  }

  @override
  Future<void> cambiarMenu({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    int? precioCentavos,
    bool? disponible,
  }) async {
    CatalogoRepositorioPrueba.cambiarMenuEnMemoria(
      idEstablecimiento: idEstablecimiento,
      idProducto: idProducto,
      precioCentavos: precioCentavos,
      disponible: disponible,
    );
  }

  @override
  Future<String> subirImagen({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    required Uint8List bytes,
    required String nombreArchivo,
  }) async => '/media/productos/prueba.webp';
}
