import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../modelos/producto.dart';
import 'catalogo_repositorio.dart';
import 'error_datos.dart';

// Datos sintéticos. Los nombres de las cafeterías de Campus Central son reales;
// los establecimientos, productos y precios son inventados para el prototipo.
// Los ids de campus siguen el modelo de PostgreSQL: 1 Central, 2 Posta, 3 Sur.
class CatalogoRepositorioPrueba implements CatalogoRepositorio {
    static const List<Campus> _campus = [
    Campus(idCampus: 1, nombre: 'Campus Central'),
    Campus(idCampus: 2, nombre: 'Posta Zootécnica'),
    Campus(idCampus: 3, nombre: 'Campus Sur'),
  ];

  static const List<Cafeteria> _cafeterias = [
    // Campus Central
    Cafeteria(idCafeteria: '100', idCampus: 1, nombre: 'Edificio 47'),
    Cafeteria(idCafeteria: '101', idCampus: 1, nombre: 'Cafetería Central'),
    Cafeteria(idCafeteria: '102', idCampus: 1, nombre: 'Cafetería Sur'),
    Cafeteria(idCafeteria: '103', idCampus: 1, nombre: 'Infoteca'),
    Cafeteria(
      idCafeteria: '104',
      idCampus: 1,
      nombre: 'Cafetería Unidad Médica',
    ),
    Cafeteria(idCafeteria: '105', idCampus: 1, nombre: 'Cafetería Norte'),
    // Posta Zootécnica (inventada)
    Cafeteria(idCafeteria: '200', idCampus: 2, nombre: 'Cafetería La Posta'),
    // Campus Sur (inventada)
    Cafeteria(idCafeteria: '300', idCampus: 3, nombre: 'Cafetería Ingenierías'),
  ];

  static const List<Establecimiento> _establecimientos = [
    Establecimiento(
      idEstablecimiento: '10',
      idCafeteria: '100',
      idCampus: 1,
      nombre: 'Antojitos',
    ),
    Establecimiento(
      idEstablecimiento: '11',
      idCafeteria: '100',
      idCampus: 1,
      nombre: 'Café y postres',
    ),
    Establecimiento(
      idEstablecimiento: '12',
      idCafeteria: '101',
      idCampus: 1,
      nombre: 'Comida corrida',
    ),
    Establecimiento(
      idEstablecimiento: '13',
      idCafeteria: '102',
      idCampus: 1,
      nombre: 'Tortas y sándwiches',
    ),
    Establecimiento(
      idEstablecimiento: '14',
      idCafeteria: '103',
      idCampus: 1,
      nombre: 'Café y snacks',
    ),
    Establecimiento(
      idEstablecimiento: '15',
      idCafeteria: '104',
      idCampus: 1,
      nombre: 'Comida saludable',
    ),
    Establecimiento(
      idEstablecimiento: '16',
      idCafeteria: '105',
      idCampus: 1,
      nombre: 'Tacos y antojitos',
    ),
    Establecimiento(
      idEstablecimiento: '20',
      idCafeteria: '200',
      idCampus: 2,
      nombre: 'Gorditas',
    ),
    Establecimiento(
      idEstablecimiento: '30',
      idCafeteria: '300',
      idCampus: 3,
      nombre: 'Jugos y licuados',
    ),
  ];

