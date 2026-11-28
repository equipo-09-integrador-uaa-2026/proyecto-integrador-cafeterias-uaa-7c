import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../modelos/pregunta.dart';
import '../modelos/producto.dart';

abstract class CatalogoRepositorio {
  Future<List<Campus>> obtenerCampus();

  Future<List<Cafeteria>> obtenerCafeterias(int idCampus);

  Future<List<Establecimiento>> obtenerEstablecimientos(String idCafeteria);

  Future<Establecimiento> obtenerEstablecimiento(String idEstablecimiento);

  Future<List<Producto>> obtenerProductos({
    required int idCampus,
    required String idEstablecimiento,
  });

  Future<List<Pregunta>> obtenerPreguntasGlobales();

  Future<List<Pregunta>> obtenerPreguntasDeEstablecimiento(
    String idEstablecimiento,
  );
}
