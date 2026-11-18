import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../modelos/pregunta.dart';
import '../modelos/producto.dart';

abstract class CatalogoRepositorio {
  List<Campus> obtenerCampus();

  List<Cafeteria> obtenerCafeterias(int idCampus);

  List<Establecimiento> obtenerEstablecimientos(int idCafeteria);

  List<Producto> obtenerProductos(int idEstablecimiento);

  List<Pregunta> obtenerPreguntasGlobales();

  List<Pregunta> obtenerPreguntasDeEstablecimiento(int idEstablecimiento);
}
