import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/modelos/producto.dart';
import 'package:app_flutter/pantallas/pantalla_productos_responsable.dart';
import 'package:app_flutter/repositorios/administracion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';

const administracion = AdministracionRepositorioPrueba();

Future<List<Producto>> productosDeAntojitos() => CatalogoRepositorioPrueba()
    .obtenerProductos(idCampus: 1, idEstablecimiento: '10');

Producto buscar(List<Producto> lista, String nombre) =>
    lista.firstWhere((p) => p.nombre == nombre);

void main() {
  setUp(CatalogoRepositorioPrueba.reiniciar);

  test('El cambio de disponibilidad se guarda en memoria', () async {
    expect(
      buscar(await productosDeAntojitos(), 'Quesadilla').disponible,
      isFalse,
    );

    await administracion.cambiarMenu(
      token: 't',
      idEstablecimiento: '10',
      idProducto: '3',
      disponible: true,
    );

    expect(
      buscar(await productosDeAntojitos(), 'Quesadilla').disponible,
      isTrue,
    );
  });

  test('La edición y los productos nuevos se ven en el menú', () async {
    await administracion.editarProducto(
      token: 't',
      idEstablecimiento: '10',
      idProducto: '1',
      idCategoria: 'cat-1',
      nombre: 'Molletes especiales',
      descripcion: 'Con pico de gallo.',
      ingredientes: const ['Pan', 'Frijoles'],
      alergenos: 'Gluten',
      imagenUrl: null,
    );
    await administracion.crearProducto(
      token: 't',
      idEstablecimiento: '10',
      idCategoria: 'cat-1',
      nombre: 'Tostadas',
      descripcion: 'Dos piezas.',
      precioCentavos: 3000,
      disponible: true,
    );

    final productos = await productosDeAntojitos();
    expect(
      buscar(productos, 'Molletes especiales').descripcion,
      'Con pico de gallo.',
    );
    expect(buscar(productos, 'Tostadas').precioCentavos, 3000);
  });

  test('Reiniciar regresa los datos de ejemplo', () async {
    await administracion.cambiarMenu(
      token: 't',
      idEstablecimiento: '10',
      idProducto: '3',
      disponible: true,
    );
    CatalogoRepositorioPrueba.reiniciar();

    expect(
      buscar(await productosDeAntojitos(), 'Quesadilla').disponible,
      isFalse,
    );
  });

  testWidgets('El interruptor cambia en pantalla en modo de prueba', (
    tester,
  ) async {
    final sesion = Sesion(AutenticacionRepositorioPrueba());
    await sesion.iniciar(
      'gestor@example.invalid',
      AutenticacionRepositorioPrueba.contrasenaPrueba,
    );
    final catalogo = CatalogoRepositorioPrueba();

    await tester.pumpWidget(
      ProveedorSesion(
        sesion: sesion,
        child: MaterialApp(
          home: PantallaProductosResponsable(
            repositorio: catalogo,
            administracion: administracion,
            establecimiento: await catalogo.obtenerEstablecimiento('10'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final interruptor = find.byType(Switch).first;
    final antes = tester.widget<Switch>(interruptor).value;

    await tester.tap(interruptor);
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(find.byType(Switch).first).value, !antes);
  });
}
