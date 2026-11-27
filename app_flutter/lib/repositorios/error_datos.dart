class ErrorDatos implements Exception {
  final String mensaje;

  const ErrorDatos(this.mensaje);

  @override
  String toString() => mensaje;
}
