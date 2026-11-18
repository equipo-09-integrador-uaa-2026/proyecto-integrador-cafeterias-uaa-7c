import '../modelos/cafeteria.dart';
import '../modelos/campus.dart';
import '../modelos/establecimiento.dart';
import '../modelos/producto.dart';
import 'catalogo_repositorio.dart';
import '../modelos/pregunta.dart';

// Datos sintéticos. Los nombres de las cafeterías de Campus Central son reales;
// los establecimientos, productos y precios son inventados para el prototipo.
class CatalogoRepositorioPrueba implements CatalogoRepositorio {
  static const List<Campus> _campus = [
    Campus(idCampus: 1, nombre: 'Central'),
    Campus(idCampus: 2, nombre: 'Sur'),
    Campus(idCampus: 3, nombre: 'Posta'),
  ];

  static const List<Cafeteria> _cafeterias = [
    // Campus Central
    Cafeteria(idCafeteria: 100, idCampus: 1, nombre: 'Edificio 47'),
    Cafeteria(idCafeteria: 101, idCampus: 1, nombre: 'Cafetería Central'),
    Cafeteria(idCafeteria: 102, idCampus: 1, nombre: 'Cafetería Sur'),
    Cafeteria(idCafeteria: 103, idCampus: 1, nombre: 'Infoteca'),
    Cafeteria(idCafeteria: 104, idCampus: 1, nombre: 'Cafetería Unidad Médica'),
    Cafeteria(idCafeteria: 105, idCampus: 1, nombre: 'Cafetería Norte'),
    // Campus Sur (inventada)
    Cafeteria(idCafeteria: 200, idCampus: 2, nombre: 'Cafetería Ingenierías'),
    // Posta (inventada)
    Cafeteria(idCafeteria: 300, idCampus: 3, nombre: 'Cafetería La Posta'),
  ];

  static const List<Establecimiento> _establecimientos = [
    Establecimiento(
      idEstablecimiento: 10,
      idCafeteria: 100,
      idCampus: 1,
      nombre: 'Antojitos',
    ),
    Establecimiento(
      idEstablecimiento: 11,
      idCafeteria: 100,
      idCampus: 1,
      nombre: 'Café y postres',
    ),
    Establecimiento(
      idEstablecimiento: 12,
      idCafeteria: 101,
      idCampus: 1,
      nombre: 'Comida corrida',
    ),
    Establecimiento(
      idEstablecimiento: 13,
      idCafeteria: 102,
      idCampus: 1,
      nombre: 'Tortas y sándwiches',
    ),
    Establecimiento(
      idEstablecimiento: 14,
      idCafeteria: 103,
      idCampus: 1,
      nombre: 'Café y snacks',
    ),
    Establecimiento(
      idEstablecimiento: 15,
      idCafeteria: 104,
      idCampus: 1,
      nombre: 'Comida saludable',
    ),
    Establecimiento(
      idEstablecimiento: 16,
      idCafeteria: 105,
      idCampus: 1,
      nombre: 'Tacos y antojitos',
    ),
    Establecimiento(
      idEstablecimiento: 20,
      idCafeteria: 200,
      idCampus: 2,
      nombre: 'Jugos y licuados',
    ),
    Establecimiento(
      idEstablecimiento: 30,
      idCafeteria: 300,
      idCampus: 3,
      nombre: 'Gorditas',
    ),
  ];

