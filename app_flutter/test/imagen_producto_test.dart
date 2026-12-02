import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/dispositivo/selector_imagen.dart';
import 'package:app_flutter/pantallas/pantalla_formulario_producto.dart';
import 'package:app_flutter/repositorios/error_datos.dart';
import 'package:app_flutter/validaciones/validaciones_producto.dart';

// Imagen PNG válida de 1 x 1 píxel.
final pixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

// Simula la galería y la cámara.
class SelectorFalso implements SelectorImagen {
  SelectorFalso({this.imagen, this.error, this.camaraDisponible = false});

  final ImagenElegida? imagen;
  final ErrorDatos? error;
  OrigenImagen? origenPedido;

  @override
  final bool camaraDisponible;

  @override
  Future<ImagenElegida?> elegir(OrigenImagen origen) async {
    origenPedido = origen;
    final error = this.error;
    if (error != null) throw error;
    return imagen;
  }
}

Future<void> abrirFormulario(
  WidgetTester tester,
  SelectorImagen selector,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: PantallaFormularioProducto(
        idEstablecimiento: '10',
        nombreEstablecimiento: 'Antojitos',
        selectorImagen: selector,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tocar(WidgetTester tester, Finder elemento) async {
  await tester.ensureVisible(elemento);
  await tester.pumpAndSettle();
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

final vistaPrevia = find.byKey(const Key('vista_previa_imagen'));

void main() {
  testWidgets(
    'Muestra la vista previa de la imagen elegida y permite quitarla',
    (tester) async {
      final selector = SelectorFalso(
        imagen: ImagenElegida(bytes: pixelPng, nombre: 'molletes.png'),
      );
      await abrirFormulario(tester, selector);

      await tocar(tester, find.text('Elegir de la galería'));

      expect(selector.origenPedido, OrigenImagen.galeria);
      expect(vistaPrevia, findsOneWidget);

      await tocar(tester, find.text('Quitar imagen'));

      expect(vistaPrevia, findsNothing);
    },
  );

  testWidgets('Si el usuario cancela, no pasa nada', (tester) async {
    await abrirFormulario(tester, SelectorFalso());

    await tocar(tester, find.text('Elegir de la galería'));

    expect(vistaPrevia, findsNothing);
    expect(find.textContaining('permiso'), findsNothing);
  });

  testWidgets('Si se niega el permiso, muestra un mensaje claro', (
    tester,
  ) async {
    await abrirFormulario(
      tester,
      SelectorFalso(
        error: const ErrorDatos(
          'No diste permiso para acceder a tus fotos. Puedes activarlo '
          'en la configuración del dispositivo.',
        ),
      ),
    );

    await tocar(tester, find.text('Elegir de la galería'));

    expect(
      find.textContaining('No diste permiso para acceder a tus fotos'),
      findsOneWidget,
    );
    expect(vistaPrevia, findsNothing);
  });

  testWidgets('Rechaza archivos que no son imágenes', (tester) async {
    await abrirFormulario(
      tester,
      SelectorFalso(
        imagen: ImagenElegida(bytes: pixelPng, nombre: 'menu.pdf'),
      ),
    );

    await tocar(tester, find.text('Elegir de la galería'));

    expect(find.text('Elige una imagen JPG, PNG o WebP.'), findsOneWidget);
    expect(vistaPrevia, findsNothing);
  });

  testWidgets('Sin cámara, oculta el botón y explica la restricción', (
    tester,
  ) async {
    await abrirFormulario(tester, SelectorFalso(camaraDisponible: false));

    expect(find.text('Tomar foto'), findsNothing);
    expect(
      find.textContaining('solo está disponible en la app para celular'),
      findsOneWidget,
    );
  });

  testWidgets('Con cámara, muestra el botón para tomar foto', (tester) async {
    await abrirFormulario(tester, SelectorFalso(camaraDisponible: true));

    expect(find.text('Tomar foto'), findsOneWidget);
  });

  test('Valida el tipo y el tamaño de la imagen', () {
    expect(validarImagen('foto.PNG', 1000), isNull);
    expect(validarImagen('foto.webp', 1000), isNull);
    expect(
      validarImagen('foto.gif', 1000),
      'Elige una imagen JPG, PNG o WebP.',
    );
    expect(
      validarImagen('foto.jpg', 3 * 1024 * 1024),
      'La imagen no puede pesar más de 2 MB.',
    );
  });
}
