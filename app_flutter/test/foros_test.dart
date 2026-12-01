import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/estado/carrito.dart';
import 'package:app_flutter/estado/proveedor_carrito.dart';
import 'package:app_flutter/pantallas/pantalla_inicio.dart';
import 'package:app_flutter/repositorios/catalogo_repositorio_prueba.dart';
import 'package:app_flutter/estado/proveedor_foros.dart';
import 'package:app_flutter/estado/proveedor_sesion.dart';
import 'package:app_flutter/estado/sesion.dart';
import 'package:app_flutter/pantallas/pantalla_foro.dart';
import 'package:app_flutter/repositorios/autenticacion_repositorio_prueba.dart';
import 'package:app_flutter/repositorios/foros_repositorio_prueba.dart';

Widget crearApp() {
  return ProveedorCarrito(
    carrito: Carrito(),
    child: MaterialApp(
      home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
    ),
  );
}

Future<void> tocar(WidgetTester tester, Finder elemento) async {
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

// Usa las preguntas de prueba y guarda lo que se intenta publicar.
class ForosQueRegistra extends ForosRepositorioPrueba {
  ForosQueRegistra();

  String? preguntaEnviada;
  String? establecimientoDeLaPregunta;
  String? respuestaEnviada;
  String? preguntaRespondida;

  @override
  Future<void> publicarPregunta({
    required String token,
    String? idEstablecimiento,
    required String texto,
  }) async {
    preguntaEnviada = texto;
    establecimientoDeLaPregunta = idEstablecimiento;
  }

  @override
  Future<void> publicarRespuesta({
    required String token,
    required String idPregunta,
    required String texto,
  }) async {
    respuestaEnviada = texto;
    preguntaRespondida = idPregunta;
  }
}

Future<Sesion> sesionDe(String? correo) async {
  final sesion = Sesion(AutenticacionRepositorioPrueba());
  if (correo != null) {
    await sesion.iniciar(
      correo,
      AutenticacionRepositorioPrueba.contrasenaPrueba,
    );
  }
  return sesion;
}

// Abre el foro de Antojitos (establecimiento '10').
Future<void> abrirForoAntojitos(
  WidgetTester tester,
  ForosQueRegistra foros, {
  String? correo,
}) async {
  await tester.pumpWidget(
    ProveedorSesion(
      sesion: await sesionDe(correo),
      child: ProveedorForos(
        repositorio: foros,
        child: const MaterialApp(
          home: PantallaForo(
            titulo: 'Preguntas: Antojitos',
            descripcion: 'Foro de prueba',
            idEstablecimiento: '10',
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> escribirYPublicar(WidgetTester tester, String texto) async {
  await tester.enterText(find.byType(TextField), texto);
  await tester.tap(find.text('Publicar'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('El foro general solo muestra preguntas globales', (
    tester,
  ) async {
    await tester.pumpWidget(crearApp());
    await tester.pumpAndSettle();
    await tocar(tester, find.byTooltip('Foro general'));

    expect(find.text('¿Puedo pagar con tarjeta?'), findsOneWidget);
    expect(find.text('¿Los molletes llevan chorizo?'), findsNothing);
  });

  testWidgets('El foro del establecimiento solo muestra sus preguntas', (
    tester,
  ) async {
    await tester.pumpWidget(crearApp());
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Campus Central'));
    await tocar(tester, find.text('Edificio 47'));
    await tocar(tester, find.text('Antojitos'));
    await tocar(tester, find.byTooltip('Preguntas del establecimiento'));

    expect(find.text('¿Los molletes llevan chorizo?'), findsOneWidget);
    expect(find.text('No, solo llevan frijoles y queso.'), findsOneWidget);
    expect(find.text('¿Puedo pagar con tarjeta?'), findsNothing);
  });

    testWidgets('Sin sesión, preguntar pide iniciar sesión', (tester) async {
    final foros = ForosQueRegistra();
    await abrirForoAntojitos(tester, foros);

    await tester.tap(find.text('Preguntar'));
    await tester.pumpAndSettle();

    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(foros.preguntaEnviada, isNull);
  });

  testWidgets('El cliente publica una pregunta y no ve el botón de responder', (
    tester,
  ) async {
    final foros = ForosQueRegistra();
    await abrirForoAntojitos(tester, foros, correo: 'cliente@example.invalid');

    expect(find.text('Responder'), findsNothing);

    await tester.tap(find.text('Preguntar'));
    await tester.pumpAndSettle();
    await escribirYPublicar(tester, '¿Tienen opciones vegetarianas?');

    expect(foros.preguntaEnviada, '¿Tienen opciones vegetarianas?');
    expect(foros.establecimientoDeLaPregunta, '10');
    expect(find.text('Pregunta publicada.'), findsOneWidget);
  });

  testWidgets('No deja publicar un texto vacío', (tester) async {
    final foros = ForosQueRegistra();
    await abrirForoAntojitos(tester, foros, correo: 'cliente@example.invalid');

    await tester.tap(find.text('Preguntar'));
    await tester.pumpAndSettle();
    await escribirYPublicar(tester, '   ');

    expect(find.text('Escribe algo antes de publicar.'), findsOneWidget);
    expect(foros.preguntaEnviada, isNull);
  });

  testWidgets('El gestor de Antojitos puede responder en su foro', (
    tester,
  ) async {
    final foros = ForosQueRegistra();
    await abrirForoAntojitos(tester, foros, correo: 'gestor@example.invalid');

    await tester.tap(find.text('Responder'));
    await tester.pumpAndSettle();
    await escribirYPublicar(tester, 'Sí, tenemos molletes sin queso.');

    expect(foros.respuestaEnviada, 'Sí, tenemos molletes sin queso.');
    expect(foros.preguntaRespondida, 'p3');
    expect(find.text('Respuesta publicada.'), findsOneWidget);
  });
}