  static const List<Producto> _productos = [
    // Antojitos (Edificio 47)
    Producto(
      idProducto: 1,
      idEstablecimiento: 10,
      idCampus: 1,
      nombre: 'Molletes',
      descripcion: 'Dos piezas con frijoles y queso gratinado.',
      precioCentavos: 3500,
      disponible: true,
      ingredientes: ['Pan bolillo', 'Frijoles', 'Queso'],
    ),
    Producto(
      idProducto: 2,
      idEstablecimiento: 10,
      idCampus: 1,
      nombre: 'Enchiladas verdes',
      descripcion: 'Tres enchiladas de pollo con crema.',
      precioCentavos: 5500,
      disponible: true,
      ingredientes: ['Tortilla', 'Pollo', 'Salsa verde', 'Crema'],
    ),
    Producto(
      idProducto: 3,
      idEstablecimiento: 10,
      idCampus: 1,
      nombre: 'Quesadilla',
      descripcion: 'Tortilla de maíz con queso.',
      precioCentavos: 2500,
      disponible: false,
      ingredientes: ['Tortilla', 'Queso'],
    ),
    // Café y postres (Edificio 47)
    Producto(
      idProducto: 1,
      idEstablecimiento: 11,
      idCampus: 1,
      nombre: 'Café americano',
      descripcion: 'Vaso de 355 ml.',
      precioCentavos: 2000,
      disponible: true,
      ingredientes: ['Café'],
    ),
    Producto(
      idProducto: 2,
      idEstablecimiento: 11,
      idCampus: 1,
      nombre: 'Pay de queso',
      descripcion: 'Rebanada individual.',
      precioCentavos: 3000,
      disponible: false,
      ingredientes: ['Queso crema', 'Galleta', 'Huevo'],
    ),
    // Comida corrida (Cafetería Central)
    Producto(
      idProducto: 1,
      idEstablecimiento: 12,
      idCampus: 1,
      nombre: 'Comida del día',
      descripcion: 'Sopa, guisado, arroz y agua fresca.',
      precioCentavos: 6500,
      disponible: true,
      ingredientes: ['Sopa', 'Guisado', 'Arroz', 'Agua fresca'],
    ),
    // Tortas y sándwiches (Cafetería Sur)
    Producto(
      idProducto: 1,
      idEstablecimiento: 13,
      idCampus: 1,
      nombre: 'Torta de jamón',
      descripcion: 'Con aguacate, jitomate y frijoles.',
      precioCentavos: 4000,
      disponible: true,
      ingredientes: ['Telera', 'Jamón', 'Aguacate', 'Jitomate', 'Frijoles'],
    ),
    // Café y snacks (Infoteca)
    Producto(
      idProducto: 1,
      idEstablecimiento: 14,
      idCampus: 1,
      nombre: 'Capuchino',
      descripcion: 'Vaso de 355 ml.',
      precioCentavos: 3500,
      disponible: true,
      ingredientes: ['Café', 'Leche'],
    ),
    // Comida saludable (Cafetería Unidad Médica)
    Producto(
      idProducto: 1,
      idEstablecimiento: 15,
      idCampus: 1,
      nombre: 'Ensalada de pollo',
      descripcion: 'Lechuga, pollo a la plancha y aderezo aparte.',
      precioCentavos: 6000,
      disponible: true,
      ingredientes: ['Lechuga', 'Pollo', 'Jitomate', 'Pepino'],
    ),
    // Tacos y antojitos (Cafetería Norte)
    Producto(
      idProducto: 1,
      idEstablecimiento: 16,
      idCampus: 1,
      nombre: 'Tacos de guisado',
      descripcion: 'Orden de tres tacos.',
      precioCentavos: 4500,
      disponible: true,
      ingredientes: ['Tortilla', 'Guisado del día'],
    ),
    // Jugos y licuados (Campus Sur)
    Producto(
      idProducto: 1,
      idEstablecimiento: 20,
      idCampus: 2,
      nombre: 'Jugo verde',
      descripcion: 'Vaso de 500 ml.',
      precioCentavos: 3000,
      disponible: true,
      ingredientes: ['Nopal', 'Piña', 'Apio'],
    ),
    // Gorditas (Posta)
    Producto(
      idProducto: 1,
      idEstablecimiento: 30,
      idCampus: 3,
      nombre: 'Gordita de chicharrón',
      descripcion: 'Gordita de maíz rellena.',
      precioCentavos: 2000,
      disponible: true,
      ingredientes: ['Masa de maíz', 'Chicharrón'],
    ),
  ];

  static const List<Pregunta> _preguntas = [
    // Foro global
    Pregunta(
      idPregunta: 1,
      autor: 'Ana',
      texto: '¿Puedo pagar con tarjeta?',
      respuestas: [
        Respuesta(
          autor: 'Administración',
          texto:
              'El pago se hace en el mostrador; las formas de pago '
              'dependen de cada establecimiento.',
        ),
      ],
    ),
    Pregunta(
      idPregunta: 2,
      autor: 'Luis',
      texto: '¿Las cafeterías abren en vacaciones?',
    ),
    // Foro de Antojitos (Edificio 47)
    Pregunta(
      idPregunta: 3,
      idEstablecimiento: 10,
      autor: 'Mariana',
      texto: '¿Los molletes llevan chorizo?',
      respuestas: [
        Respuesta(
          autor: 'Antojitos',
          texto: 'No, solo llevan frijoles y queso.',
        ),
      ],
    ),
    // Foro de Café y postres (Edificio 47)
    Pregunta(
      idPregunta: 4,
      idEstablecimiento: 11,
      autor: 'Diego',
      texto: '¿Tienen leche deslactosada?',
    ),
  ];

  @override
  List<Campus> obtenerCampus() => _campus;

  @override
  List<Cafeteria> obtenerCafeterias(int idCampus) =>
      _cafeterias.where((c) => c.idCampus == idCampus).toList();

  @override
  List<Establecimiento> obtenerEstablecimientos(int idCafeteria) =>
      _establecimientos.where((e) => e.idCafeteria == idCafeteria).toList();

  @override
  List<Producto> obtenerProductos(int idEstablecimiento) => _productos
      .where((p) => p.idEstablecimiento == idEstablecimiento)
      .toList();

  
  @override
  List<Pregunta> obtenerPreguntasGlobales() =>
      _preguntas.where((p) => p.esGlobal).toList();

  @override
  List<Pregunta> obtenerPreguntasDeEstablecimiento(int idEstablecimiento) =>
      _preguntas
          .where((p) => p.idEstablecimiento == idEstablecimiento)
          .toList();
}