  static const List<Producto> _productosIniciales = [
    // Antojitos (Edificio 47)
    Producto(
      idProducto: '1',
      idEstablecimiento: '10',
      idCampus: 1,
      nombre: 'Molletes',
      descripcion: 'Dos piezas con frijoles y queso gratinado.',
      alergenos: 'Gluten, lácteos',
      precioCentavos: 3500,
      disponible: true,
      ingredientes: ['Pan bolillo', 'Frijoles', 'Queso'],
    ),
    Producto(
      idProducto: '2',
      idEstablecimiento: '10',
      idCampus: 1,
      nombre: 'Enchiladas verdes',
      descripcion: 'Tres enchiladas de pollo con crema.',
      alergenos: 'Lácteos',
      precioCentavos: 5500,
      disponible: true,
      ingredientes: ['Tortilla', 'Pollo', 'Salsa verde', 'Crema'],
    ),
    Producto(
      idProducto: '3',
      idEstablecimiento: '10',
      idCampus: 1,
      nombre: 'Quesadilla',
      descripcion: 'Tortilla de maíz con queso.',
      alergenos: 'Lácteos',
      precioCentavos: 2500,
      disponible: false,
      ingredientes: ['Tortilla', 'Queso'],
    ),
    // Café y postres (Edificio 47)
    Producto(
      idProducto: '1',
      idEstablecimiento: '11',
      idCampus: 1,
      nombre: 'Café americano',
      descripcion: 'Vaso de 355 ml.',
      precioCentavos: 2000,
      disponible: true,
      ingredientes: ['Café'],
    ),
    Producto(
      idProducto: '2',
      idEstablecimiento: '11',
      idCampus: 1,
      nombre: 'Pay de queso',
      descripcion: 'Rebanada individual.',
      alergenos: 'Gluten, lácteos, huevo',
      precioCentavos: 3000,
      disponible: false,
      ingredientes: ['Queso crema', 'Galleta', 'Huevo'],
    ),
    // Comida corrida (Cafetería Central)
    Producto(
      idProducto: '1',
      idEstablecimiento: '12',
      idCampus: 1,
      nombre: 'Comida del día',
      descripcion: 'Sopa, guisado, arroz y agua fresca.',
      precioCentavos: 6500,
      disponible: true,
      ingredientes: ['Sopa', 'Guisado', 'Arroz', 'Agua fresca'],
    ),
    // Tortas y sándwiches (Cafetería Sur)
    Producto(
      idProducto: '1',
      idEstablecimiento: '13',
      idCampus: 1,
      nombre: 'Torta de jamón',
      descripcion: 'Con aguacate, jitomate y frijoles.',
      alergenos: 'Gluten',
      precioCentavos: 4000,
      disponible: true,
      ingredientes: ['Telera', 'Jamón', 'Aguacate', 'Jitomate', 'Frijoles'],
    ),
    // Café y snacks (Infoteca)
    Producto(
      idProducto: '1',
      idEstablecimiento: '14',
      idCampus: 1,
      nombre: 'Capuchino',
      descripcion: 'Vaso de 355 ml.',
      alergenos: 'Lácteos',
      precioCentavos: 3500,
      disponible: true,
      ingredientes: ['Café', 'Leche'],
    ),
    // Comida saludable (Cafetería Unidad Médica)
    Producto(
      idProducto: '1',
      idEstablecimiento: '15',
      idCampus: 1,
      nombre: 'Ensalada de pollo',
      descripcion: 'Lechuga, pollo a la plancha y aderezo aparte.',
      precioCentavos: 6000,
      disponible: true,
      ingredientes: ['Lechuga', 'Pollo', 'Jitomate', 'Pepino'],
    ),
    // Tacos y antojitos (Cafetería Norte)
    Producto(
      idProducto: '1',
      idEstablecimiento: '16',
      idCampus: 1,
      nombre: 'Tacos de guisado',
      descripcion: 'Orden de tres tacos.',
      precioCentavos: 4500,
      disponible: true,
      ingredientes: ['Tortilla', 'Guisado del día'],
    ),
    // Gorditas (Posta Zootécnica)
    Producto(
      idProducto: '1',
      idEstablecimiento: '20',
      idCampus: 2,
      nombre: 'Gordita de chicharrón',
      descripcion: 'Gordita de maíz rellena.',
      precioCentavos: 2000,
      disponible: true,
      ingredientes: ['Masa de maíz', 'Chicharrón'],
    ),
    // Jugos y licuados (Campus Sur)
    Producto(
      idProducto: '1',
      idEstablecimiento: '30',
      idCampus: 3,
      nombre: 'Jugo verde',
      descripcion: 'Vaso de 500 ml.',
      precioCentavos: 3000,
      disponible: true,
      ingredientes: ['Nopal', 'Piña', 'Apio'],
    ),
  ];

  // Copia en memoria de los productos. Refleja los cambios del modo de
  // prueba mientras la app está abierta; se pierde al cerrarla o recargarla.
  static final List<Producto> _productos = List.of(_productosIniciales);
  static int _siguienteId = 1;

