class Respuesta {
  final String autor;
  final String texto;

  const Respuesta({required this.autor, required this.texto});
}

class Pregunta {
  final int idPregunta;
  final String? idEstablecimiento;
  final String autor;
  final String texto;
  final List<Respuesta> respuestas;

  const Pregunta({
    required this.idPregunta,
    this.idEstablecimiento,
    required this.autor,
    required this.texto,
    this.respuestas = const [],
  });

  bool get esGlobal => idEstablecimiento == null;
}
