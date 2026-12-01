import '../modelos/pregunta.dart';
import 'foros_repositorio.dart';

// Datos sintéticos para usar la app sin API. Publicar no guarda nada.
class ForosRepositorioPrueba implements ForosRepositorio {
  const ForosRepositorioPrueba();

  static const String _general = 'general';

  static const Map<String, List<Pregunta>> _preguntasPorForo = {
    _general: [
      Pregunta(
        idPregunta: 'p1',
        autor: 'Ana',
        texto: '¿Puedo pagar con tarjeta?',
        respuestas: [
          Respuesta(
            idRespuesta: 'r1',
            autor: 'Administración',
            texto:
                'El pago se hace en el mostrador; las formas de pago '
                'dependen de cada establecimiento.',
          ),
        ],
      ),
      Pregunta(
        idPregunta: 'p2',
        autor: 'Luis',
        texto: '¿Las cafeterías abren en vacaciones?',
      ),
    ],
    // Antojitos (Edificio 47)
    '10': [
      Pregunta(
        idPregunta: 'p3',
        autor: 'Mariana',
        texto: '¿Los molletes llevan chorizo?',
        respuestas: [
          Respuesta(
            idRespuesta: 'r2',
            autor: 'Antojitos',
            texto: 'No, solo llevan frijoles y queso.',
          ),
        ],
      ),
    ],
    // Café y postres (Edificio 47)
    '11': [
      Pregunta(
        idPregunta: 'p4',
        autor: 'Diego',
        texto: '¿Tienen leche deslactosada?',
      ),
    ],
  };

  @override
  Future<List<Pregunta>> obtenerPreguntas({String? idEstablecimiento}) async =>
      _preguntasPorForo[idEstablecimiento ?? _general] ?? [];

  @override
  Future<void> publicarPregunta({
    required String token,
    String? idEstablecimiento,
    required String texto,
  }) async {}

  @override
  Future<void> publicarRespuesta({
    required String token,
    required String idPregunta,
    required String texto,
  }) async {}
}
