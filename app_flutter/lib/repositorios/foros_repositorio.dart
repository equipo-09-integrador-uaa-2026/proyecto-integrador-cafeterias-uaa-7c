import '../modelos/pregunta.dart';

// Cuando idEstablecimiento es null, se trata del foro general.
abstract class ForosRepositorio {
  Future<List<Pregunta>> obtenerPreguntas({String? idEstablecimiento});

  Future<void> publicarPregunta({
    required String token,
    String? idEstablecimiento,
    required String texto,
  });

  Future<void> publicarRespuesta({
    required String token,
    required String idPregunta,
    required String texto,
  });
}
