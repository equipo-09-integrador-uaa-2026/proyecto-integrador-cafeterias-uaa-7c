import '../modelos/indicadores.dart';
import 'indicadores_repositorio.dart';

// Indicadores ficticios para pruebas y demostración sin API.
class IndicadoresRepositorioPrueba implements IndicadoresRepositorio {
  static const List<int> _cantidades = [2, 0, 3, 1, 4, 0, 2];

  static const List<ProductoVendido> _productos = [
    ProductoVendido(nombre: 'Molletes', unidades: 5),
    ProductoVendido(nombre: 'Enchiladas verdes', unidades: 3),
    ProductoVendido(nombre: 'Quesadilla', unidades: 1),
  ];

  const IndicadoresRepositorioPrueba();

  @override
  Future<Indicadores> obtenerIndicadores({
    required String token,
    required String idEstablecimiento,
  }) async {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final desde = hoy.subtract(const Duration(days: 6));
    final conDatos = idEstablecimiento == '10';

    return Indicadores(
      desde: desde,
      hasta: hoy,
      pedidosPorDia: [
        for (var i = 0; i < 7; i++)
          PedidosDia(
            fecha: desde.add(Duration(days: i)),
            cantidad: conDatos ? _cantidades[i] : 0,
          ),
      ],
      productosMasVendidos: conDatos ? _productos : const [],
    );
  }
}
