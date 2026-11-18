import 'package:flutter/material.dart';

import 'pantallas/pantalla_inicio.dart';
import 'repositorios/catalogo_repositorio_prueba.dart';
import 'tema/tema_app.dart';

void main() {
  runApp(const CafeteriasApp());
}

class CafeteriasApp extends StatelessWidget {
  const CafeteriasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cafeterías UAA',
      debugShowCheckedModeBanner: false,
      theme: TemaApp.claro,
      home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
    );
  }
}