  // Regresa los productos de ejemplo a su estado inicial (para las pruebas).
  static void reiniciar() {
    _productos
      ..clear()
      ..addAll(_productosIniciales);
    _siguienteId = 1;
  }

  static int _buscar(String idEstablecimiento, String idProducto) =>
      _productos.indexWhere(
        (p) =>
            p.idEstablecimiento == idEstablecimiento &&
            p.idProducto == idProducto,
      );

  static Producto _copiar(
    Producto p, {
    String? nombre,
    String? descripcion,
    String? alergenos,
    int? precioCentavos,
    bool? disponible,
    List<String>? ingredientes,
  }) {
    return Producto(
      idProducto: p.idProducto,
      idEstablecimiento: p.idEstablecimiento,
      idCampus: p.idCampus,
      nombre: nombre ?? p.nombre,
      descripcion: descripcion ?? p.descripcion,
      alergenos: alergenos ?? p.alergenos,
      imagenUrl: p.imagenUrl,
      imagenUrlCompleta: p.imagenUrlCompleta,
      precioCentavos: precioCentavos ?? p.precioCentavos,
      disponible: disponible ?? p.disponible,
      ingredientes: ingredientes ?? p.ingredientes,
    );
  }

  static void cambiarMenuEnMemoria({
    required String idEstablecimiento,
    required String idProducto,
    int? precioCentavos,
    bool? disponible,
  }) {
    final i = _buscar(idEstablecimiento, idProducto);
    if (i == -1) return;
    _productos[i] = _copiar(
      _productos[i],
      precioCentavos: precioCentavos,
      disponible: disponible,
    );
  }

  static void editarEnMemoria({
    required String idEstablecimiento,
    required String idProducto,
    required String nombre,
    required String descripcion,
    required List<String> ingredientes,
    required String alergenos,
  }) {
    final i = _buscar(idEstablecimiento, idProducto);
    if (i == -1) return;
    _productos[i] = _copiar(
      _productos[i],
      nombre: nombre,
      descripcion: descripcion,
      ingredientes: ingredientes,
      alergenos: alergenos,
    );
  }

  static String agregarEnMemoria({
    required String idEstablecimiento,
    required String nombre,
    required String descripcion,
    required int precioCentavos,
    required bool disponible,
  }) {
    final establecimiento = _establecimientos.firstWhere(
      (e) => e.idEstablecimiento == idEstablecimiento,
      orElse: () => _establecimientos.first,
    );
    final id = 'nuevo-${_siguienteId++}';
    _productos.add(
      Producto(
        idProducto: id,
        idEstablecimiento: idEstablecimiento,
        idCampus: establecimiento.idCampus,
        nombre: nombre,
        descripcion: descripcion,
        precioCentavos: precioCentavos,
        disponible: disponible,
      ),
    );
    return id;
  }
  
  @override
  Future<List<Campus>> obtenerCampus() async => _campus;

  @override
  Future<List<Cafeteria>> obtenerCafeterias(int idCampus) async =>
      _cafeterias.where((c) => c.idCampus == idCampus).toList();

  @override
  Future<List<Establecimiento>> obtenerEstablecimientos(
    String idCafeteria,
  ) async =>
      _establecimientos.where((e) => e.idCafeteria == idCafeteria).toList();

  @override
  Future<Establecimiento> obtenerEstablecimiento(
    String idEstablecimiento,
  ) async {
    for (final establecimiento in _establecimientos) {
      if (establecimiento.idEstablecimiento == idEstablecimiento) {
        return establecimiento;
      }
    }
    throw const ErrorDatos('No se encontró el establecimiento.');
  }

  @override
  Future<List<Establecimiento>> obtenerTodosLosEstablecimientos() async =>
      _establecimientos;

  @override
  Future<List<Producto>> obtenerProductos({
    required int idCampus,
    required String idEstablecimiento,
  }) async => _productos
      .where(
        (p) =>
            p.idCampus == idCampus && p.idEstablecimiento == idEstablecimiento,
      )
      .toList();
}
