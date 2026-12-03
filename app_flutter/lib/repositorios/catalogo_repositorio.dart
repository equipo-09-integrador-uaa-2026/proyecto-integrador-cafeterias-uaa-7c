import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../modelos/producto.dart';

abstract class CatalogoRepositorio {
  Future<List<Campus>> obtenerCampus();

  Future<List<Cafeteria>> obtenerCafeterias(int idCampus);

  Future<List<Establecimiento>> obtenerEstablecimientos(String idCafeteria);

  Future<Establecimiento> obtenerEstablecimiento(String idEstablecimiento);

  Future<List<Establecimiento>> obtenerTodosLosEstablecimientos();

  Future<List<Producto>> obtenerProductos({
    required int idCampus,
    required String idEstablecimiento,
  });
}
