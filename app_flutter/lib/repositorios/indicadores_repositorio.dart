import '../modelos/indicadores.dart';

abstract class IndicadoresRepositorio {
  Future<Indicadores> obtenerIndicadores({
    required String token,
    required String idEstablecimiento,
  });
}
