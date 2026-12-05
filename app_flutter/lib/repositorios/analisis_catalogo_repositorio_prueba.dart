import '../modelos/analisis_catalogo.dart';
import 'analisis_catalogo_repositorio.dart';
import 'error_datos.dart';

class AnalisisCatalogoRepositorioPrueba implements AnalisisCatalogoRepositorio {
  const AnalisisCatalogoRepositorioPrueba();

  @override
  Future<AnalisisCatalogo> obtenerAnalisis({required String token}) async {
    throw const ErrorDatos(
      'El análisis del catálogo requiere la API y PostgreSQL.',
    );
  }
}
