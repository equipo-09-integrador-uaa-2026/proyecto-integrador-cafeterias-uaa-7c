import 'dart:typed_data';
import '../modelos/categoria.dart';

// Operaciones del responsable de un establecimiento.
// La API valida en cada operación que el usuario tenga permiso.
abstract class AdministracionRepositorio {
  Future<List<Categoria>> obtenerCategorias();

  // Devuelve el identificador del producto creado.
  Future<String> crearProducto({
    required String token,
    required String idEstablecimiento,
    required String idCategoria,
    required String nombre,
    required String descripcion,
    required int precioCentavos,
    required bool disponible,
  });

  // Reemplaza los datos generales. El precio y la disponibilidad
  // se cambian con cambiarMenu.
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
  });

  Future<void> cambiarMenu({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    int? precioCentavos,
    bool? disponible,
  });

  // Sube la imagen del producto y devuelve la ruta que guardó la API
  // (por ejemplo, /media/productos/abc.webp).
  Future<String> subirImagen({
    required String token,
    required String idEstablecimiento,
    required String idProducto,
    required Uint8List bytes,
    required String nombreArchivo,
  });
}
