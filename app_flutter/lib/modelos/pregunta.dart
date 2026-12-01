class Respuesta {
  final String idRespuesta;
  final String autor;
  final String texto;

  const Respuesta({
    required this.idRespuesta,
    required this.autor,
    required this.texto,
  });

  factory Respuesta.desdeJson(Map<String, dynamic> json) {
    return Respuesta(
      idRespuesta: json['id_respuesta'].toString(),
      autor: json['autor'] as String,
      texto: json['contenido'] as String,
    );
  }
}

class Pregunta {
  final String idPregunta;
  final String autor;
  final String texto;
  final List<Respuesta> respuestas;

  const Pregunta({
    required this.idPregunta,
    required this.autor,
    required this.texto,
    this.respuestas = const [],
  });

  // La API manda las respuestas por separado, así que se reciben aparte.
  factory Pregunta.desdeJson(
    Map<String, dynamic> json,
    List<Respuesta> respuestas,
  ) {
    return Pregunta(
      idPregunta: json['id_pregunta'].toString(),
      autor: json['autor'] as String,
      texto: json['contenido'] as String,
      respuestas: respuestas,
    );
  }
}
