import '../modelos/analisis_catalogo.dart';

abstract class AnalisisCatalogoRepositorio {
  Future<AnalisisCatalogo> obtenerAnalisis({required String token});
}
